#import "TGMessagesViewController.h"
#import "TGBubbleCell.h"
#import "TGDownloadFlow.h"
#import "TGChat.h"
#import "TGMessage.h"
#import "TGApp.h"
#import "TGRelayClient.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGImageCache.h"
#import "TGHUD.h"

@interface TGMessagesViewController () <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic) long long chatId;
@property (nonatomic, copy) NSString *titleText;
@property (nonatomic, copy) NSString *subtitleText;
@property (nonatomic) BOOL hasPhoto;
@property (nonatomic) BOOL saved;

@property (nonatomic, strong) UIView *header;
@property (nonatomic, strong) UIView *avatarBG;
@property (nonatomic, strong) UILabel *avatarInitial;
@property (nonatomic, strong) UIImageView *avatarPhoto;
@property (nonatomic, strong) UIImageView *avatarBookmark;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *statusLabel;

@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UIView *composeBar;
@property (nonatomic, strong) UITextField *input;
@property (nonatomic, strong) UIButton *sendBtn;

@property (nonatomic, strong) NSArray *items;          // NSString (day) or TGMessage
@property (nonatomic, strong) NSArray<TGMessage *> *messages;
@property (nonatomic, strong) UILabel *empty;
@property (nonatomic) CGFloat kbHeight;
@end

@implementation TGMessagesViewController

- (instancetype)initWithChat:(TGChat *)chat {
    return [self initWithChatId:chat.chatId title:chat.name subtitle:[chat subtitle]
                          photo:chat.hasPhoto saved:NO];
}

- (instancetype)initWithChatId:(long long)chatId title:(NSString *)title
                      subtitle:(NSString *)subtitle photo:(BOOL)photo saved:(BOOL)saved {
    if ((self = [super init])) {
        _chatId = chatId;
        _titleText = [title copy];
        _subtitleText = [subtitle copy];
        _hasPhoto = photo;
        _saved = saved;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    UIImage *wall = [UIImage imageNamed:@"wall"];
    self.view.backgroundColor = wall ? [UIColor colorWithPatternImage:wall] : [TGTheme wall];

    [self buildHeader];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.table registerClass:[TGBubbleCell class] forCellReuseIdentifier:@"bub"];
    [self.view addSubview:self.table];

    [self buildComposeBar];

    self.empty = [[UILabel alloc] init];
    self.empty.text = @"Loading…";
    self.empty.textColor = [TGTheme dim];
    self.empty.font = [UIFont systemFontOfSize:14];
    self.empty.textAlignment = NSTextAlignmentCenter;
    self.empty.numberOfLines = 0;

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(kbChange:)
        name:UIKeyboardWillChangeFrameNotification object:nil];

    [self load];
}

- (void)buildHeader {
    self.header = [[UIView alloc] init];
    self.header.backgroundColor = [TGTheme bg];
    [self.view addSubview:self.header];
    UIView *hair = [[UIView alloc] init];
    hair.tag = 61; hair.backgroundColor = [TGTheme line];
    [self.header addSubview:hair];

    self.avatarBG = [[UIView alloc] init];
    self.avatarBG.layer.cornerRadius = 19;
    self.avatarBG.layer.masksToBounds = YES;
    self.avatarBG.backgroundColor = self.saved ? [TGTheme accent] : [TGTheme peerColorForId:self.chatId];
    [self.header addSubview:self.avatarBG];

    self.avatarInitial = [[UILabel alloc] init];
    self.avatarInitial.textColor = [UIColor whiteColor];
    self.avatarInitial.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    self.avatarInitial.textAlignment = NSTextAlignmentCenter;
    unichar c0 = self.titleText.length ? [self.titleText characterAtIndex:0] : '#';
    self.avatarInitial.text = [[NSString stringWithCharacters:&c0 length:1] uppercaseString];
    [self.avatarBG addSubview:self.avatarInitial];

    self.avatarPhoto = [[UIImageView alloc] init];
    self.avatarPhoto.contentMode = UIViewContentModeScaleAspectFill;
    self.avatarPhoto.clipsToBounds = YES;
    [self.avatarBG addSubview:self.avatarPhoto];

    if (self.saved) {
        self.avatarInitial.hidden = YES;
        self.avatarBookmark = [[UIImageView alloc] initWithImage:[TGIcons icon:TGIconBookmark size:20]];
        self.avatarBookmark.tintColor = [UIColor whiteColor];
        [self.avatarBG addSubview:self.avatarBookmark];
    } else if (self.hasPhoto) {
        TGRelayClient *c = [TGApp shared].client;
        if (c) {
            NSString *key = [NSString stringWithFormat:@"avatar:%lld", self.chatId];
            [self.avatarPhoto tg_setImageKey:key request:[c avatarRequestForChat:self.chatId]
                                    maxPixel:80 placeholder:nil];
        }
    }

    self.nameLabel = [[UILabel alloc] init];
    self.nameLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    self.nameLabel.textColor = [TGTheme text];
    self.nameLabel.text = self.titleText;
    [self.header addSubview:self.nameLabel];

    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.font = [UIFont systemFontOfSize:12.5];
    self.statusLabel.textColor = [TGTheme dim];
    self.statusLabel.text = self.subtitleText;
    [self.header addSubview:self.statusLabel];

    UIButton *search = [UIButton buttonWithType:UIButtonTypeSystem];
    [search setImage:[TGIcons icon:TGIconSearch size:22] forState:UIControlStateNormal];
    search.tintColor = [TGTheme dim];
    search.tag = 62;
    [self.header addSubview:search];
    UIButton *dots = [UIButton buttonWithType:UIButtonTypeSystem];
    [dots setImage:[TGIcons icon:TGIconDots size:22] forState:UIControlStateNormal];
    dots.tintColor = [TGTheme dim];
    dots.tag = 63;
    [self.header addSubview:dots];
}

- (void)buildComposeBar {
    self.composeBar = [[UIView alloc] init];
    self.composeBar.backgroundColor = [TGTheme bg];
    [self.view addSubview:self.composeBar];
    UIView *line = [[UIView alloc] init];
    line.tag = 71; line.backgroundColor = [TGTheme line];
    [self.composeBar addSubview:line];

    UIButton *attach = [UIButton buttonWithType:UIButtonTypeSystem];
    [attach setImage:[TGIcons icon:TGIconAttach size:24] forState:UIControlStateNormal];
    attach.tintColor = [TGTheme dim];
    attach.tag = 72;
    [self.composeBar addSubview:attach];

    UIView *pill = [[UIView alloc] init];
    pill.tag = 73;
    pill.backgroundColor = [TGTheme hover];
    pill.layer.cornerRadius = 19;
    [self.composeBar addSubview:pill];

    self.input = [[UITextField alloc] init];
    self.input.placeholder = @"Message";
    self.input.textColor = [TGTheme text];
    self.input.font = [UIFont systemFontOfSize:15];
    self.input.returnKeyType = UIReturnKeySend;
    self.input.delegate = self;
    [pill addSubview:self.input];

    self.sendBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.sendBtn.backgroundColor = [TGTheme accent];
    self.sendBtn.layer.cornerRadius = 19;
    [self.sendBtn setImage:[TGIcons icon:TGIconSend size:20] forState:UIControlStateNormal];
    self.sendBtn.tintColor = [UIColor whiteColor];
    [self.sendBtn addTarget:self action:@selector(send) forControlEvents:UIControlEventTouchUpInside];
    [self.composeBar addSubview:self.sendBtn];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat W = self.view.bounds.size.width;
    CGFloat H = self.view.bounds.size.height;
    CGFloat headH = 54;
    self.header.frame = CGRectMake(0, 0, W, headH);
    [self.header viewWithTag:61].frame = CGRectMake(0, headH - 0.5, W, 0.5);
    self.avatarBG.frame = CGRectMake(12, (headH - 38) / 2.0, 38, 38);
    self.avatarInitial.frame = self.avatarBG.bounds;
    self.avatarPhoto.frame = self.avatarBG.bounds;
    self.avatarBookmark.frame = CGRectMake(9, 9, 20, 20);

    UIButton *dots = (UIButton *)[self.header viewWithTag:63];
    UIButton *search = (UIButton *)[self.header viewWithTag:62];
    dots.frame = CGRectMake(W - 44, (headH - 40) / 2.0, 40, 40);
    search.frame = CGRectMake(W - 86, (headH - 40) / 2.0, 40, 40);

    CGFloat nameX = 60, nameR = W - 92;
    self.nameLabel.frame = CGRectMake(nameX, 9, nameR - nameX, 19);
    self.statusLabel.frame = CGRectMake(nameX, 29, nameR - nameX, 16);

    CGFloat composeH = 56;
    CGFloat composeY = H - composeH - self.kbHeight;
    self.composeBar.frame = CGRectMake(0, composeY, W, composeH + self.kbHeight);
    [self.composeBar viewWithTag:71].frame = CGRectMake(0, 0, W, 0.5);
    [self.composeBar viewWithTag:72].frame = CGRectMake(6, 8, 40, 40);
    self.sendBtn.frame = CGRectMake(W - 50, 8, 40, 40);
    UIView *pill = [self.composeBar viewWithTag:73];
    pill.frame = CGRectMake(50, 9, W - 50 - 56, 38);
    self.input.frame = CGRectMake(14, 0, pill.bounds.size.width - 28, 38);

    self.table.frame = CGRectMake(0, headH, W, composeY - headH);
    self.empty.frame = CGRectInset(self.table.bounds, 24, 0);
}

#pragma mark - load / grouping

- (void)load {
    TGRelayClient *c = [TGApp shared].client;
    if (!c) return;
    [c messagesForChat:self.chatId limit:40 done:^(NSArray *items, NSError *e) {
        if (e) { self.empty.text = e.localizedDescription; self.table.backgroundView = self.empty; return; }
        self.messages = items;
        [self rebuildItems];
        self.table.backgroundView = items.count ? nil : self.empty;
        if (!items.count) self.empty.text = @"No messages yet.";
        [self.table reloadData];
        [self scrollToBottom:NO];
    }];
}

- (void)rebuildItems {
    NSMutableArray *out = [NSMutableArray array];
    NSString *lastDay = nil;
    for (TGMessage *m in self.messages) {
        NSString *day = [self dayLabel:m.dateISO];
        if (day.length && ![day isEqualToString:lastDay]) {
            [out addObject:day];
            lastDay = day;
        }
        [out addObject:m];
    }
    self.items = out;
}

- (NSString *)dayLabel:(NSString *)iso {
    if (!iso.length) return nil;
    static NSDateFormatter *parser;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        parser = [[NSDateFormatter alloc] init];
        parser.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        parser.dateFormat = @"yyyy-MM-dd'T'HH:mm:ssZZZZZ";
    });
    NSDate *d = [parser dateFromString:iso];
    if (!d) return nil;
    NSCalendar *cal = [NSCalendar currentCalendar];
    if ([cal isDateInToday:d]) return @"Today";
    if ([cal isDateInYesterday:d]) return @"Yesterday";
    NSDateFormatter *f = [[NSDateFormatter alloc] init];
    f.dateFormat = @"MMMM d";
    return [f stringFromDate:d];
}

- (void)scrollToBottom:(BOOL)animated {
    NSInteger n = self.items.count;
    if (n == 0) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        if ((NSInteger)self.items.count == 0) return;
        [self.table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:self.items.count - 1 inSection:0]
            atScrollPosition:UITableViewScrollPositionBottom animated:animated];
    });
}

#pragma mark - table

- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return self.items.count; }

- (CGFloat)tableView:(UITableView *)t heightForRowAtIndexPath:(NSIndexPath *)ip {
    id item = self.items[ip.row];
    if ([item isKindOfClass:[NSString class]]) return 34;
    return [TGBubbleCell heightForMessage:item width:t.bounds.size.width];
}

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    id item = self.items[ip.row];
    if ([item isKindOfClass:[NSString class]]) {
        static NSString *rid = @"day";
        UITableViewCell *cell = [t dequeueReusableCellWithIdentifier:rid];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:rid];
            cell.backgroundColor = [UIColor clearColor];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            UILabel *chip = [[UILabel alloc] init];
            chip.tag = 90;
            chip.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
            chip.textColor = [UIColor whiteColor];
            chip.textAlignment = NSTextAlignmentCenter;
            chip.backgroundColor = [UIColor colorWithWhite:0 alpha:0.14];
            chip.layer.cornerRadius = 11;
            chip.layer.masksToBounds = YES;
            [cell.contentView addSubview:chip];
        }
        UILabel *chip = [cell.contentView viewWithTag:90];
        chip.text = item;
        CGSize sz = [item sizeWithAttributes:@{NSFontAttributeName: chip.font}];
        CGFloat w = sz.width + 22, x = (t.bounds.size.width - w) / 2.0;
        chip.frame = CGRectMake(x, 5, w, 22);
        return cell;
    }

    TGMessage *m = item;
    TGBubbleCell *cell = [t dequeueReusableCellWithIdentifier:@"bub" forIndexPath:ip];
    [cell configureWithMessage:m client:[TGApp shared].client];
    __weak typeof(self) ws = self;
    if (m.file) {
        TGMessage *mm = m;
        cell.onFileTap = ^{ [TGDownloadFlow offerFile:mm.file fromViewController:ws]; };
    }
    cell.onButtonTap = ^(TGButton *b) { [ws handleButton:b message:m]; };
    cell.onLinkTap = ^(NSString *target) { [ws openTarget:target]; };
    return cell;
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:NO];
}

#pragma mark - buttons & links

- (void)handleButton:(TGButton *)b message:(TGMessage *)m {
    if ([b isURL]) { [self openTarget:b.url]; return; }
    // callback button → fire the bot through the relay, then catch its reply
    [TGHUD show:@"Working…" in:self.view];
    [[TGApp shared].client pressChat:m.chatId msg:m.msgId row:b.row col:b.col done:^(NSDictionary *d, NSError *e) {
        [TGHUD hide];
        NSString *url = [d[@"url"] isKindOfClass:[NSString class]] ? d[@"url"] : nil;
        if (url.length) { [self openTarget:url]; return; }
        NSString *answer = [d[@"answer"] isKindOfClass:[NSString class]] ? d[@"answer"] : nil;
        if (answer.length) [self toast:answer];
        for (NSNumber *delay in @[@1.5, @4.0, @9.0]) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay.doubleValue * NSEC_PER_SEC)),
                dispatch_get_main_queue(), ^{ [self load]; });
        }
    }];
}

- (void)openTarget:(NSString *)target {
    if (!target.length) return;
    if ([target rangeOfString:@"t.me"].location == NSNotFound) { [self showLink:target]; return; }
    [TGHUD show:@"Opening…" in:self.view];
    [[TGApp shared].client resolveLink:target done:^(NSDictionary *d, NSError *e) {
        [TGHUD hide];
        if (!d) { [self showLink:target]; return; }
        if ([d[@"joined"] boolValue] && d[@"id"]) {
            [self requestOpenChatId:[d[@"id"] longLongValue] name:d[@"name"]];
        } else if ([d[@"joinable"] boolValue]) {
            NSString *name = [d[@"name"] isKindOfClass:[NSString class]] ? d[@"name"] : @"this channel";
            UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Join channel?"
                message:[NSString stringWithFormat:@"%@\n\nThe bot wants you to join before it sends the file.", name]
                preferredStyle:UIAlertControllerStyleAlert];
            [a addAction:[UIAlertAction actionWithTitle:@"Join" style:UIAlertActionStyleDefault
                handler:^(UIAlertAction *x) { [self doJoin:target]; }]];
            [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
            [self presentViewController:a animated:YES completion:nil];
        } else {
            [self showLink:target];
        }
    }];
}

- (void)doJoin:(NSString *)target {
    [TGHUD show:@"Joining…" in:self.view];
    [[TGApp shared].client joinLink:target done:^(NSDictionary *d, NSError *e) {
        [TGHUD hide];
        if (d && d[@"id"]) [self requestOpenChatId:[d[@"id"] longLongValue] name:d[@"name"]];
        else [self toast:e.localizedDescription ?: @"Couldn't join"];
    }];
}

- (void)requestOpenChatId:(long long)cid name:(id)name {
    NSDictionary *info = @{ @"id": @(cid),
                           @"name": ([name isKindOfClass:[NSString class]] ? name : @""),
                           @"photo": @YES };
    [[NSNotificationCenter defaultCenter] postNotificationName:TGOpenChatRequest object:nil userInfo:info];
}

- (void)showLink:(NSString *)target {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Link"
        message:target preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Copy" style:UIAlertActionStyleDefault
        handler:^(UIAlertAction *x) { [UIPasteboard generalPasteboard].string = target; }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

#pragma mark - send

- (BOOL)textFieldShouldReturn:(UITextField *)tf { [self send]; return NO; }

- (void)send {
    NSString *txt = [self.input.text stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!txt.length) return;
    self.input.text = @"";

    TGMessage *mine = [[TGMessage alloc] init];
    mine.chatId = self.chatId; mine.text = txt; mine.outgoing = YES; mine.msgId = -1;
    self.messages = [(self.messages ?: @[]) arrayByAddingObject:mine];
    [self rebuildItems];
    self.table.backgroundView = nil;
    [self.table reloadData];
    [self scrollToBottom:YES];

    [[TGApp shared].client sendToChat:self.chatId text:txt done:^(NSError *e) {
        if (e) { [self toast:e.localizedDescription ?: @"Didn't send"]; return; }
        for (NSNumber *delay in @[@2.0, @6.0, @12.0]) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay.doubleValue * NSEC_PER_SEC)),
                dispatch_get_main_queue(), ^{ [self load]; });
        }
    }];
}

#pragma mark - keyboard / toast

- (void)kbChange:(NSNotification *)n {
    CGRect f = [n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect local = [self.view convertRect:f fromView:nil];
    CGFloat overlap = MAX(0, self.view.bounds.size.height - local.origin.y);
    self.kbHeight = overlap;
    [UIView animateWithDuration:0.25 animations:^{ [self.view setNeedsLayout]; [self.view layoutIfNeeded]; }];
    [self scrollToBottom:NO];
}

- (void)toast:(NSString *)msg {
    if (!msg.length) return;
    UILabel *l = [[UILabel alloc] init];
    l.text = msg; l.textColor = [UIColor whiteColor]; l.font = [UIFont systemFontOfSize:13];
    l.numberOfLines = 0; l.textAlignment = NSTextAlignmentCenter;
    l.backgroundColor = [UIColor colorWithWhite:0.15 alpha:0.95];
    l.layer.cornerRadius = 10; l.layer.masksToBounds = YES;
    CGFloat w = MIN(self.view.bounds.size.width - 60, 300);
    l.frame = CGRectMake((self.view.bounds.size.width - w) / 2.0,
        self.view.bounds.size.height - 120, w, 44);
    l.alpha = 0;
    [self.view addSubview:l];
    [UIView animateWithDuration:0.25 animations:^{ l.alpha = 1; } completion:^(BOOL x){
        [UIView animateWithDuration:0.3 delay:2.4 options:0 animations:^{ l.alpha = 0; }
            completion:^(BOOL y){ [l removeFromSuperview]; }];
    }];
}

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

@end
