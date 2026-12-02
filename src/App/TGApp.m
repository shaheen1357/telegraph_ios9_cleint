#import "TGApp.h"
#import "TGRelayClient.h"

NSString *const TGConfigChanged = @"TGConfigChanged";
NSString *const TGOpenChatRequest = @"TGOpenChatRequest";

static NSString *const kBaseURL = @"tg.baseURL";
static NSString *const kToken   = @"tg.token";
static NSString *const kRmHandoff = @"tg.removeAfterHandoff";

@interface TGApp ()
@property (nonatomic, strong) TGRelayClient *client;
@property (nonatomic, copy) NSString *baseURLString;
@property (nonatomic, copy) NSString *token;
@end

@implementation TGApp

+ (instancetype)shared {
    static TGApp *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [[TGApp alloc] init]; });
    return s;
}

- (NSString *)suggestedBaseURL { return @"https://glassstream.duckdns.org/tg"; }

- (BOOL)removeAfterHandoff {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if ([d objectForKey:kRmHandoff] == nil) return YES;   // default: lean, one copy
    return [d boolForKey:kRmHandoff];
}
- (void)setRemoveAfterHandoff:(BOOL)v {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setBool:v forKey:kRmHandoff];
    [d synchronize];
}

- (BOOL)isConfigured { return self.client != nil; }

- (void)start {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    NSString *url = [d stringForKey:kBaseURL];
    NSString *tok = [d stringForKey:kToken];
    if (url.length && tok.length) {
        [self buildClientWithURL:url token:tok];
    }
}

- (void)buildClientWithURL:(NSString *)urlString token:(NSString *)token {
    NSString *trimmed = [urlString stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    // tolerate a trailing slash
    while ([trimmed hasSuffix:@"/"]) trimmed = [trimmed substringToIndex:trimmed.length - 1];
    NSURL *u = [NSURL URLWithString:trimmed];
    if (!u) { self.client = nil; return; }
    self.baseURLString = trimmed;
    self.token = token;
    self.client = [[TGRelayClient alloc] initWithBaseURL:u token:token];
}

- (void)configureWithBaseURL:(NSString *)urlString token:(NSString *)token {
    NSString *tok = [token stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [self buildClientWithURL:urlString token:tok];
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setObject:self.baseURLString ?: @"" forKey:kBaseURL];
    [d setObject:tok ?: @"" forKey:kToken];
    [d synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:TGConfigChanged object:nil];
}

- (void)signOut {
    self.client = nil;
    self.baseURLString = nil;
    self.token = nil;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d removeObjectForKey:kBaseURL];
    [d removeObjectForKey:kToken];
    [d synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:TGConfigChanged object:nil];
}

@end
