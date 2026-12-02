#import <UIKit/UIKit.h>

// The right-pane Downloads screen: active transfers with a progress bar, and the
// files already on the iPad — tap one to hand it to VLC (with a spinner so a
// handoff never looks like a freeze) and drop the local copy.
@interface TGDownloadsViewController : UIViewController
@property (nonatomic, copy) void (^onBack)(void);   // set by the split, shows a back chevron
@end
