#import "TGFileListViewController.h"
#import "TGFileCell.h"
#import "TGChat.h"
#import "TGFile.h"
#import "TGApp.h"
#import "TGRelayClient.h"
#import "TGDownloadManager.h"
#import "TGTheme.h"

@interface TGFileListViewController ()
@property (nonatomic, strong) TGChat *chat;
@property (nonatomic, strong) NSArray<TGFile *> *files;
@property (nonatomic, strong) NSSet<NSString *> *localNames;  // filenames already on the iPad, cached
@property (nonatomic, strong) UILabel *empty;
@property (nonatomic, strong) UIView *hud;
@end

@implementation TGFileListViewController

- (instancetype)initWithChat:(TGChat *)chat {
    if ((self = [super initWithStyle:UITableViewStylePlain])) {
        _chat = chat;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.chat.name;
    self.tableView.backgroundColor = [TGTheme bg];
    self.tableView.separatorColor = [TGTheme line];
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 68;
    self.tableView.tableFooterView = [[UIView alloc] init];
    [self.tableView registerClass:[TGFileCell class] forCellReuseIdentifier:@"file"];

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemCompose
        target:self action:@selector(compose)];

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [TGTheme accent];
    [self.refreshControl addTarget:self action:@selector(reload)
        forControlEvents:UIControlEventValueChanged];

    self.empty = [[UILabel alloc] init];
    self.empty.text = @"Loading…";
    self.empty.textColor = [TGTheme faint];
    self.empty.font = [UIFont systemFontOfSize:15];
    self.empty.textAlignment = NSTextAlignmentCenter;
    self.empty.numberOfLines = 0;

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(refreshVisible)
        name:TGDownloadFinishedNotification object:nil];

    [self reload];
}

- (void)reload {
    TGRelayClient *c = [TGApp shared].client;
    if (!c) { [self.refreshControl endRefreshing]; return; }
    [c filesForChat:self.chat.chatId limit:60 done:^(NSArray *items, NSError *e) {
        [self.refreshControl endRefreshing];
        if (e) {
            self.empty.text = e.localizedDescription;
            self.tableView.backgroundView = self.empty;
            return;
        }
        self.files = items;
        if (!items.count) {
            self.empty.text = @"No downloadable files in this chat.";
            self.tableView.backgroundView = self.empty;
        } else {
            self.tableView.backgroundView = nil;
        }
        [self refreshLocalNames];
        [self.tableView reloadData];
    }];
}

- (void)refreshLocalNames {
    NSMutableSet *s = [NSMutableSet set];
    for (NSURL *u in [[TGDownloadManager shared] localFiles]) [s addObject:[u lastPathComponent]];
    self.localNames = s;
}

- (void)refreshVisible { [self refreshLocalNames]; [self.tableView reloadData]; }

#pragma mark - table

- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return self.files.count;
}

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    TGFileCell *cell = [t dequeueReusableCellWithIdentifier:@"file" forIndexPath:ip];
    TGFile *f = self.files[ip.row];
    [cell configureWithFile:f
        downloading:[[TGDownloadManager shared] isDownloadingName:[f displayName]]
        onDevice:[self isOnDevice:f]];
    return cell;
}

- (BOOL)isOnDevice:(TGFile *)f {
    return [self.localNames containsObject:[f displayName]];  // cached — no disk I/O while scrolling
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    TGFile *f = self.files[ip.row];
    if ([self isOnDevice:f]) {
        [self alert:@"Already downloaded"
            message:@"This file is on your iPad — open the Downloads tab to play it."];
        return;
    }
    if ([[TGDownloadManager shared] isDownloadingName:[f displayName]]) {
        [self alert:@"Downloading" message:@"This file is already downloading — see the Downloads tab."];
        return;
    }
    [self probeThenOffer:f];
}

#pragma mark - probe → warn → download

- (void)probeThenOffer:(TGFile *)f {
    [self showHUD:@"Checking format…"];
    TGRelayClient *c = [TGApp shared].client;
    [c probeChat:f.chatId msg:f.msgId done:^(NSDictionary *d, NSError *e) {
        [self hideHUD];
        if (e) {
            // probing failed outright — let them decide on the name alone
            [self offerDownload:f
                heading:@"Couldn't check the format"
                body:[NSString stringWithFormat:@"%@\n\nDownload anyway?", e.localizedDescription]
                danger:YES];
            return;
        }
        BOOL checked = [d[@"checked"] boolValue];
        BOOL playable = [d[@"playable"] boolValue];
        NSString *codec = [d[@"codec"] isKindOfClass:[NSString class]] ? d[@"codec"] : @"unknown";
        NSInteger h = [d[@"height"] integerValue];

        if (!checked) {
            [self offerDownload:f
                heading:@"Couldn't read the format"
                body:@"This may be an archive or an unusual container, so I can't tell if it'll play. Download anyway?"
                danger:YES];
        } else if (playable) {
            NSString *dim = h > 0 ? [NSString stringWithFormat:@"%@ · %ldp", codec, (long)h] : codec;
            [self offerDownload:f
                heading:@"Ready to download"
                body:[NSString stringWithFormat:@"%@\n%@ · %@\n\nThis should play on your iPad.",
                    [f displayName], dim, [TGFile humanSize:f.size]]
                danger:NO];
        } else {
            NSString *dim = h > 0 ? [NSString stringWithFormat:@"%@ at %ldp", codec, (long)h] : codec;
            [self offerDownload:f
                heading:@"Your iPad probably can't play this"
                body:[NSString stringWithFormat:@"It's %@. The iPad 2 only plays H.264, so this likely won't open. Download anyway?", dim]
                danger:YES];
        }
    }];
}

- (void)offerDownload:(TGFile *)f heading:(NSString *)heading body:(NSString *)body danger:(BOOL)danger {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:heading
        message:body preferredStyle:UIAlertControllerStyleAlert];
    NSString *go = danger ? @"Download anyway" : @"Download";
    [a addAction:[UIAlertAction actionWithTitle:go
        style:(danger ? UIAlertActionStyleDestructive : UIAlertActionStyleDefault)
        handler:^(UIAlertAction *x) { [self startDownload:f]; }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)startDownload:(TGFile *)f {
    [[TGDownloadManager shared] startChat:f.chatId msg:f.msgId
        name:[f displayName] size:f.size usingClient:[TGApp shared].client];
    [self.tableView reloadData];
    [self alert:@"Downloading"
        message:@"It's downloading in the background — watch it on the Downloads tab. You can lock the iPad; it keeps going."];
}

#pragma mark - compose (minimal send)

- (void)compose {
    UIAlertController *a = [UIAlertController
        alertControllerWithTitle:[NSString stringWithFormat:@"Message %@", self.chat.name]
        message:nil preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Message"; }];
    [a addAction:[UIAlertAction actionWithTitle:@"Send" style:UIAlertActionStyleDefault
        handler:^(UIAlertAction *x) {
        NSString *txt = a.textFields.firstObject.text;
        if (!txt.length) return;
        [[TGApp shared].client sendToChat:self.chat.chatId text:txt done:^(NSError *e) {
            if (e) [self alert:@"Didn't send" message:e.localizedDescription];
        }];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

#pragma mark - small ui helpers

- (void)alert:(NSString *)title message:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title
        message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)showHUD:(NSString *)text {
    [self hideHUD];
    UIView *dim = [[UIView alloc] initWithFrame:self.navigationController.view.bounds];
    dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35];
    dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    UIView *card = [[UIView alloc] init];
    card.backgroundColor = [TGTheme card];
    card.layer.cornerRadius = 12;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    [dim addSubview:card];
    UIActivityIndicatorView *sp = [[UIActivityIndicatorView alloc]
        initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite];
    [sp startAnimating];
    sp.translatesAutoresizingMaskIntoConstraints = NO;
    UILabel *l = [[UILabel alloc] init];
    l.text = text; l.textColor = [TGTheme text]; l.font = [UIFont systemFontOfSize:15];
    l.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:sp]; [card addSubview:l];
    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:dim.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:dim.centerYAnchor],
        [sp.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20],
        [sp.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
        [l.leadingAnchor constraintEqualToAnchor:sp.trailingAnchor constant:14],
        [l.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-20],
        [l.topAnchor constraintEqualToAnchor:card.topAnchor constant:20],
        [l.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-20],
    ]];
    [self.navigationController.view addSubview:dim];
    self.hud = dim;
}

- (void)hideHUD { [self.hud removeFromSuperview]; self.hud = nil; }

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

@end
