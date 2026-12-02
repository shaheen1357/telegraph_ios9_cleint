#import <Foundation/Foundation.h>

// One row of /dialogs.
@interface TGChat : NSObject
@property (nonatomic) long long chatId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic) NSInteger unread;
@property (nonatomic, copy) NSString *last;    // preview of the last message
@property (nonatomic) BOOL outgoing;           // last message was ours

@property (nonatomic, copy) NSString *kind;    // user | bot | group | channel
@property (nonatomic) NSInteger members;       // subscriber/member count, 0 for 1:1
@property (nonatomic) BOOL verified;
@property (nonatomic) BOOL hasPhoto;           // a profile photo to fetch via /avatar
@property (nonatomic) BOOL muted;
@property (nonatomic) BOOL pinned;
@property (nonatomic, copy) NSString *dateISO;  // last message time, ISO8601

- (BOOL)isBot;
- (NSString *)timeShort;   // "09:28" today, "Tue" this week, "02.12.26" older
- (NSString *)subtitle;    // header status line: "bot" / "160,443 subscribers" / ""

+ (NSArray<TGChat *> *)fromArray:(id)array;
@end
