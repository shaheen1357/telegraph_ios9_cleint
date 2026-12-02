#import <Foundation/Foundation.h>

typedef void(^TGArrayBlock)(NSArray *items, NSError *error);
typedef void(^TGDictBlock)(NSDictionary *dict, NSError *error);
typedef void(^TGErrorBlock)(NSError *error);
typedef void(^TGDataBlock)(NSData *data, NSError *error);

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
- (void)messagesForChat:(long long)chat limit:(NSInteger)limit done:(TGArrayBlock)done; // -> [TGMessage]
- (void)sendToChat:(long long)chat text:(NSString *)text done:(TGErrorBlock)done;

// search; chat==0 searches across all chats. filesOnly keeps only file-bearing hits.
- (void)search:(NSString *)q chat:(long long)chat filesOnly:(BOOL)filesOnly
         limit:(NSInteger)limit done:(TGArrayBlock)done;   // -> [TGMessage]

// an inline photo for a message, as JPEG bytes (via /file)
- (void)photoForChat:(long long)chat msg:(long long)msg done:(TGDataBlock)done;

// Press an inline keyboard button. A callback button fires the bot (which
// usually replies with the file moments later); the dict may carry {url} for a
// url button or {answer} for a toast. -> {ok, answer, url}
- (void)pressChat:(long long)chat msg:(long long)msg
              row:(NSInteger)row col:(NSInteger)col done:(TGDictBlock)done;

// Resolve a t.me link to a chat (read-only, no joining) so a url button can open
// it in-app. -> {joined, id, name, kind, joinable, invite, msg}
- (void)resolveLink:(NSString *)url done:(TGDictBlock)done;
// Actually join a channel/group from a t.me link. -> {id, name}
- (void)joinLink:(NSString *)url done:(TGDictBlock)done;
// The signed-in account's own id — Saved Messages. -> {id, name}
- (void)meInfo:(TGDictBlock)done;

// Authenticated image requests, handed to TGImageCache (which fetches + decodes
// off the main thread). avatar = a peer's profile photo (chat OR sender id);
// thumb = a document's baked-in preview.
- (NSURLRequest *)avatarRequestForChat:(long long)chat;
- (NSURLRequest *)thumbRequestForChat:(long long)chat msg:(long long)msg;
- (NSURLRequest *)fileRequestForChat:(long long)chat msg:(long long)msg;  // inline photo via /file

// An authenticated GET request for the whole file — handed to the download
// manager, which runs it with a progress delegate.
- (NSMutableURLRequest *)downloadRequestForChat:(long long)chat msg:(long long)msg;

@end
