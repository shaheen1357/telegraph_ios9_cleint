#import <UIKit/UIKit.h>
@class TGChat, TGRelayClient;

// A chat-list row in the Telegram face: round avatar (real photo, or a coloured
// initial), name with verified tick + mute glyph, time, last-message preview,
// and the unread badge (blue, or grey when the chat is muted).
@interface TGChatCell : UITableViewCell
- (void)configureWithChat:(TGChat *)chat client:(TGRelayClient *)client;
@end
