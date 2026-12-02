#import "TGDownloadsViewController.h"
#import "TGDownloadManager.h"
#import "TGHandoff.h"
#import "TGHUD.h"
#import "TGFile.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGApp.h"

@interface TGDownloadsViewController () <UITableViewDataSource, UITableViewDelegate,
                                        UIDocumentInteractionControllerDelegate>
@property (nonatomic, strong) UIView *header;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray<NSDictionary *> *active;
@property (nonatomic, strong) NSArray<NSURL *> *local;
@property (nonatomic, strong) UIDocumentInteractionController *doc;
@property (nonatomic, strong) NSURL *pending;
@end

@implementation TGDownloadsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [TGTheme bg];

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
    title.tag = 63;
    title.text = @"Downloads";
    title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    title.textColor = [TGTheme text];
    [self.header addSubview:title];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [TGTheme bg];
    self.table.separatorColor = [TGTheme line];
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 66;
    self.table.tableFooterView = [[UIView alloc] init];
    [self.view addSubview:self.table];

    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(onProgress) name:TGDownloadProgressNotification object:nil];
    [nc addObserver:self selector:@selector(refresh) name:TGDownloadFinishedNotification object:nil];
}

- (void)viewWillAppear:(BOOL)animated { [super viewWillAppear:animated]; [self refresh]; }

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

- (void)refresh {
    self.active = [[TGDownloadManager shared] activeDownloads];
    self.local = [[TGDownloadManager shared] localFiles];
    [self.table reloadData];
}
- (void)onProgress {
    self.active = [[TGDownloadManager shared] activeDownloads];
    [self.table reloadData];
}

#pragma mark - table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 2; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return s == 0 ? self.active.count : self.local.count;
}
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {
    if (s == 0) return self.active.count ? @"Downloading" : nil;
    if (self.local.count) return @"On this iPad";
    return self.active.count ? nil : @"Nothing downloaded yet";
}
- (void)tableView:(UITableView *)t willDisplayHeaderView:(UIView *)v forSection:(NSInteger)s {
    if ([v isKindOfClass:[UITableViewHeaderFooterView class]]) {
        ((UITableViewHeaderFooterView *)v).textLabel.textColor = [TGTheme dim];
    }
}

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    if (ip.section == 0) {
        static NSString *rid = @"active";
        UITableViewCell *cell = [t dequeueReusableCellWithIdentifier:rid];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:rid];
            cell.backgroundColor = [TGTheme bg];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            cell.textLabel.textColor = [TGTheme text];
            cell.textLabel.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightMedium];
            cell.detailTextLabel.textColor = [TGTheme accent];
            cell.detailTextLabel.font = [UIFont systemFontOfSize:12];
            UIProgressView *pv = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
            pv.tag = 99; pv.progressTintColor = [TGTheme accent]; pv.trackTintColor = [TGTheme line];
            pv.translatesAutoresizingMaskIntoConstraints = NO;
            [cell.contentView addSubview:pv];
            [NSLayoutConstraint activateConstraints:@[
                [pv.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor constant:16],
                [pv.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor constant:-16],
                [pv.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor constant:-10],
            ]];
        }
        NSDictionary *d = self.active[ip.row];
        long long rec = [d[@"received"] longLongValue], tot = [d[@"total"] longLongValue];
        cell.textLabel.text = d[@"name"];
        float frac = tot > 0 ? (float)rec / (float)tot : 0;
        cell.detailTextLabel.text = tot > 0
            ? [NSString stringWithFormat:@"%.0f%%  ·  %@ / %@", frac * 100,
               [TGFile humanSize:rec], [TGFile humanSize:tot]]
            : [TGFile humanSize:rec];
        [(UIProgressView *)[cell.contentView viewWithTag:99] setProgress:frac animated:NO];
        return cell;
    }
    static NSString *rid = @"local";
    UITableViewCell *cell = [t dequeueReusableCellWithIdentifier:rid];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:rid];
        cell.backgroundColor = [TGTheme bg];
        cell.textLabel.textColor = [TGTheme text];
        cell.textLabel.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightMedium];
        cell.textLabel.numberOfLines = 2;
        cell.detailTextLabel.textColor = [TGTheme dim];
        cell.detailTextLabel.font = [UIFont systemFontOfSize:12];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        UIView *sel = [[UIView alloc] init]; sel.backgroundColor = [TGTheme sel];
        cell.selectedBackgroundView = sel;
    }
    NSURL *u = self.local[ip.row];
    cell.textLabel.text = [u lastPathComponent];
    NSNumber *sz = nil; [u getResourceValue:&sz forKey:NSURLFileSizeKey error:nil];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@  ·  tap to open in VLC",
        [TGFile humanSize:sz.longLongValue]];
    return cell;
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (ip.section != 1) return;
    NSURL *u = self.local[ip.row];
    UITableViewCell *cell = [t cellForRowAtIndexPath:ip];
    [self handOff:u fromView:(cell ? cell : self.view)];
}

#pragma mark - handoff

- (void)handOff:(NSURL *)url fromView:(UIView *)anchor {
    NSString *vlc = [TGHandoff vlcDocumentsDir];
    if (vlc) {
        [TGHUD show:@"Sending to VLC…" in:self.view];
        [TGHandoff moveToVLC:url documents:vlc completion:^(BOOL ok, NSError *e) {
            [TGHUD hide];
            if (ok) {
                [self refresh];
                [self toast:@"In VLC's library — removed the local copy. Open VLC to watch."];
            } else {
                [self shareSheet:url fromView:anchor];
            }
        }];
    } else {
        [self shareSheet:url fromView:anchor];
    }
}

// Fallback when VLC's folder isn't reachable: the system share sheet. Spinner
// while it prepares, and we drop our copy once the target app has taken it.
- (void)shareSheet:(NSURL *)url fromView:(UIView *)anchor {
    [TGHUD show:@"Opening…" in:self.view];
    self.pending = url;
    self.doc = [UIDocumentInteractionController interactionControllerWithURL:url];
    self.doc.delegate = self;
    BOOL shown = [self.doc presentOpenInMenuFromRect:anchor.bounds inView:anchor animated:YES];
    [TGHUD hide];
    if (!shown) {
        self.pending = nil;
        [self alert:@"No app to open this"
            message:@"Nothing offered to open this file. Install VLC for video, or Books for epub/pdf."];
    }
}

- (void)documentInteractionController:(UIDocumentInteractionController *)controller
           didEndSendingToApplication:(NSString *)application {
    if ([TGApp shared].removeAfterHandoff && self.pending) {
        [[TGDownloadManager shared] removeLocalFile:self.pending];
        [self refresh];
        [self toast:@"Opened — removed the local copy."];
    }
    self.pending = nil;
}

#pragma mark - delete

- (BOOL)tableView:(UITableView *)t canEditRowAtIndexPath:(NSIndexPath *)ip { return ip.section == 1; }
- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)style
 forRowAtIndexPath:(NSIndexPath *)ip {
    if (style != UITableViewCellEditingStyleDelete || ip.section != 1) return;
    NSURL *u = self.local[ip.row];
    if ([[TGDownloadManager shared] removeLocalFile:u]) {
        NSMutableArray *m = [self.local mutableCopy];
        [m removeObjectAtIndex:ip.row];
        self.local = m;
        [t deleteRowsAtIndexPaths:@[ip] withRowAnimation:UITableViewRowAnimationAutomatic];
    }
}

- (void)alert:(NSString *)title message:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg
        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)toast:(NSString *)msg {
    UILabel *l = [[UILabel alloc] init];
    l.text = msg; l.textColor = [UIColor whiteColor]; l.font = [UIFont systemFontOfSize:13];
    l.numberOfLines = 0; l.textAlignment = NSTextAlignmentCenter;
    l.backgroundColor = [UIColor colorWithWhite:0.15 alpha:0.95];
    l.layer.cornerRadius = 10; l.layer.masksToBounds = YES;
    CGFloat w = MIN(self.view.bounds.size.width - 48, 340);
    l.frame = CGRectMake((self.view.bounds.size.width - w) / 2.0,
        self.view.bounds.size.height - 90, w, 48);
    l.alpha = 0; [self.view addSubview:l];
    [UIView animateWithDuration:0.25 animations:^{ l.alpha = 1; } completion:^(BOOL x){
        [UIView animateWithDuration:0.3 delay:2.6 options:0 animations:^{ l.alpha = 0; }
            completion:^(BOOL y){ [l removeFromSuperview]; }];
    }];
}

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

@end
