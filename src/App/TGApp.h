#import <Foundation/Foundation.h>
@class TGRelayClient;

extern NSString *const TGConfigChanged;
// Posted when a resolved t.me link (or Saved Messages) wants to open a chat in
// the right pane. userInfo: id (NSNumber), name (NSString), photo (NSNumber bool).
extern NSString *const TGOpenChatRequest;

// The one hub: owns the relay client and remembers the connection across launches.
@interface TGApp : NSObject

+ (instancetype)shared;

@property (nonatomic, strong, readonly) TGRelayClient *client;   // nil until configured
@property (nonatomic, readonly) BOOL isConfigured;
@property (nonatomic, copy, readonly) NSString *baseURLString;
@property (nonatomic, copy, readonly) NSString *token;

// Sensible defaults for the connect screen, so there's no typing on a glass keyboard.
@property (nonatomic, readonly) NSString *suggestedBaseURL;

// After a file is handed off to another app (VLC, Books), drop Telegraph's own
// copy so a 16 GB iPad doesn't carry two of everything. Default YES.
@property (nonatomic) BOOL removeAfterHandoff;

- (void)start;
- (void)configureWithBaseURL:(NSString *)urlString token:(NSString *)token;
- (void)signOut;

@end
