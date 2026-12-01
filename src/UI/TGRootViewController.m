#import "TGRootViewController.h"
#import "TGChatListViewController.h"
#import "TGDownloadsViewController.h"
#import "TGSettingsViewController.h"
#import "TGConnectViewController.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGApp.h"

@implementation TGRootViewController

- (UINavigationController *)wrap:(UIViewController *)vc title:(NSString *)title icon:(TGIcon)icon {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    [TGTheme styleNavBar:nav.navigationBar];
    nav.tabBarItem = [[UITabBarItem alloc] initWithTitle:title
        image:[TGIcons icon:icon size:28] selectedImage:nil];
    return nav;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [TGTheme styleTabBar:self.tabBar];
    self.view.backgroundColor = [TGTheme bg];

    self.viewControllers = @[
        [self wrap:[[TGChatListViewController alloc] init] title:@"Chats" icon:TGIconChats],
        [self wrap:[[TGDownloadsViewController alloc] init] title:@"Downloads" icon:TGIconDownloads],
        [self wrap:[[TGSettingsViewController alloc] init] title:@"Settings" icon:TGIconSettings],
    ];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(configChanged)
        name:TGConfigChanged object:nil];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (![TGApp shared].isConfigured) [self presentConnect];
}

- (void)configChanged {
    if ([TGApp shared].isConfigured) {
        [self dismissViewControllerAnimated:YES completion:nil];
    } else {
        [self presentConnect];
    }
}

- (void)presentConnect {
    if ([self.presentedViewController isKindOfClass:[UINavigationController class]]) {
        UINavigationController *n = (UINavigationController *)self.presentedViewController;
        if ([n.topViewController isKindOfClass:[TGConnectViewController class]]) return;
    }
    TGConnectViewController *c = [[TGConnectViewController alloc] init];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:c];
    [TGTheme styleNavBar:nav.navigationBar];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
