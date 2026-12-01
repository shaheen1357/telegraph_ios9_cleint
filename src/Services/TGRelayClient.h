#import <Foundation/Foundation.h>

typedef void(^TGArrayBlock)(NSArray *items, NSError *error);
typedef void(^TGDictBlock)(NSDictionary *dict, NSError *error);
typedef void(^TGErrorBlock)(NSError *error);

// Thin client for tg-relay. Every call carries Authorization: Bearer <token>
// and fires its completion block on the main thread. The baseURL already
// includes the /tg path, e.g. https://glassstream.duckdns.org/tg
@interface TGRelayClient : NSObject

- (instancetype)initWithBaseURL:(NSURL *)baseURL token:(NSString *)token;
@property (nonatomic, readonly) NSURL *baseURL;
@property (nonatomic, readonly, copy) NSString *token;

- (void)health:(TGErrorBlock)done;                                   // GET /health
- (void)dialogs:(NSInteger)limit done:(TGArrayBlock)done;            // -> [TGChat]
- (void)filesForChat:(long long)chat limit:(NSInteger)limit done:(TGArrayBlock)done;  // -> [TGFile]
- (void)probeChat:(long long)chat msg:(long long)msg done:(TGDictBlock)done;          // -> {codec,playable,checked,...}
- (void)messagesForChat:(long long)chat limit:(NSInteger)limit done:(TGArrayBlock)done; // -> [NSDictionary]
- (void)sendToChat:(long long)chat text:(NSString *)text done:(TGErrorBlock)done;

// An authenticated GET request for the whole file — handed to the download
// manager, which runs it with a progress delegate.
- (NSMutableURLRequest *)downloadRequestForChat:(long long)chat msg:(long long)msg;

@end
