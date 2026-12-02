#import <UIKit/UIKit.h>

// One shared modal HUD: a spinner for "working…", or a determinate bar for a
// copy whose bytes we can count (the VLC handoff), so nothing ever just sits
// there looking frozen. All calls are main-thread, idempotent, and safe to hide
// when nothing is showing.
@interface TGHUD : NSObject
+ (void)show:(NSString *)text in:(UIView *)view;
+ (void)progress:(float)fraction text:(NSString *)text in:(UIView *)view;
+ (void)hide;
@end
