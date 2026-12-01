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
        [out addObject:c];
    }
    return out;
}

@end
