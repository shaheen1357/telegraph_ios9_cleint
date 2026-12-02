#import <UIKit/UIKit.h>

// Right-pane Settings: relay address + connection check, the storage/handoff
// toggle, the build stamp (so you can confirm on-device you're on the new
// build), and Disconnect.
@interface TGSettingsViewController : UIViewController
@property (nonatomic, copy) void (^onBack)(void);
@end
