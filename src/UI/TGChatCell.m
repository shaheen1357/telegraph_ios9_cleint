#import "TGChatCell.h"
#import "TGChat.h"
#import "TGRelayClient.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGImageCache.h"

@interface TGChatCell ()
@property (nonatomic, strong) UIView *avatarBG;
@property (nonatomic, strong) UILabel *initial;
@property (nonatomic, strong) UIImageView *photo;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UIImageView *verified;
@property (nonatomic, strong) UIImageView *muteIcon;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UILabel *preview;
@property (nonatomic, strong) UILabel *badge;
@end

@implementation TGChatCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid {
    if ((self = [super initWithStyle:style reuseIdentifier:rid])) {
        self.backgroundColor = [TGTheme bg];
        UIView *sel = [[UIView alloc] init];
        sel.backgroundColor = [TGTheme sel];
        self.selectedBackgroundView = sel;

        _avatarBG = [[UIView alloc] init];
        _avatarBG.layer.cornerRadius = 25;
        _avatarBG.layer.masksToBounds = YES;
        [self.contentView addSubview:_avatarBG];

        _initial = [[UILabel alloc] init];
        _initial.textColor = [UIColor whiteColor];
        _initial.font = [UIFont systemFontOfSize:19 weight:UIFontWeightSemibold];
        _initial.textAlignment = NSTextAlignmentCenter;
        [_avatarBG addSubview:_initial];

        _photo = [[UIImageView alloc] init];
        _photo.contentMode = UIViewContentModeScaleAspectFill;
        _photo.clipsToBounds = YES;
        [_avatarBG addSubview:_photo];

        _nameLabel = [[UILabel alloc] init];
        _nameLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
        _nameLabel.textColor = [TGTheme text];
        [self.contentView addSubview:_nameLabel];

        _verified = [[UIImageView alloc] initWithImage:[TGIcons icon:TGIconCheck size:15]];
        _verified.tintColor = [TGTheme accent];
        [self.contentView addSubview:_verified];

        _muteIcon = [[UIImageView alloc] initWithImage:[TGIcons icon:TGIconMute size:15]];
        _muteIcon.tintColor = [TGTheme faint];
        [self.contentView addSubview:_muteIcon];

        _timeLabel = [[UILabel alloc] init];
        _timeLabel.font = [UIFont systemFontOfSize:12];
        _timeLabel.textColor = [TGTheme dim];
        _timeLabel.textAlignment = NSTextAlignmentRight;
        [self.contentView addSubview:_timeLabel];

        _preview = [[UILabel alloc] init];
        _preview.font = [UIFont systemFontOfSize:14];
        _preview.textColor = [TGTheme dim];
        [self.contentView addSubview:_preview];

        _badge = [[UILabel alloc] init];
        _badge.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        _badge.textColor = [UIColor whiteColor];
        _badge.textAlignment = NSTextAlignmentCenter;
        _badge.layer.cornerRadius = 10;
        _badge.layer.masksToBounds = YES;
        [self.contentView addSubview:_badge];
    }
    return self;
}

- (void)configureWithChat:(TGChat *)chat client:(TGRelayClient *)client {
    self.avatarBG.backgroundColor = [TGTheme peerColorForId:chat.chatId];
    NSString *trimmed = [chat.name stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    unichar c0 = trimmed.length ? [trimmed characterAtIndex:0] : '#';
    self.initial.text = [[NSString stringWithCharacters:&c0 length:1] uppercaseString];

    self.photo.image = nil;
    if (chat.hasPhoto && client) {
        NSString *key = [NSString stringWithFormat:@"avatar:%lld", chat.chatId];
        [self.photo tg_setImageKey:key request:[client avatarRequestForChat:chat.chatId]
                          maxPixel:100 placeholder:nil];
    }

    self.nameLabel.text = chat.name;
    self.verified.hidden = !chat.verified;
    self.muteIcon.hidden = !chat.muted;
    self.timeLabel.text = [chat timeShort];

    NSString *last = chat.last.length ? chat.last : @" ";
    self.preview.text = chat.outgoing ? [@"You: " stringByAppendingString:last] : last;

    if (chat.unread > 0) {
        self.badge.hidden = NO;
        self.badge.text = chat.unread > 999 ? @"999+" : [NSString stringWithFormat:@"%ld", (long)chat.unread];
        self.badge.backgroundColor = chat.muted ? [TGTheme faint] : [TGTheme badge];
    } else {
        self.badge.hidden = YES;
    }
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat W = self.contentView.bounds.size.width;
    CGFloat H = self.contentView.bounds.size.height;
    self.avatarBG.frame = CGRectMake(11, (H - 50) / 2.0, 50, 50);
    self.initial.frame = self.avatarBG.bounds;
    self.photo.frame = self.avatarBG.bounds;

    CGFloat left = 72;
    CGFloat right = W - 12;

    // time top-right
    [self.timeLabel sizeToFit];
    CGFloat tw = MIN(self.timeLabel.bounds.size.width, 70);
    self.timeLabel.frame = CGRectMake(right - tw, 12, tw, 16);

    // badge bottom-right
    CGFloat badgeW = 0, badgeH = 20;
    if (!self.badge.hidden) {
        [self.badge sizeToFit];
        badgeW = MAX(20, self.badge.bounds.size.width + 12);
        self.badge.frame = CGRectMake(right - badgeW, H - 12 - badgeH, badgeW, badgeH);
    }

    // mute + verified sit just after the name; compute name width budget
    CGFloat nameTop = 11;
    CGFloat iconsW = 0;
    if (!self.muteIcon.hidden) iconsW += 19;
    if (!self.verified.hidden) iconsW += 19;
    CGFloat nameMax = (right - tw - 8) - left - iconsW;
    [self.nameLabel sizeToFit];
    CGFloat nameW = MIN(self.nameLabel.bounds.size.width, MAX(40, nameMax));
    self.nameLabel.frame = CGRectMake(left, nameTop, nameW, 20);

    CGFloat x = left + nameW + 4;
    if (!self.verified.hidden) { self.verified.frame = CGRectMake(x, nameTop + 3, 15, 15); x += 19; }
    if (!self.muteIcon.hidden) { self.muteIcon.frame = CGRectMake(x, nameTop + 3, 15, 15); x += 19; }

    CGFloat prevRight = self.badge.hidden ? right : (right - badgeW - 8);
    self.preview.frame = CGRectMake(left, H - 12 - 18, prevRight - left, 18);
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.photo.image = nil;
    self.badge.hidden = YES;
    self.muteIcon.hidden = YES;
    self.verified.hidden = YES;
}

@end
