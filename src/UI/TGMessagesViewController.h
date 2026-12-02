#import <UIKit/UIKit.h>
@class TGChat;

// The right-pane conversation: wallpaper, bubbles, day separators, a compose bar,
// and the button/link wiring that works the file bots.
@interface TGMessagesViewController : UIViewController
- (instancetype)initWithChat:(TGChat *)chat;
- (instancetype)initWithChatId:(long long)chatId
                         title:(NSString *)title
                      subtitle:(NSString *)subtitle
                         photo:(BOOL)photo
                         saved:(BOOL)saved;
@end
