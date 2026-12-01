#import "TGFile.h"

@implementation TGFile

+ (NSArray<TGFile *> *)fromArray:(id)array {
    if (![array isKindOfClass:[NSArray class]]) return @[];
    NSMutableArray *out = [NSMutableArray array];
    for (id row in array) {
        if (![row isKindOfClass:[NSDictionary class]]) continue;
        TGFile *f = [[TGFile alloc] init];
        f.msgId = [row[@"id"] longLongValue];
        f.chatId = [row[@"chat"] longLongValue];
        f.name = [row[@"name"] isKindOfClass:[NSString class]] ? row[@"name"] : @"";
        f.size = [row[@"size"] longLongValue];
        f.mime = [row[@"mime"] isKindOfClass:[NSString class]] ? row[@"mime"] : @"";
        f.caption = [row[@"caption"] isKindOfClass:[NSString class]] ? row[@"caption"] : @"";
        NSString *g = [row[@"guess"] isKindOfClass:[NSString class]] ? row[@"guess"] : @"";
        if ([g isEqualToString:@"ok"]) f.guess = TGGuessOK;
        else if ([g isEqualToString:@"incompatible"]) f.guess = TGGuessIncompatible;
        else f.guess = TGGuessUnknown;
        [out addObject:f];
    }
    return out;
}

+ (NSString *)humanSize:(long long)bytes {
    if (bytes <= 0) return @"";
    double b = (double)bytes;
    const char *u[] = {"B", "KB", "MB", "GB", "TB"};
    int i = 0;
    while (b >= 1024.0 && i < 4) { b /= 1024.0; i++; }
    if (i == 0) return [NSString stringWithFormat:@"%.0f %s", b, u[i]];
    return [NSString stringWithFormat:@"%.1f %s", b, u[i]];
}

- (NSString *)displayName {
    if (self.name.length) return self.name;
    if (self.caption.length) {
        NSString *firstLine = [[self.caption componentsSeparatedByString:@"\n"] firstObject];
        if (firstLine.length > 60) firstLine = [[firstLine substringToIndex:60] stringByAppendingString:@"…"];
        return firstLine;
    }
    return [NSString stringWithFormat:@"file %lld", self.msgId];
}

@end
