#import "TGDownloadsViewController.h"
#import "TGDownloadManager.h"
#import "TGFile.h"
#import "TGTheme.h"
#import <AVKit/AVKit.h>
#import <AVFoundation/AVFoundation.h>

@interface TGDownloadsViewController ()
@property (nonatomic, strong) NSArray<NSDictionary *> *active;  // {name, received, total}
@property (nonatomic, strong) NSArray<NSURL *> *local;          // files on device
@end

@implementation TGDownloadsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Downloads";
    self.tableView.backgroundColor = [TGTheme bg];
    self.tableView.separatorColor = [TGTheme line];
    self.tableView.rowHeight = 64;
    self.tableView.tableFooterView = [[UIView alloc] init];

    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(onProgress) name:TGDownloadProgressNotification object:nil];
    [nc addObserver:self selector:@selector(onFinished) name:TGDownloadFinishedNotification object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refresh];
}

- (void)refresh {
    self.active = [[TGDownloadManager shared] activeDownloads];
    self.local = [[TGDownloadManager shared] localFiles];
    [self.tableView reloadData];
}

- (void)onProgress {
    self.active = [[TGDownloadManager shared] activeDownloads];
    if (self.active.count && [self.tableView numberOfSections] > 0) {
        [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:0]
            withRowAnimation:UITableViewRowAnimationNone];
    } else {
        [self.tableView reloadData];
    }
}

- (void)onFinished { [self refresh]; }

#pragma mark - table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 2; }

- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return s == 0 ? self.active.count : self.local.count;
}

- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {
    if (s == 0) return self.active.count ? @"Downloading" : nil;
    return self.local.count ? @"On this iPad" : (self.active.count ? nil : @"Nothing downloaded yet");
}

- (void)tableView:(UITableView *)t willDisplayHeaderView:(UIView *)view forSection:(NSInteger)s {
    if ([view isKindOfClass:[UITableViewHeaderFooterView class]]) {
        UITableViewHeaderFooterView *h = (UITableViewHeaderFooterView *)view;
        h.textLabel.textColor = [TGTheme faint];
    }
}

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    if (ip.section == 0) return [self activeCell:t row:ip.row];
    return [self localCell:t row:ip.row];
}

- (UITableViewCell *)activeCell:(UITableView *)t row:(NSInteger)row {
    static NSString *ident = @"active";
    UITableViewCell *cell = [t dequeueReusableCellWithIdentifier:ident];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:ident];
        cell.backgroundColor = [TGTheme card];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.textColor = [TGTheme text];
        cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        cell.textLabel.numberOfLines = 1;
        cell.detailTextLabel.textColor = [TGTheme accent];
        cell.detailTextLabel.font = [UIFont systemFontOfSize:12];
        UIProgressView *pv = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
        pv.tag = 99;
        pv.progressTintColor = [TGTheme accent];
        pv.trackTintColor = [TGTheme line];
        pv.translatesAutoresizingMaskIntoConstraints = NO;
        [cell.contentView addSubview:pv];
        [NSLayoutConstraint activateConstraints:@[
            [pv.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor constant:16],
            [pv.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor constant:-16],
            [pv.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor constant:-10],
        ]];
    }
    NSDictionary *d = self.active[row];
    long long rec = [d[@"received"] longLongValue];
    long long tot = [d[@"total"] longLongValue];
    cell.textLabel.text = d[@"name"];
    float frac = tot > 0 ? (float)rec / (float)tot : 0;
    NSString *pct = tot > 0 ? [NSString stringWithFormat:@"%.0f%%  ·  %@ / %@",
        frac * 100, [TGFile humanSize:rec], [TGFile humanSize:tot]]
        : [TGFile humanSize:rec];
    cell.detailTextLabel.text = pct;
    UIProgressView *pv = [cell.contentView viewWithTag:99];
    [pv setProgress:frac animated:NO];
    return cell;
}

- (UITableViewCell *)localCell:(UITableView *)t row:(NSInteger)row {
    static NSString *ident = @"local";
    UITableViewCell *cell = [t dequeueReusableCellWithIdentifier:ident];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:ident];
        cell.backgroundColor = [TGTheme card];
        cell.textLabel.textColor = [TGTheme text];
        cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        cell.textLabel.numberOfLines = 2;
        cell.detailTextLabel.textColor = [TGTheme dim];
        cell.detailTextLabel.font = [UIFont systemFontOfSize:12];
        UIView *sel = [[UIView alloc] init]; sel.backgroundColor = [TGTheme line];
        cell.selectedBackgroundView = sel;
    }
    NSURL *u = self.local[row];
    cell.textLabel.text = [u lastPathComponent];
    NSNumber *sz = nil; [u getResourceValue:&sz forKey:NSURLFileSizeKey error:nil];
    cell.detailTextLabel.text = [TGFile humanSize:sz.longLongValue];
    return cell;
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (ip.section != 1) return;
    NSURL *u = self.local[ip.row];
    [self play:u];
}

- (void)play:(NSURL *)fileURL {
    NSError *e = nil;
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:&e];
    [[AVAudioSession sharedInstance] setActive:YES error:&e];
    AVPlayerViewController *pc = [[AVPlayerViewController alloc] init];
    pc.player = [AVPlayer playerWithURL:fileURL];
    [self presentViewController:pc animated:YES completion:^{ [pc.player play]; }];
}

#pragma mark - delete

- (BOOL)tableView:(UITableView *)t canEditRowAtIndexPath:(NSIndexPath *)ip {
    return ip.section == 1;
}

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

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

@end
