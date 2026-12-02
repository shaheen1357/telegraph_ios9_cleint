#import "TGMessage.h"
#import "TGFile.h"

@implementation TGButton
- (BOOL)isURL { return [self.kind isEqualToString:@"url"] && self.url.length > 0; }
@end

@implementation TGMessage

+ (NSArray<NSArray<TGButton *> *> *)buttonsFrom:(id)rows {
    if (![rows isKindOfClass:[NSArray class]]) return nil;
    NSMutableArray *out = [NSMutableArray array];
    for (id row in rows) {
        if (![row isKindOfClass:[NSArray class]]) continue;
        NSMutableArray *orow = [NSMutableArray array];
        for (id b in row) {
            if (![b isKindOfClass:[NSDictionary class]]) continue;
            TGButton *btn = [[TGButton alloc] init];
            btn.text = [b[@"text"] isKindOfClass:[NSString class]] ? b[@"text"] : @"";
            btn.row = [b[@"row"] integerValue];
            btn.col = [b[@"col"] integerValue];
            btn.kind = [b[@"kind"] isKindOfClass:[NSString class]] ? b[@"kind"] : @"callback";
            btn.url = [b[@"url"] isKindOfClass:[NSString class]] ? b[@"url"] : nil;
            [orow addObject:btn];
        }
        if (orow.count) [out addObject:orow];
    }
    return out.count ? out : nil;
}

+ (NSArray *)entitiesFrom:(id)arr {
    if (![arr isKindOfClass:[NSArray class]]) return nil;
    NSMutableArray *out = [NSMutableArray array];
    for (id e in arr) {
        if (![e isKindOfClass:[NSDictionary class]]) continue;
        if (![e[@"type"] isKindOfClass:[NSString class]]) continue;
        [out addObject:e];
    }
    return out.count ? out : nil;
}

+ (TGMessage *)fromDict:(NSDictionary *)d {
    if (![d isKindOfClass:[NSDictionary class]]) return nil;
    TGMessage *m = [[TGMessage alloc] init];
    m.msgId = [d[@"id"] longLongValue];
    m.chatId = [d[@"chat"] longLongValue];
    m.senderId = [d[@"sender_id"] longLongValue];
    m.text = [d[@"text"] isKindOfClass:[NSString class]] ? d[@"text"] : @"";
    m.sender = [d[@"sender"] isKindOfClass:[NSString class]] ? d[@"sender"] : @"";
    m.fwd = [d[@"fwd"] isKindOfClass:[NSString class]] && [d[@"fwd"] length] ? d[@"fwd"] : nil;
    m.dateISO = [d[@"date"] isKindOfClass:[NSString class]] ? d[@"date"] : nil;
    m.outgoing = [d[@"out"] boolValue];
    m.hasPhoto = [d[@"photo"] boolValue];
    m.entities = [self entitiesFrom:d[@"entities"]];
    m.buttons = [self buttonsFrom:d[@"buttons"]];
    id fdict = d[@"file"];
    if ([fdict isKindOfClass:[NSDictionary class]]) {
        m.file = [TGFile fileFromDict:fdict chat:m.chatId msg:m.msgId];
    }
    return m;
}

+ (NSArray<TGMessage *> *)fromArray:(id)array {
    if (![array isKindOfClass:[NSArray class]]) return @[];
    NSMutableArray *out = [NSMutableArray array];
    for (id row in array) {
        TGMessage *m = [self fromDict:row];
        if (m) [out addObject:m];
    }
    return out;
}

- (BOOL)hasButtons { return self.buttons.count > 0; }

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
    static NSDateFormatter *out;
    static dispatch_once_t once2;
    dispatch_once(&once2, ^{ out = [[NSDateFormatter alloc] init]; out.dateFormat = @"HH:mm"; });
    return [out stringFromDate:d];
}

@end
