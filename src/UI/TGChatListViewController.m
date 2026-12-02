#import "TGChatListViewController.h"
#import "TGChat.h"
#import "TGMessage.h"
#import "TGFile.h"
#import "TGChatCell.h"
#import "TGApp.h"
#import "TGRelayClient.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGDownloadFlow.h"

@interface TGChatListViewController () <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UIView *topBar;
@property (nonatomic, strong) UIButton *menuBtn;
@property (nonatomic, strong) UIButton *backBtn;
@property (nonatomic, strong) UIButton *dlBtn;
@property (nonatomic, strong) UIView *pill;
@property (nonatomic, strong) UITextField *field;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UILabel *empty;

@property (nonatomic, strong) NSArray<TGChat *> *chats;
@property (nonatomic, strong) NSArray<TGMessage *> *results;
@property (nonatomic, strong, readwrite) TGChat *selectedChat;
@property (nonatomic) BOOL searching;
@end

@implementation TGChatListViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [TGTheme bg];

    self.topBar = [[UIView alloc] init];
    self.topBar.backgroundColor = [TGTheme bg];
    [self.view addSubview:self.topBar];
    UIView *hair = [[UIView alloc] init];
    hair.tag = 77;
    hair.backgroundColor = [TGTheme line];
    [self.topBar addSubview:hair];

    self.menuBtn = [self barButton:TGIconMenu action:@selector(tapMenu)];
    self.backBtn = [self barButton:TGIconBack action:@selector(exitSearch)];
    self.backBtn.hidden = YES;
    self.dlBtn   = [self barButton:TGIconDownloads action:@selector(tapDownloads)];
    [self.topBar addSubview:self.menuBtn];
    [self.topBar addSubview:self.backBtn];
    [self.topBar addSubview:self.dlBtn];

    self.pill = [[UIView alloc] init];
    self.pill.backgroundColor = [TGTheme hover];
    self.pill.layer.cornerRadius = 18;
    [self.topBar addSubview:self.pill];
    UIImageView *mag = [[UIImageView alloc] initWithImage:[TGIcons icon:TGIconSearch size:16]];
    mag.tag = 88;
    mag.tintColor = [TGTheme dim];
    [self.pill addSubview:mag];
    self.field = [[UITextField alloc] init];
    self.field.placeholder = @"Search";
    self.field.font = [UIFont systemFontOfSize:14];
    self.field.textColor = [TGTheme text];
    self.field.delegate = self;
    self.field.returnKeyType = UIReturnKeySearch;
    self.field.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.field.autocorrectionType = UITextAutocorrectionTypeNo;
    [self.field addTarget:self action:@selector(fieldChanged) forControlEvents:UIControlEventEditingChanged];
    [self.pill addSubview:self.field];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [TGTheme bg];
    self.table.separatorColor = [TGTheme line];
    self.table.separatorInset = UIEdgeInsetsMake(0, 72, 0, 0);
    self.table.rowHeight = 64;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.tableFooterView = [[UIView alloc] init];
    [self.table registerClass:[TGChatCell class] forCellReuseIdentifier:@"chat"];
    [self.view addSubview:self.table];

    self.empty = [[UILabel alloc] init];
    self.empty.textColor = [TGTheme faint];
    self.empty.font = [UIFont systemFontOfSize:15];
    self.empty.textAlignment = NSTextAlignmentCenter;
    self.empty.numberOfLines = 0;

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reload)
        name:TGConfigChanged object:nil];
}

- (UIButton *)barButton:(TGIcon)icon action:(SEL)action {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setImage:[TGIcons icon:icon size:24] forState:UIControlStateNormal];
    b.tintColor = [TGTheme dim];
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (!self.chats && [TGApp shared].isConfigured) [self reload];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat W = self.view.bounds.size.width;
    CGFloat barH = 52;
    self.topBar.frame = CGRectMake(0, 0, W, barH);
    [self.topBar viewWithTag:77].frame = CGRectMake(0, barH - 0.5, W, 0.5);

    UIButton *leading = self.searching ? self.backBtn : self.menuBtn;
    leading.frame = CGRectMake(4, (barH - 40) / 2.0, 40, 40);
    CGFloat rightEdge = W - 8;
    if (!self.searching) {
        self.dlBtn.frame = CGRectMake(W - 44, (barH - 40) / 2.0, 40, 40);
        rightEdge = W - 48;
    }
    CGFloat pillX = 48;
    self.pill.frame = CGRectMake(pillX, (barH - 36) / 2.0, rightEdge - pillX, 36);
    [self.pill viewWithTag:88].frame = CGRectMake(12, 10, 16, 16);
    self.field.frame = CGRectMake(36, 0, self.pill.bounds.size.width - 44, 36);

    self.table.frame = CGRectMake(0, barH, W, self.view.bounds.size.height - barH);
    self.empty.frame = CGRectInset(self.table.bounds, 24, 0);
}

#pragma mark - actions

- (void)tapMenu { [self.delegate chatListTapMenu:self]; }
- (void)tapDownloads { [self.delegate chatListTapDownloads:self]; }

- (void)setSearching:(BOOL)searching {
    _searching = searching;
    self.menuBtn.hidden = searching;
    self.backBtn.hidden = !searching;
    self.dlBtn.hidden = searching;
    [self.view setNeedsLayout];
    [self.table reloadData];
}

- (void)exitSearch {
    self.field.text = @"";
    [self.field resignFirstResponder];
    self.results = nil;
    [self setSearching:NO];
}

- (void)textFieldDidBeginEditing:(UITextField *)textField {
    if (!self.searching) [self setSearching:YES];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self runSearch];
    return YES;
}

- (void)fieldChanged {
    if (self.field.text.length == 0) { self.results = nil; [self.table reloadData]; }
}

- (void)runSearch {
    NSString *q = [self.field.text stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!q.length || !self.searching) return;
    TGRelayClient *c = [TGApp shared].client;
    if (!c) return;
    self.empty.text = @"Searching every chat…";
    self.table.backgroundView = self.empty;
    [c search:q chat:0 filesOnly:YES limit:40 done:^(NSArray *items, NSError *e) {
        if (!self.searching) return;
        if (e) { self.empty.text = e.localizedDescription; self.table.backgroundView = self.empty; return; }
        self.results = items;
        self.empty.text = items.count ? @"" : [NSString stringWithFormat:@"No files for “%@”.\nMessage a bot directly.", q];
        self.table.backgroundView = items.count ? nil : self.empty;
        [self.table reloadData];
    }];
}

#pragma mark - data

- (void)reload {
    TGRelayClient *c = [TGApp shared].client;
    if (!c) return;
    [c dialogs:80 done:^(NSArray *items, NSError *e) {
        if (e) {
            self.empty.text = e.localizedDescription;
            self.table.backgroundView = self.empty;
            return;
        }
        self.chats = items;
        if (!self.searching) {
            self.table.backgroundView = items.count ? nil : self.empty;
            [self.table reloadData];
        }
    }];
}

- (void)highlightChat:(TGChat *)chat {
    self.selectedChat = chat;
    [self.table reloadData];
}

#pragma mark - table

- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return self.searching ? self.results.count : self.chats.count;
}

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    if (self.searching) {
        static NSString *rid = @"res";
        UITableViewCell *cell = [t dequeueReusableCellWithIdentifier:rid];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:rid];
            cell.backgroundColor = [TGTheme bg];
            cell.textLabel.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightMedium];
            cell.textLabel.textColor = [TGTheme text];
            cell.textLabel.numberOfLines = 1;
            cell.detailTextLabel.font = [UIFont systemFontOfSize:12.5];
            cell.detailTextLabel.textColor = [TGTheme dim];
            UIView *sel = [[UIView alloc] init]; sel.backgroundColor = [TGTheme sel];
            cell.selectedBackgroundView = sel;
        }
        TGMessage *m = self.results[ip.row];
        TGFile *f = m.file;
        cell.textLabel.text = [f displayName];
        cell.detailTextLabel.text = [TGFile humanSize:f.size];
        return cell;
    }
    TGChatCell *cell = [t dequeueReusableCellWithIdentifier:@"chat" forIndexPath:ip];
    TGChat *chat = self.chats[ip.row];
    [cell configureWithChat:chat client:[TGApp shared].client];
    cell.contentView.backgroundColor = (self.selectedChat && self.selectedChat.chatId == chat.chatId)
        ? [TGTheme sel] : [UIColor clearColor];
    return cell;
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (self.searching) {
        TGMessage *m = self.results[ip.row];
        if (m.file) [TGDownloadFlow offerFile:m.file fromViewController:self];
        return;
    }
    TGChat *chat = self.chats[ip.row];
    self.selectedChat = chat;
    [self.table reloadData];
    [self.delegate chatList:self didSelectChat:chat];
}

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

@end
