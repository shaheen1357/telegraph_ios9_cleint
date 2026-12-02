#import "TGSettingsViewController.h"
#import "TGApp.h"
#import "TGRelayClient.h"
#import "TGTheme.h"
#import "TGIcons.h"

@interface TGSettingsViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UIView *header;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, copy) NSString *statusText;
@property (nonatomic, strong) UIColor *statusColor;
@end

@implementation TGSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [TGTheme hover];
    self.statusText = @"Tap to check";
    self.statusColor = [TGTheme dim];

    self.header = [[UIView alloc] init];
    self.header.backgroundColor = [TGTheme bg];
    [self.view addSubview:self.header];
    UIView *hair = [[UIView alloc] init];
    hair.tag = 61; hair.backgroundColor = [TGTheme line];
    [self.header addSubview:hair];
    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.tag = 62;
    [back setImage:[TGIcons icon:TGIconBack size:24] forState:UIControlStateNormal];
    back.tintColor = [TGTheme accent];
    [back addTarget:self action:@selector(tapBack) forControlEvents:UIControlEventTouchUpInside];
    [self.header addSubview:back];
    UILabel *title = [[UILabel alloc] init];
    title.tag = 63; title.text = @"Settings";
    title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    title.textColor = [TGTheme text];
    [self.header addSubview:title];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleGrouped];
    self.table.backgroundColor = [TGTheme hover];
    self.table.separatorColor = [TGTheme line];
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
}

- (void)viewWillAppear:(BOOL)animated { [super viewWillAppear:animated]; [self.table reloadData]; }

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat W = self.view.bounds.size.width, headH = 54;
    self.header.frame = CGRectMake(0, 0, W, headH);
    [self.header viewWithTag:61].frame = CGRectMake(0, headH - 0.5, W, 0.5);
    UIButton *back = (UIButton *)[self.header viewWithTag:62];
    back.hidden = (self.onBack == nil);
    back.frame = CGRectMake(4, (headH - 40) / 2.0, 40, 40);
    [self.header viewWithTag:63].frame = CGRectMake(self.onBack ? 48 : 16, 0, W - 60, headH);
    self.table.frame = CGRectMake(0, headH, W, self.view.bounds.size.height - headH);
}

- (void)tapBack { if (self.onBack) self.onBack(); }

static NSString *TGBuildStamp(void) {
    return [NSString stringWithFormat:@"%s, %s", __DATE__, __TIME__];
}

// 0 Relay (Address, Connection) · 1 Storage · 2 About (Build) · 3 Disconnect
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 4; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return s == 0 ? 2 : 1; }

- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {
    if (s == 0) return @"Relay";
    if (s == 1) return @"Storage";
    if (s == 2) return @"About";
    return nil;
}
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s {
    if (s == 1) return @"When a file opens in VLC or Books, that app keeps its own copy, so "
                       "Telegraph removes its — otherwise a 16 GB iPad carries two of everything.";
    if (s == 2) return @"The date this build was compiled. Check it on the iPad to be sure you're "
                       "running the newest build before reporting anything.";
    return nil;
}
- (void)tableView:(UITableView *)t willDisplayHeaderView:(UIView *)v forSection:(NSInteger)s {
    if ([v isKindOfClass:[UITableViewHeaderFooterView class]])
        ((UITableViewHeaderFooterView *)v).textLabel.textColor = [TGTheme faint];
}
- (void)tableView:(UITableView *)t willDisplayFooterView:(UIView *)v forSection:(NSInteger)s {
    if ([v isKindOfClass:[UITableViewHeaderFooterView class]])
        ((UITableViewHeaderFooterView *)v).textLabel.textColor = [TGTheme faint];
}

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [[UITableViewCell alloc]
        initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    cell.backgroundColor = [TGTheme bg];
    cell.textLabel.textColor = [TGTheme text];
    cell.detailTextLabel.textColor = [TGTheme dim];
    UIView *sel = [[UIView alloc] init]; sel.backgroundColor = [TGTheme sel];
    cell.selectedBackgroundView = sel;

    if (ip.section == 0 && ip.row == 0) {
        cell.textLabel.text = @"Address";
        cell.detailTextLabel.text = [TGApp shared].baseURLString ?: @"—";
        cell.detailTextLabel.font = [UIFont systemFontOfSize:12.5];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else if (ip.section == 0 && ip.row == 1) {
        cell.textLabel.text = @"Connection";
        cell.detailTextLabel.text = self.statusText;
        cell.detailTextLabel.textColor = self.statusColor;
    } else if (ip.section == 1) {
        cell.textLabel.text = @"Remove copy after opening";
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        UISwitch *sw = [[UISwitch alloc] init];
        sw.on = [TGApp shared].removeAfterHandoff;
        sw.onTintColor = [TGTheme accent];
        [sw addTarget:self action:@selector(toggleHandoff:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
    } else if (ip.section == 2) {
        cell.textLabel.text = @"Build";
        cell.detailTextLabel.text = TGBuildStamp();
        cell.detailTextLabel.font = [UIFont systemFontOfSize:12.5];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else {
        cell.textLabel.text = @"Disconnect";
        cell.textLabel.textColor = [TGTheme danger];
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
    }
    return cell;
}

- (void)toggleHandoff:(UISwitch *)sw { [TGApp shared].removeAfterHandoff = sw.on; }

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == 0 && ip.row == 1) {
        self.statusText = @"Checking…"; self.statusColor = [TGTheme dim];
        [self.table reloadData];
        [[TGApp shared].client health:^(NSError *e) {
            self.statusText = e ? @"Unreachable" : @"Connected";
            self.statusColor = e ? [TGTheme danger] : [TGTheme green];
            [self.table reloadData];
        }];
    } else if (ip.section == 3) {
        UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Disconnect"
            message:@"Forget the relay address and token? Downloaded files stay on the iPad."
            preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Disconnect" style:UIAlertActionStyleDestructive
            handler:^(UIAlertAction *x) { [[TGApp shared] signOut]; }]];
        [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:a animated:YES completion:nil];
    }
}

@end
