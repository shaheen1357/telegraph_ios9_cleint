#import "TGAppDelegate.h"
#import "TGApp.h"
#import "TGSplitRootViewController.h"
#import "TGDownloadManager.h"

@implementation TGAppDelegate

- (BOOL)application:(UIApplication *)application
    didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {

    [[TGApp shared] start];
    [TGDownloadManager shared];   // adopt any in-flight background downloads

    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    self.window.rootViewController = [[TGSplitRootViewController alloc] init];
    [self.window makeKeyAndVisible];
    return YES;
}

// The system relaunches / wakes us to finish a background transfer; hold the
// completion handler so the download manager can fire it when events drain.
- (void)application:(UIApplication *)application
    handleEventsForBackgroundURLSession:(NSString *)identifier
                  completionHandler:(void (^)(void))completionHandler {
    [TGDownloadManager shared].backgroundCompletion = completionHandler;
}

@end
