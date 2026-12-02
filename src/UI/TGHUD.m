#import "TGHUD.h"
#import "TGTheme.h"

static UIView *gDim;
static UIView *gCard;
static UILabel *gLabel;
static UIActivityIndicatorView *gSpin;
static UIProgressView *gBar;

@implementation TGHUD

+ (void)ensureIn:(UIView *)view {
    if (gDim && gDim.superview == view) return;
    [self hide];
    gDim = [[UIView alloc] initWithFrame:view.bounds];
    gDim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35];
    gDim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

    gCard = [[UIView alloc] init];
    gCard.backgroundColor = [TGTheme bg];
    gCard.layer.cornerRadius = 12;
    [gDim addSubview:gCard];

    gSpin = [[UIActivityIndicatorView alloc]
        initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    [gCard addSubview:gSpin];

    gBar = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    gBar.progressTintColor = [TGTheme accent];
    gBar.trackTintColor = [TGTheme line];
    gBar.hidden = YES;
    [gCard addSubview:gBar];

    gLabel = [[UILabel alloc] init];
    gLabel.font = [UIFont systemFontOfSize:14];
    gLabel.textColor = [TGTheme text];
    gLabel.textAlignment = NSTextAlignmentCenter;
    gLabel.numberOfLines = 2;
    [gCard addSubview:gLabel];

    [view addSubview:gDim];
}

+ (void)layoutDeterminate:(BOOL)determinate {
    CGFloat W = gDim.bounds.size.width, H = gDim.bounds.size.height;
    CGFloat cardW = determinate ? 240 : 200;
    CGFloat cardH = determinate ? 92 : 78;
    gCard.frame = CGRectMake((W - cardW) / 2.0, (H - cardH) / 2.0, cardW, cardH);
    if (determinate) {
        gSpin.hidden = YES; [gSpin stopAnimating];
        gBar.hidden = NO;
        gBar.frame = CGRectMake(20, 24, cardW - 40, 4);
        gLabel.frame = CGRectMake(14, 40, cardW - 28, 40);
    } else {
        gBar.hidden = YES;
        gSpin.hidden = NO; [gSpin startAnimating];
        gSpin.frame = CGRectMake(cardW / 2.0 - 10, 16, 20, 20);
        gLabel.frame = CGRectMake(14, 42, cardW - 28, 24);
    }
}

+ (void)show:(NSString *)text in:(UIView *)view {
    if (!view) return;
    [self ensureIn:view];
    gLabel.text = text;
    [self layoutDeterminate:NO];
}

+ (void)progress:(float)fraction text:(NSString *)text in:(UIView *)view {
    if (!view) return;
    [self ensureIn:view];
    gLabel.text = text;
    [self layoutDeterminate:YES];
    [gBar setProgress:MAX(0, MIN(1, fraction)) animated:YES];
}

+ (void)hide {
    [gDim removeFromSuperview];
    gDim = nil; gCard = nil; gLabel = nil; gSpin = nil; gBar = nil;
}

@end
