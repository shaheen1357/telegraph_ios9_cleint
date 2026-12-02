#import "TGSplitRootViewController.h"
#import "TGChatListViewController.h"
#import "TGMessagesViewController.h"
#import "TGDownloadsViewController.h"
#import "TGSettingsViewController.h"
#import "TGConnectViewController.h"
#import "TGChat.h"
#import "TGApp.h"
#import "TGRelayClient.h"
#import "TGTheme.h"
#import "TGIcons.h"

static const CGFloat kLeftW = 320;
static const CGFloat kMenuW = 290;

@interface TGSplitRootViewController () <TGChatListDelegate>
@property (nonatomic, strong) UIView *statusBG;
@property (nonatomic, strong) UIView *leftContainer;
@property (nonatomic, strong) UIView *rightContainer;
@property (nonatomic, strong) UIView *divider;
@property (nonatomic, strong) TGChatListViewController *chatList;
@property (nonatomic, strong) UIViewController *rightVC;
@property (nonatomic, strong) TGMessagesViewController *currentConversation;

@property (nonatomic, strong) UIView *scrim;
@property (nonatomic, strong) UIView *menu;
@property (nonatomic, strong) UILabel *menuName;
@property (nonatomic) BOOL menuOpen;
@end

@implementation TGSplitRootViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [TGTheme bg];

    self.statusBG = [[UIView alloc] init];
    self.statusBG.backgroundColor = [TGTheme bg];
    [self.view addSubview:self.statusBG];

    self.leftContainer = [[UIView alloc] init];
    self.leftContainer.backgroundColor = [TGTheme bg];
    [self.view addSubview:self.leftContainer];

    self.divider = [[UIView alloc] init];
    self.divider.backgroundColor = [TGTheme line];
    [self.view addSubview:self.divider];

    self.rightContainer = [[UIView alloc] init];
    self.rightContainer.backgroundColor = [TGTheme bg];
    [self.view addSubview:self.rightContainer];

    self.chatList = [[TGChatListViewController alloc] init];
    self.chatList.delegate = self;
    [self addChildViewController:self.chatList];
    [self.leftContainer addSubview:self.chatList.view];
    [self.chatList didMoveToParentViewController:self];

    [self setRightVC:[self placeholder]];
    [self buildMenu];

    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(configChanged) name:TGConfigChanged object:nil];
    [nc addObserver:self selector:@selector(openChatRequest:) name:TGOpenChatRequest object:nil];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (![TGApp shared].isConfigured) [self presentConnect];
    else [self refreshMenuName];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat W = self.view.bounds.size.width, H = self.view.bounds.size.height;
    CGFloat top = [UIApplication sharedApplication].statusBarFrame.size.height;
    if (top < 1) top = 20;
    self.statusBG.frame = CGRectMake(0, 0, W, top);
    CGFloat leftW = MIN(kLeftW, floorf(W * 0.42f));
    self.leftContainer.frame = CGRectMake(0, top, leftW, H - top);
    self.divider.frame = CGRectMake(leftW, top, 0.5, H - top);
    self.rightContainer.frame = CGRectMake(leftW + 0.5, top, W - leftW - 0.5, H - top);
    self.chatList.view.frame = self.leftContainer.bounds;
    self.chatList.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.rightVC.view.frame = self.rightContainer.bounds;

    self.scrim.frame = self.view.bounds;
    CGFloat menuX = self.menuOpen ? 0 : -kMenuW;
    self.menu.frame = CGRectMake(menuX, 0, kMenuW, H);
}

#pragma mark - right pane

- (void)setRightVC:(UIViewController *)vc {
    if (_rightVC) {
        [_rightVC willMoveToParentViewController:nil];
        [_rightVC.view removeFromSuperview];
        [_rightVC removeFromParentViewController];
    }
    _rightVC = vc;
    [self addChildViewController:vc];
    vc.view.frame = self.rightContainer.bounds;
    vc.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.rightContainer addSubview:vc.view];
    [vc didMoveToParentViewController:self];
}

- (UIViewController *)placeholder {
    UIViewController *vc = [[UIViewController alloc] init];
    UIImage *wall = [UIImage imageNamed:@"wall"];
    vc.view.backgroundColor = wall ? [UIColor colorWithPatternImage:wall] : [TGTheme wall];
    UILabel *l = [[UILabel alloc] init];
    l.text = @"Select a chat";
    l.font = [UIFont systemFontOfSize:15];
    l.textColor = [UIColor colorWithWhite:1 alpha:0.9];
    l.backgroundColor = [UIColor colorWithWhite:0 alpha:0.14];
    l.textAlignment = NSTextAlignmentCenter;
    l.layer.cornerRadius = 13; l.layer.masksToBounds = YES;
    l.frame = CGRectMake(0, 0, 150, 26);
    l.center = CGPointMake(CGRectGetMidX(vc.view.bounds), CGRectGetMidY(vc.view.bounds));
    l.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin
        | UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    [vc.view addSubview:l];
    return vc;
}

- (void)openConversation:(TGMessagesViewController *)conv {
    self.currentConversation = conv;
    [self setRightVC:conv];
}

#pragma mark - TGChatListDelegate

- (void)chatList:(TGChatListViewController *)list didSelectChat:(TGChat *)chat {
    [self openConversation:[[TGMessagesViewController alloc] initWithChat:chat]];
}

- (void)chatListTapMenu:(TGChatListViewController *)list { [self toggleMenu]; }

- (void)chatListTapDownloads:(TGChatListViewController *)list { [self showDownloads]; }

#pragma mark - open chat from a resolved link

- (void)openChatRequest:(NSNotification *)n {
    NSNumber *idn = n.userInfo[@"id"];
    if (!idn) return;
    NSString *name = n.userInfo[@"name"];
    BOOL photo = [n.userInfo[@"photo"] boolValue];
    TGMessagesViewController *conv = [[TGMessagesViewController alloc]
        initWithChatId:idn.longLongValue title:(name.length ? name : @"Chat")
        subtitle:@"" photo:photo saved:NO];
    [self openConversation:conv];
    [self closeMenu];
}

#pragma mark - downloads / settings

- (void)showDownloads {
    TGDownloadsViewController *vc = [[TGDownloadsViewController alloc] init];
    __weak typeof(self) ws = self;
    vc.onBack = ^{ [ws backToConversation]; };
    [self setRightVC:vc];
}

- (void)showSettings {
    TGSettingsViewController *vc = [[TGSettingsViewController alloc] init];
    __weak typeof(self) ws = self;
    vc.onBack = ^{ [ws backToConversation]; };
    [self setRightVC:vc];
}

- (void)backToConversation {
    [self setRightVC:(self.currentConversation ?: [self placeholder])];
}

#pragma mark - side menu

- (void)buildMenu {
    self.scrim = [[UIView alloc] init];
    self.scrim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35];
    self.scrim.alpha = 0;
    self.scrim.hidden = YES;
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closeMenu)];
    [self.scrim addGestureRecognizer:tap];
    [self.view addSubview:self.scrim];

    self.menu = [[UIView alloc] init];
    self.menu.backgroundColor = [TGTheme bg];
    self.menu.layer.shadowColor = [UIColor blackColor].CGColor;
    self.menu.layer.shadowOpacity = 0.18;
    self.menu.layer.shadowOffset = CGSizeMake(2, 0);
    self.menu.layer.shadowRadius = 10;
    [self.view addSubview:self.menu];

    UIView *head = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kMenuW, 96)];
    head.backgroundColor = [UIColor colorWithRed:0.35 green:0.42 blue:0.49 alpha:1];
    [self.menu addSubview:head];
    UIView *av = [[UIView alloc] initWithFrame:CGRectMake(16, 18, 52, 52)];
    av.backgroundColor = [UIColor colorWithWhite:1 alpha:0.3];
    av.layer.cornerRadius = 26; av.layer.masksToBounds = YES;
    [head addSubview:av];
    self.menuName = [[UILabel alloc] initWithFrame:CGRectMake(16, 74, kMenuW - 32, 18)];
    self.menuName.text = @"Telegraph";
    self.menuName.textColor = [UIColor whiteColor];
    self.menuName.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [head addSubview:self.menuName];

    CGFloat y = 108;
    y = [self addMenuRow:@"Saved Messages" icon:TGIconBookmark y:y action:@selector(openSaved)];
    y = [self addMenuRow:@"Downloads" icon:TGIconDownloads y:y action:@selector(menuDownloads)];
    y = [self addMenuRow:@"Settings" icon:TGIconSettings y:y action:@selector(menuSettings)];

    UILabel *foot = [[UILabel alloc] initWithFrame:CGRectMake(18, 0, kMenuW - 36, 16)];
    foot.text = [NSString stringWithFormat:@"Telegraph · built %s", __DATE__];
    foot.font = [UIFont systemFontOfSize:12];
    foot.textColor = [TGTheme faint];
    foot.tag = 55;
    [self.menu addSubview:foot];
}

- (CGFloat)addMenuRow:(NSString *)title icon:(TGIcon)icon y:(CGFloat)y action:(SEL)action {
    UIControl *row = [[UIControl alloc] initWithFrame:CGRectMake(0, y, kMenuW, 50)];
    [row addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    UIImageView *iv = [[UIImageView alloc] initWithImage:[TGIcons icon:icon size:22]];
    iv.tintColor = [TGTheme dim];
    iv.frame = CGRectMake(18, 14, 22, 22);
    [row addSubview:iv];
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(56, 0, kMenuW - 70, 50)];
    l.text = title; l.font = [UIFont systemFontOfSize:15]; l.textColor = [TGTheme text];
    [row addSubview:l];
    [self.menu addSubview:row];
    return y + 50;
}

- (void)layoutMenuFooter {
    UIView *foot = [self.menu viewWithTag:55];
    foot.frame = CGRectMake(18, self.view.bounds.size.height - 30, kMenuW - 36, 16);
}

- (void)toggleMenu { self.menuOpen ? [self closeMenu] : [self openMenu]; }

- (void)openMenu {
    self.menuOpen = YES;
    [self layoutMenuFooter];
    self.scrim.hidden = NO;
    [self.view bringSubviewToFront:self.scrim];
    [self.view bringSubviewToFront:self.menu];
    [UIView animateWithDuration:0.22 animations:^{
        self.scrim.alpha = 1;
        self.menu.frame = CGRectMake(0, 0, kMenuW, self.view.bounds.size.height);
    }];
}

- (void)closeMenu {
    self.menuOpen = NO;
    [UIView animateWithDuration:0.2 animations:^{
        self.scrim.alpha = 0;
        self.menu.frame = CGRectMake(-kMenuW, 0, kMenuW, self.view.bounds.size.height);
    } completion:^(BOOL f){ self.scrim.hidden = YES; }];
}

- (void)menuDownloads { [self closeMenu]; [self showDownloads]; }
- (void)menuSettings { [self closeMenu]; [self showSettings]; }

- (void)openSaved {
    [self closeMenu];
    TGRelayClient *c = [TGApp shared].client;
    if (!c) return;
    [c meInfo:^(NSDictionary *d, NSError *e) {
        if (!d || !d[@"id"]) return;
        TGMessagesViewController *conv = [[TGMessagesViewController alloc]
            initWithChatId:[d[@"id"] longLongValue] title:@"Saved Messages"
            subtitle:@"" photo:NO saved:YES];
        [self openConversation:conv];
    }];
}

- (void)refreshMenuName {
    TGRelayClient *c = [TGApp shared].client;
    if (!c) return;
    [c meInfo:^(NSDictionary *d, NSError *e) {
        NSString *n = [d[@"name"] isKindOfClass:[NSString class]] ? d[@"name"] : nil;
        if (n.length) self.menuName.text = n;
    }];
}

#pragma mark - connect

- (void)configChanged {
    if ([TGApp shared].isConfigured) {
        [self dismissViewControllerAnimated:YES completion:nil];
        [self.chatList reload];
        [self refreshMenuName];
    } else {
        [self presentConnect];
    }
}

- (void)presentConnect {
    if ([self.presentedViewController isKindOfClass:[UINavigationController class]]) return;
    TGConnectViewController *c = [[TGConnectViewController alloc] init];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:c];
    [TGTheme styleNavBar:nav.navigationBar];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

@end
