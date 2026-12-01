#import "TGSettingsViewController.h"
#import "TGApp.h"
#import "TGRelayClient.h"
#import "TGTheme.h"

@interface TGSettingsViewController ()
@property (nonatomic, copy) NSString *statusText;
@property (nonatomic, strong) UIColor *statusColor;
@end

@implementation TGSettingsViewController

- (instancetype)init { return [super initWithStyle:UITableViewStyleGrouped]; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Settings";
    self.tableView.backgroundColor = [TGTheme bg];
    self.tableView.separatorColor = [TGTheme line];
    self.statusText = @"Tap to check";
    self.statusColor = [TGTheme dim];
}

- (void)viewWillAppear:(BOOL)animated { [super viewWillAppear:animated]; [self.tableView reloadData]; }

- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 2; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return s == 0 ? 2 : 1; }

- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {
    return s == 0 ? @"Relay" : nil;
}
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s {
    if (s == 1) return @"Downloads are saved on the iPad under the app's Documents/Downloads. "
                        "Disconnecting forgets the relay address and token; it leaves downloaded files alone.";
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
    cell.backgroundColor = [TGTheme card];
    cell.textLabel.textColor = [TGTheme text];
    cell.detailTextLabel.textColor = [TGTheme dim];
    UIView *sel = [[UIView alloc] init]; sel.backgroundColor = [TGTheme line];
    cell.selectedBackgroundView = sel;

    if (ip.section == 0 && ip.row == 0) {
        cell.textLabel.text = @"Address";
        cell.detailTextLabel.text = [TGApp shared].baseURLString ?: @"—";
        cell.detailTextLabel.font = [UIFont systemFontOfSize:13];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else if (ip.section == 0 && ip.row == 1) {
        cell.textLabel.text = @"Connection";
        cell.detailTextLabel.text = self.statusText;
        cell.detailTextLabel.textColor = self.statusColor;
    } else {
        cell.textLabel.text = @"Disconnect";
        cell.textLabel.textColor = [TGTheme warn];
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
    }
    return cell;
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == 0 && ip.row == 1) {
        self.statusText = @"Checking…"; self.statusColor = [TGTheme dim];
        [self.tableView reloadData];
        [[TGApp shared].client health:^(NSError *e) {
            self.statusText = e ? @"Unreachable" : @"Connected";
            self.statusColor = e ? [TGTheme warn] : [TGTheme accent];
            [self.tableView reloadData];
        }];
    } else if (ip.section == 1) {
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
