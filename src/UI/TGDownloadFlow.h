#import <UIKit/UIKit.h>
@class TGFile;

// The one place a file turns into a download: a "Checking format…" HUD, the
// relay /probe, a plain-language verdict (it plays / it won't, and why), then a
// background download. Reused by the files list, a conversation, and search.
@interface TGDownloadFlow : NSObject
+ (void)offerFile:(TGFile *)f fromViewController:(UIViewController *)vc;
@end
