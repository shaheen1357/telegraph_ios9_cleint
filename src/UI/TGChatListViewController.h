#import <UIKit/UIKit.h>
@class TGChat, TGChatListViewController;

@protocol TGChatListDelegate <NSObject>
- (void)chatList:(TGChatListViewController *)list didSelectChat:(TGChat *)chat;
- (void)chatListTapMenu:(TGChatListViewController *)list;
- (void)chatListTapDownloads:(TGChatListViewController *)list;
@end

// The left pane: a custom Telegram-style top bar (menu / search / downloads) over
// the chat list, with an in-place file-search mode that replaces the list.
@interface TGChatListViewController : UIViewController
@property (nonatomic, weak) id<TGChatListDelegate> delegate;
@property (nonatomic, strong, readonly) TGChat *selectedChat;
- (void)reload;
- (void)highlightChat:(TGChat *)chat;   // keep the open chat marked in the list
@end
