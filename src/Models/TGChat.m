#import "TGChat.h"

@implementation TGChat

+ (NSArray<TGChat *> *)fromArray:(id)array {
    if (![array isKindOfClass:[NSArray class]]) return @[];
    NSMutableArray *out = [NSMutableArray array];
    for (id row in array) {
        if (![row isKindOfClass:[NSDictionary class]]) continue;
        TGChat *c = [[TGChat alloc] init];
        c.chatId = [row[@"id"] longLongValue];
        c.name = [row[@"name"] isKindOfClass:[NSString class]] ? row[@"name"] : @"";
        if (!c.name.length) c.name = @"(no name)";
        c.unread = [row[@"unread"] integerValue];
        c.last = [row[@"last"] isKindOfClass:[NSString class]] ? row[@"last"] : @"";
        c.outgoing = [row[@"out"] boolValue];
        c.kind = [row[@"kind"] isKindOfClass:[NSString class]] ? row[@"kind"] : @"user";
        c.members = [row[@"members"] integerValue];
        c.verified = [row[@"verified"] boolValue];
        c.hasPhoto = [row[@"photo"] boolValue];
        c.muted = [row[@"muted"] boolValue];
        c.pinned = [row[@"pinned"] boolValue];
        c.dateISO = [row[@"date"] isKindOfClass:[NSString class]] ? row[@"date"] : nil;
        [out addObject:c];
    }
    return out;
}

- (BOOL)isBot { return [self.kind isEqualToString:@"bot"]; }

- (NSString *)timeShort {
    if (!self.dateISO.length) return @"";
    static NSDateFormatter *parser;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        parser = [[NSDateFormatter alloc] init];
        parser.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        parser.dateFormat = @"yyyy-MM-dd'T'HH:mm:ssZZZZZ";
    });
    NSDate *d = [parser dateFromString:self.dateISO];
    if (!d) return @"";
    NSCalendar *cal = [NSCalendar currentCalendar];
    NSDateFormatter *f = [[NSDateFormatter alloc] init];
    if ([cal isDateInToday:d]) {
        f.dateFormat = @"HH:mm";
    } else if ([d timeIntervalSinceNow] > -6 * 24 * 3600) {
        f.dateFormat = @"EEE";
    } else {
        f.dateFormat = @"dd.MM.yy";
    }
    return [f stringFromDate:d];
}

- (NSString *)subtitle {
    if ([self.kind isEqualToString:@"bot"]) return @"bot";
    if (self.members > 0) {
        NSNumberFormatter *nf = [[NSNumberFormatter alloc] init];
        nf.numberStyle = NSNumberFormatterDecimalStyle;   // grouping commas
        NSString *n = [nf stringFromNumber:@(self.members)];
        NSString *noun = [self.kind isEqualToString:@"channel"] ? @"subscribers" : @"members";
        return [NSString stringWithFormat:@"%@ %@", n, noun];
    }
    if ([self.kind isEqualToString:@"channel"]) return @"channel";
    if ([self.kind isEqualToString:@"group"])   return @"group";
    return @"";
}

@end
