#import "TGFileCell.h"
#import "TGFile.h"
#import "TGTheme.h"

@interface TGFileCell ()
@property (nonatomic, strong) UILabel *name;
@property (nonatomic, strong) UILabel *meta;
@property (nonatomic, strong) UILabel *badge;
@end

@implementation TGFileCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid {
    if ((self = [super initWithStyle:style reuseIdentifier:rid])) {
        self.backgroundColor = [TGTheme card];
        UIView *sel = [[UIView alloc] init];
        sel.backgroundColor = [TGTheme line];
        self.selectedBackgroundView = sel;

        _name = [[UILabel alloc] init];
        _name.numberOfLines = 2;
        _name.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        _name.textColor = [TGTheme text];
        _name.translatesAutoresizingMaskIntoConstraints = NO;

        _meta = [[UILabel alloc] init];
        _meta.font = [UIFont systemFontOfSize:12];
        _meta.textColor = [TGTheme dim];
        _meta.translatesAutoresizingMaskIntoConstraints = NO;

        _badge = [[UILabel alloc] init];
        _badge.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        _badge.textAlignment = NSTextAlignmentCenter;
        _badge.layer.cornerRadius = 4;
        _badge.layer.masksToBounds = YES;
        _badge.translatesAutoresizingMaskIntoConstraints = NO;
        [_badge setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [_badge setContentCompressionResistancePriority:UILayoutPriorityRequired
            forAxis:UILayoutConstraintAxisHorizontal];

        [self.contentView addSubview:_name];
        [self.contentView addSubview:_meta];
        [self.contentView addSubview:_badge];

        UILayoutGuide *m = self.contentView.layoutMarginsGuide;
        [NSLayoutConstraint activateConstraints:@[
            [_name.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:10],
            [_name.leadingAnchor constraintEqualToAnchor:m.leadingAnchor],
            [_badge.leadingAnchor constraintEqualToAnchor:_name.trailingAnchor constant:8],
            [_badge.trailingAnchor constraintEqualToAnchor:m.trailingAnchor],
            [_badge.centerYAnchor constraintEqualToAnchor:_name.centerYAnchor],
            [_badge.heightAnchor constraintEqualToConstant:20],
            [_badge.widthAnchor constraintGreaterThanOrEqualToConstant:46],

            [_meta.topAnchor constraintEqualToAnchor:_name.bottomAnchor constant:4],
            [_meta.leadingAnchor constraintEqualToAnchor:m.leadingAnchor],
            [_meta.trailingAnchor constraintEqualToAnchor:m.trailingAnchor],
            [_meta.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-10],
        ]];
    }
    return self;
}

- (void)configureWithFile:(TGFile *)file downloading:(BOOL)downloading onDevice:(BOOL)onDevice {
    self.name.text = [file displayName];

    NSMutableArray *bits = [NSMutableArray array];
    NSString *sz = [TGFile humanSize:file.size];
    if (sz.length) [bits addObject:sz];
    if (onDevice) [bits addObject:@"on iPad"];
    else if (downloading) [bits addObject:@"downloading…"];
    self.meta.text = [bits componentsJoinedByString:@"   ·   "];
    self.meta.textColor = (onDevice || downloading) ? [TGTheme accent] : [TGTheme dim];

    // badge is a HINT from the filename; the real check happens on tap (probe)
    switch (file.guess) {
        case TGGuessOK:
            self.badge.text = @" x264 ";
            self.badge.textColor = [TGTheme bg];
            self.badge.backgroundColor = [TGTheme accent];
            self.badge.hidden = NO;
            break;
        case TGGuessIncompatible:
            self.badge.text = @" x265 ";
            self.badge.textColor = [TGTheme bg];
            self.badge.backgroundColor = [TGTheme warn];
            self.badge.hidden = NO;
            break;
        default:
            self.badge.text = @"";
            self.badge.hidden = YES;
            break;
    }
}

@end
