#import "TGConnectViewController.h"
#import "TGApp.h"
#import "TGRelayClient.h"
#import "TGTheme.h"

@interface TGConnectViewController ()
@property (nonatomic, strong) UITextField *urlField;
@property (nonatomic, strong) UITextField *tokenField;
@property (nonatomic, strong) UIButton *connectButton;
@property (nonatomic, strong) UILabel *status;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@end

@implementation TGConnectViewController

- (UITextField *)fieldWithPlaceholder:(NSString *)ph {
    UITextField *f = [[UITextField alloc] init];
    f.textColor = [TGTheme text];
    f.backgroundColor = [TGTheme card];
    f.attributedPlaceholder = [[NSAttributedString alloc] initWithString:ph
        attributes:@{ NSForegroundColorAttributeName: [TGTheme faint] }];
    f.autocapitalizationType = UITextAutocapitalizationTypeNone;
    f.autocorrectionType = UITextAutocorrectionTypeNo;
    f.font = [UIFont systemFontOfSize:16];
    f.layer.cornerRadius = 8;
    f.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *pad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 1)];
    f.leftView = pad; f.leftViewMode = UITextFieldViewModeAlways;
    [f.heightAnchor constraintEqualToConstant:46].active = YES;
    return f;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [TGTheme bg];
    self.title = @"Connect";

    UILabel *header = [[UILabel alloc] init];
    header.text = @"Telegraph";
    header.font = [UIFont systemFontOfSize:30 weight:UIFontWeightSemibold];
    header.textColor = [TGTheme text];
    header.textAlignment = NSTextAlignmentCenter;

    UILabel *sub = [[UILabel alloc] init];
    sub.text = @"Point this at your relay and paste the token once.";
    sub.font = [UIFont systemFontOfSize:14];
    sub.textColor = [TGTheme dim];
    sub.numberOfLines = 0;
    sub.textAlignment = NSTextAlignmentCenter;

    self.urlField = [self fieldWithPlaceholder:@"https://host/tg"];
    self.urlField.text = [TGApp shared].baseURLString.length
        ? [TGApp shared].baseURLString : [TGApp shared].suggestedBaseURL;
    self.urlField.keyboardType = UIKeyboardTypeURL;

    self.tokenField = [self fieldWithPlaceholder:@"relay token"];
    self.tokenField.text = [TGApp shared].token ?: @"";
    self.tokenField.secureTextEntry = NO;

    self.connectButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.connectButton setTitle:@"Connect" forState:UIControlStateNormal];
    [self.connectButton setTitleColor:[TGTheme bg] forState:UIControlStateNormal];
    self.connectButton.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    self.connectButton.backgroundColor = [TGTheme accent];
    self.connectButton.layer.cornerRadius = 8;
    [self.connectButton addTarget:self action:@selector(connect)
        forControlEvents:UIControlEventTouchUpInside];
    self.connectButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.connectButton.heightAnchor constraintEqualToConstant:48].active = YES;

    self.status = [[UILabel alloc] init];
    self.status.font = [UIFont systemFontOfSize:14];
    self.status.textColor = [TGTheme warn];
    self.status.numberOfLines = 0;
    self.status.textAlignment = NSTextAlignmentCenter;

    self.spinner = [[UIActivityIndicatorView alloc]
        initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite];
    self.spinner.hidesWhenStopped = YES;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[
        header, sub, self.urlField, self.tokenField, self.connectButton, self.spinner, self.status]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 16;   // uniform — setCustomSpacing:afterView: is iOS 11, too new for the iPad 2
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor constant:-40],
        [stack.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [stack.widthAnchor constraintEqualToConstant:420],
        [stack.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.view.leadingAnchor constant:24],
    ]];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(dismissKeyboard)];
    tap.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:tap];
}

- (void)dismissKeyboard { [self.view endEditing:YES]; }

- (void)setBusy:(BOOL)busy {
    self.connectButton.enabled = !busy;
    self.connectButton.alpha = busy ? 0.5 : 1.0;
    if (busy) [self.spinner startAnimating]; else [self.spinner stopAnimating];
}

- (void)connect {
    [self dismissKeyboard];
    NSString *url = [self.urlField.text stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *tok = [self.tokenField.text stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!url.length || !tok.length) {
        self.status.text = @"Both the relay address and the token are needed.";
        return;
    }
    while ([url hasSuffix:@"/"]) url = [url substringToIndex:url.length - 1];
    NSURL *u = [NSURL URLWithString:url];
    if (!u) { self.status.text = @"That relay address doesn't parse."; return; }

    self.status.text = @"";
    [self setBusy:YES];
    TGRelayClient *probe = [[TGRelayClient alloc] initWithBaseURL:u token:tok];
    [probe health:^(NSError *e) {
        [self setBusy:NO];
        if (e) {
            self.status.text = e.localizedDescription;
            return;
        }
        [[TGApp shared] configureWithBaseURL:url token:tok];  // persists + dismisses via notification
    }];
}

@end
