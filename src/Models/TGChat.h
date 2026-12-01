#import <Foundation/Foundation.h>

// One row of /dialogs.
@interface TGChat : NSObject
@property (nonatomic) long long chatId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic) NSInteger unread;
@property (nonatomic, copy) NSString *last;    // preview of the last message
@property (nonatomic) BOOL outgoing;           // last message was ours

+ (NSArray<TGChat *> *)fromArray:(id)array;
@end
