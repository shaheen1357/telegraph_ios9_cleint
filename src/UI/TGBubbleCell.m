#import "TGBubbleCell.h"
#import "TGMessage.h"
#import "TGFile.h"
#import "TGText.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGImageCache.h"
#import "TGRelayClient.h"

static const CGFloat PADX = 9, PADTOP = 6, PADBOT = 6;
static const CGFloat PHOTO_H = 160, CARD_H = 52, BTN_H = 36, BTN_GAP = 3;
static const CGFloat SENDER_H = 18, TIME_H = 14, VTOP = 3, VBOT = 3, SIDE = 10;

typedef struct {
    CGRect bubble, sender, photo, card, text, time;
    CGFloat buttonsY, buttonsH, bubbleContentW;
    NSInteger rows;
    CGFloat total;
} TGGeom;

static NSAttributedString *TGBubbleAttr(TGMessage *m) {
    if (!m.text.length) return nil;
    return [TGText attributedFrom:m.text entities:m.entities
                             font:[UIFont systemFontOfSize:14.5]
                            color:[TGTheme text]
                        linkColor:[TGTheme link]];
}

static TGGeom TGComputeGeom(TGMessage *m, CGFloat width) {
    TGGeom g; memset(&g, 0, sizeof(g));
    if (!m || width < 120) width = MAX(120, width);
    if (!m) { g.total = 1; return g; }

    CGFloat hardMax = width - 2 * SIDE - 8;
    CGFloat maxBubbleW = floorf(width * 0.72f);
    if (maxBubbleW > hardMax) maxBubbleW = hardMax;
    if (maxBubbleW < 200) maxBubbleW = MIN(hardMax, 200);
    if (maxBubbleW < 120) maxBubbleW = 120;

    BOOL hasPhoto = m.hasPhoto;
    BOOL hasCard = (m.file != nil);
    BOOL hasButtons = [m hasButtons];
    BOOL block = hasPhoto || hasCard || hasButtons;

    BOOL hasSender = (m.fwd.length > 0) || (!m.outgoing && m.sender.length > 0);
    CGFloat contentW = maxBubbleW - 2 * PADX;

    NSAttributedString *attr = TGBubbleAttr(m);
    CGFloat textH = 0, textMeasuredW = contentW;
    if (attr) {
        CGRect r = [attr boundingRectWithSize:CGSizeMake(contentW, CGFLOAT_MAX)
            options:(NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading)
            context:nil];
        textH = ceilf(r.size.height) + 1;
        textMeasuredW = ceilf(r.size.width);
    }

    CGFloat bubbleW = maxBubbleW;
    if (!block && attr) {
        CGFloat w = MIN(contentW, textMeasuredW) + 2 * PADX;
        if (w < 86) w = 86;
        bubbleW = MIN(maxBubbleW, w);
        contentW = bubbleW - 2 * PADX;
    }
    g.bubbleContentW = contentW;

    CGFloat y = PADTOP;
    if (hasSender) { g.sender = CGRectMake(PADX, y, contentW, SENDER_H); y += SENDER_H + 2; }
    if (hasPhoto)  { g.photo  = CGRectMake(PADX, y, contentW, PHOTO_H); y += PHOTO_H + 4; }
    if (hasCard)   { g.card   = CGRectMake(PADX, y, contentW, CARD_H);  y += CARD_H + 2; }
    if (attr)      { g.text   = CGRectMake(PADX, y, contentW, textH);   y += textH; }
    y += 2;
    g.time = CGRectMake(bubbleW - PADX - 54, y, 54, TIME_H);
    y += TIME_H + PADBOT;

    CGFloat bubbleX = m.outgoing ? (width - SIDE - bubbleW) : SIDE;
    g.bubble = CGRectMake(bubbleX, VTOP, bubbleW, y);

    CGFloat bottom = CGRectGetMaxY(g.bubble);
    if (hasButtons) {
        g.rows = m.buttons.count;
        g.buttonsH = g.rows * BTN_H + (g.rows - 1) * BTN_GAP;
        g.buttonsY = bottom + 3;
        bottom = g.buttonsY + g.buttonsH;
    }
    g.total = bottom + VBOT;
    return g;
}

@interface TGBubbleCell () <UITextViewDelegate>
@property (nonatomic, strong) UIView *bubble;
@property (nonatomic, strong) UILabel *senderLabel;
@property (nonatomic, strong) UIImageView *photoView;
@property (nonatomic, strong) UIView *cardView;
@property (nonatomic, strong) UIImageView *thumbView;
@property (nonatomic, strong) UILabel *cardName;
@property (nonatomic, strong) UILabel *cardSize;
@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UIView *buttonsBox;
@property (nonatomic, strong) NSArray<TGButton *> *flatButtons;
@property (nonatomic, strong) TGMessage *message;
@end

@implementation TGBubbleCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid {
    if ((self = [super initWithStyle:style reuseIdentifier:rid])) {
        self.backgroundColor = [UIColor clearColor];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _bubble = [[UIView alloc] init];
        _bubble.layer.cornerRadius = 12;
        _bubble.layer.masksToBounds = YES;
        [self.contentView addSubview:_bubble];

        _senderLabel = [[UILabel alloc] init];
        _senderLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        [_bubble addSubview:_senderLabel];

        _photoView = [[UIImageView alloc] init];
        _photoView.contentMode = UIViewContentModeScaleAspectFill;
        _photoView.clipsToBounds = YES;
        _photoView.layer.cornerRadius = 8;
        _photoView.backgroundColor = [TGTheme hover];
        [_bubble addSubview:_photoView];

        _cardView = [[UIView alloc] init];
        [_bubble addSubview:_cardView];
        _thumbView = [[UIImageView alloc] init];
        _thumbView.contentMode = UIViewContentModeCenter;
        _thumbView.clipsToBounds = YES;
        _thumbView.layer.cornerRadius = 9;
        _thumbView.backgroundColor = [UIColor colorWithRed:0.80 green:0.84 blue:0.77 alpha:1];
        _thumbView.tintColor = [UIColor colorWithRed:0.35 green:0.42 blue:0.31 alpha:1];
        [_cardView addSubview:_thumbView];
        _cardName = [[UILabel alloc] init];
        _cardName.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
        _cardName.textColor = [TGTheme text];
        [_cardView addSubview:_cardName];
        _cardSize = [[UILabel alloc] init];
        _cardSize.font = [UIFont systemFontOfSize:12.5];
        _cardSize.textColor = [TGTheme dim];
        [_cardView addSubview:_cardSize];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapCard)];
        [_cardView addGestureRecognizer:tap];

        _textView = [[UITextView alloc] init];
        _textView.editable = NO;
        _textView.scrollEnabled = NO;
        _textView.selectable = YES;
        _textView.delegate = self;
        _textView.backgroundColor = [UIColor clearColor];
        _textView.textContainerInset = UIEdgeInsetsZero;
        _textView.textContainer.lineFragmentPadding = 0;
        [_bubble addSubview:_textView];

        _timeLabel = [[UILabel alloc] init];
        _timeLabel.font = [UIFont systemFontOfSize:11];
        _timeLabel.textColor = [TGTheme dim];
        _timeLabel.textAlignment = NSTextAlignmentRight;
        [_bubble addSubview:_timeLabel];

        _buttonsBox = [[UIView alloc] init];
        [self.contentView addSubview:_buttonsBox];
    }
    return self;
}

+ (CGFloat)heightForMessage:(TGMessage *)m width:(CGFloat)width {
    return TGComputeGeom(m, width).total;
}

- (void)configureWithMessage:(TGMessage *)m client:(TGRelayClient *)client {
    self.message = m;
    self.bubble.backgroundColor = m.outgoing ? [TGTheme outBubble] : [TGTheme inBubble];

    BOOL hasSender = (m.fwd.length > 0) || (!m.outgoing && m.sender.length > 0);
    self.senderLabel.hidden = !hasSender;
    if (hasSender) {
        if (m.fwd.length) {
            self.senderLabel.textColor = [TGTheme dim];
            self.senderLabel.text = [@"Forwarded from " stringByAppendingString:m.fwd];
        } else {
            self.senderLabel.textColor = [TGTheme peerColorForId:m.senderId];
            self.senderLabel.text = m.sender;
        }
    }

    self.photoView.hidden = !m.hasPhoto;
    self.photoView.image = nil;
    if (m.hasPhoto && client) {
        NSString *key = [NSString stringWithFormat:@"photo:%lld:%lld", m.chatId, m.msgId];
        [self.photoView tg_setImageKey:key request:[client fileRequestForChat:m.chatId msg:m.msgId]
                              maxPixel:520 placeholder:nil];
    }

    self.cardView.hidden = (m.file == nil);
    if (m.file) {
        self.cardName.text = [m.file displayName];
        self.cardSize.text = [TGFile humanSize:m.file.size];
        self.thumbView.contentMode = UIViewContentModeCenter;
        self.thumbView.image = [TGIcons icon:TGIconDownload size:24];
        if (m.file.hasThumb && client) {
            NSString *key = [NSString stringWithFormat:@"thumb:%lld:%lld", m.chatId, m.msgId];
            __weak typeof(self) ws = self;
            __weak TGMessage *wm = m;
            [[TGImageCache shared] loadKey:key request:[client thumbRequestForChat:m.chatId msg:m.msgId]
                maxPixel:140 completion:^(UIImage *image) {
                if (image && ws && ws.message == wm) {
                    ws.thumbView.contentMode = UIViewContentModeScaleAspectFill;
                    ws.thumbView.image = image;
                }
            }];
        }
    }

    NSAttributedString *attr = TGBubbleAttr(m);
    self.textView.hidden = (attr == nil);
    self.textView.attributedText = attr ?: [[NSAttributedString alloc] initWithString:@""];

    self.timeLabel.text = [m timeShort];

    for (UIView *v in [self.buttonsBox.subviews copy]) [v removeFromSuperview];
    NSMutableArray *flat = [NSMutableArray array];
    for (NSArray<TGButton *> *row in m.buttons) {
        for (TGButton *b in row) {
            UIButton *bv = [UIButton buttonWithType:UIButtonTypeCustom];
            bv.backgroundColor = [UIColor colorWithWhite:0 alpha:0.20];
            bv.layer.cornerRadius = 8;
            bv.titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
            bv.titleLabel.lineBreakMode = NSLineBreakModeTruncatingTail;
            [bv setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
            [bv setTitle:b.text forState:UIControlStateNormal];
            bv.tag = (NSInteger)flat.count;
            [bv addTarget:self action:@selector(tapButton:) forControlEvents:UIControlEventTouchUpInside];
            [self.buttonsBox addSubview:bv];
            [flat addObject:b];
        }
    }
    self.flatButtons = flat;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (!self.message) return;
    TGGeom g = TGComputeGeom(self.message, self.contentView.bounds.size.width);
    CGPoint o = g.bubble.origin;
    self.bubble.frame = g.bubble;
    self.senderLabel.frame = CGRectOffset(g.sender, -o.x, -o.y);
    self.photoView.frame = CGRectOffset(g.photo, -o.x, -o.y);
    self.cardView.frame = CGRectOffset(g.card, -o.x, -o.y);
    self.textView.frame = CGRectOffset(g.text, -o.x, -o.y);
    self.timeLabel.frame = CGRectOffset(g.time, -o.x, -o.y);

    CGFloat ch = self.cardView.bounds.size.height;
    CGFloat cw = self.cardView.bounds.size.width;
    self.thumbView.frame = CGRectMake(0, (ch - 46) / 2.0, 46, 46);
    self.cardName.frame = CGRectMake(56, ch / 2.0 - 18, MAX(10, cw - 56), 18);
    self.cardSize.frame = CGRectMake(56, ch / 2.0 + 1, MAX(10, cw - 56), 16);

    if (g.rows > 0) {
        self.buttonsBox.hidden = NO;
        self.buttonsBox.frame = CGRectMake(o.x, g.buttonsY, g.bubble.size.width, g.buttonsH);
        NSArray *subs = self.buttonsBox.subviews;
        NSInteger idx = 0, rowIdx = 0;
        for (NSArray<TGButton *> *row in self.message.buttons) {
            CGFloat rowY = rowIdx * (BTN_H + BTN_GAP);
            NSInteger cols = (NSInteger)row.count;
            CGFloat colW = (self.buttonsBox.bounds.size.width - (cols - 1) * BTN_GAP) / MAX(1, cols);
            for (NSInteger c = 0; c < cols; c++) {
                if (idx < (NSInteger)subs.count) {
                    UIButton *bv = subs[idx];
                    bv.frame = CGRectMake(c * (colW + BTN_GAP), rowY, colW, BTN_H);
                    bv.titleEdgeInsets = UIEdgeInsetsMake(0, 6, 0, 6);
                }
                idx++;
            }
            rowIdx++;
        }
    } else {
        self.buttonsBox.hidden = YES;
    }
}

- (void)tapCard { if (self.onFileTap) self.onFileTap(); }

- (void)tapButton:(UIButton *)sender {
    if (sender.tag < (NSInteger)self.flatButtons.count && self.onButtonTap) {
        self.onButtonTap(self.flatButtons[sender.tag]);
    }
}

- (BOOL)textView:(UITextView *)textView shouldInteractWithURL:(NSURL *)URL
         inRange:(NSRange)characterRange {
    if (self.onLinkTap) self.onLinkTap([TGText targetFromLinkURL:URL]);
    return NO;
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.photoView.image = nil;
    self.thumbView.image = nil;
    for (UIView *v in [self.buttonsBox.subviews copy]) [v removeFromSuperview];
    self.flatButtons = nil;
    self.onFileTap = nil;
    self.onButtonTap = nil;
    self.onLinkTap = nil;
}

@end
