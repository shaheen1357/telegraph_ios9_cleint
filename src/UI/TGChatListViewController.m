#import "TGChatListViewController.h"
#import "TGFileListViewController.h"
#import "TGApp.h"
#import "TGRelayClient.h"
#import "TGChat.h"
#import "TGTheme.h"

@interface TGChatListViewController ()
@property (nonatomic, strong) NSArray<TGChat *> *chats;
@property (nonatomic, strong) UILabel *empty;
@end

@implementation TGChatListViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Chats";
    self.tableView.backgroundColor = [TGTheme bg];
    self.tableView.separatorColor = [TGTheme line];
    self.tableView.rowHeight = 64;
    self.tableView.tableFooterView = [[UIView alloc] init];

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [TGTheme accent];
    [self.refreshControl addTarget:self action:@selector(reload)
        forControlEvents:UIControlEventValueChanged];

    self.empty = [[UILabel alloc] init];
    self.empty.text = @"Pull to refresh.";
    self.empty.textColor = [TGTheme faint];
    self.empty.font = [UIFont systemFontOfSize:15];
    self.empty.textAlignment = NSTextAlignmentCenter;

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reload)
        name:TGConfigChanged object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (!self.chats && [TGApp shared].isConfigured) [self reload];
}

- (void)reload {
    TGRelayClient *c = [TGApp shared].client;
    if (!c) { [self.refreshControl endRefreshing]; return; }
    [c dialogs:80 done:^(NSArray *items, NSError *e) {
        [self.refreshControl endRefreshing];
        if (e) {
            self.empty.text = e.localizedDescription;
            self.tableView.backgroundView = self.empty;
            return;
        }
        self.chats = items;
        self.tableView.backgroundView = items.count ? nil : self.empty;
        [self.tableView reloadData];
    }];
}

- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return self.chats.count;
}

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    static NSString *ident = @"chat";
    UITableViewCell *cell = [t dequeueReusableCellWithIdentifier:ident];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle
            reuseIdentifier:ident];
        cell.backgroundColor = [TGTheme card];
        cell.textLabel.textColor = [TGTheme text];
        cell.textLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
        cell.detailTextLabel.textColor = [TGTheme dim];
        cell.detailTextLabel.font = [UIFont systemFontOfSize:13];
        UIView *sel = [[UIView alloc] init];
        sel.backgroundColor = [TGTheme line];
        cell.selectedBackgroundView = sel;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    TGChat *chat = self.chats[ip.row];
    cell.textLabel.text = chat.name;
    NSString *last = chat.last.length ? chat.last : @" ";
    cell.detailTextLabel.text = chat.outgoing ? [@"You: " stringByAppendingString:last] : last;
    return cell;
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    TGChat *chat = self.chats[ip.row];
    TGFileListViewController *vc = [[TGFileListViewController alloc] initWithChat:chat];
    [self.navigationController pushViewController:vc animated:YES];
}

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

@end
