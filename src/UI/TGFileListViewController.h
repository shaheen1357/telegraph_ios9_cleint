#import <UIKit/UIKit.h>
@class TGChat;

@interface TGFileListViewController : UITableViewController
- (instancetype)initWithChat:(TGChat *)chat;
@end
