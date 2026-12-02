#import <Foundation/Foundation.h>
@class TGFile;

// One inline keyboard button. kind is url | callback | switch. A url button
// carries a t.me (or other) link Telegraph resolves in-app; a callback button
// is pressed through the relay (/press), which fires the bot.
@interface TGButton : NSObject
@property (nonatomic, copy) NSString *text;
@property (nonatomic) NSInteger row;
@property (nonatomic) NSInteger col;
@property (nonatomic, copy) NSString *kind;
@property (nonatomic, copy) NSString *url;   // url buttons only
- (BOOL)isURL;
@end

// One row of /messages, /updates or /search.
@interface TGMessage : NSObject
@property (nonatomic) long long msgId;
@property (nonatomic) long long chatId;
@property (nonatomic) long long senderId;
@property (nonatomic, copy) NSString *text;
@property (nonatomic, copy) NSString *sender;   // display name of the sender
@property (nonatomic, copy) NSString *fwd;      // forwarded-from name, or nil
@property (nonatomic, copy) NSString *dateISO;  // ISO8601, for the bubble time
@property (nonatomic) BOOL outgoing;
@property (nonatomic) BOOL hasPhoto;            // inline image, fetch via /file
@property (nonatomic, strong) TGFile *file;     // a downloadable document, or nil
@property (nonatomic, strong) NSArray *entities;   // [ {type,offset,length,url?} ]
@property (nonatomic, strong) NSArray<NSArray<TGButton *> *> *buttons; // rows of buttons

- (BOOL)hasButtons;
- (NSString *)timeShort;   // "09:50"

+ (NSArray<TGMessage *> *)fromArray:(id)array;
+ (TGMessage *)fromDict:(NSDictionary *)d;
@end
