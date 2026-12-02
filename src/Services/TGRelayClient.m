#import "TGRelayClient.h"
#import "TGChat.h"
#import "TGFile.h"
#import "TGMessage.h"

@interface TGRelayClient ()
@property (nonatomic, strong) NSURL *baseURL;
@property (nonatomic, copy) NSString *token;
@end

@implementation TGRelayClient

- (instancetype)initWithBaseURL:(NSURL *)baseURL token:(NSString *)token {
    if ((self = [super init])) {
        _baseURL = baseURL;
        _token = [token copy];
    }
    return self;
}

- (NSError *)err:(NSString *)m {
    return [NSError errorWithDomain:@"TGRelay" code:1
                           userInfo:@{NSLocalizedDescriptionKey: m ?: @"Relay error"}];
}

// Build an authenticated request for <base>/<path>?<query>.
- (NSMutableURLRequest *)requestForPath:(NSString *)path
                                  query:(NSArray<NSURLQueryItem *> *)items {
    NSURL *u = [self.baseURL URLByAppendingPathComponent:path];
    if (items.count) {
        NSURLComponents *c = [NSURLComponents componentsWithURL:u resolvingAgainstBaseURL:NO];
        if (!c) return nil;
        c.queryItems = items;
        u = c.URL;
    }
    if (!u) return nil;
    NSMutableURLRequest *r = [NSMutableURLRequest requestWithURL:u];
    r.timeoutInterval = 60;
    [r setValue:[@"Bearer " stringByAppendingString:self.token ?: @""]
       forHTTPHeaderField:@"Authorization"];
    return r;
}

// Core GET → parsed JSON (array or dict), on the main thread.
- (void)getPath:(NSString *)path
          query:(NSArray *)items
           done:(void (^)(id json, NSError *error))done {
    NSMutableURLRequest *r = [self requestForPath:path query:items];
    if (!r) { if (done) done(nil, [self err:@"The relay address isn't valid."]); return; }
    __weak typeof(self) ws = self;
    NSURLSessionDataTask *t = [[NSURLSession sharedSession] dataTaskWithRequest:r
        completionHandler:^(NSData *data, NSURLResponse *resp, NSError *error) {
        id json = nil; NSError *outErr = error;
        NSInteger code = [resp isKindOfClass:[NSHTTPURLResponse class]]
            ? [(NSHTTPURLResponse *)resp statusCode] : 0;
        if (!error) {
            if (code == 401) {
                outErr = [ws err:@"The relay rejected the token (401)."];
            } else if (code < 200 || code >= 300) {
                outErr = [ws err:[NSString stringWithFormat:@"The relay returned %ld.", (long)code]];
            } else if (data) {
                NSError *je = nil;
                json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&je];
                if (!json) outErr = [ws err:@"The relay sent something unreadable."];
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{ if (done) done(json, outErr); });
    }];
    [t resume];
}

- (void)health:(TGErrorBlock)done {
    [self getPath:@"health" query:nil done:^(id json, NSError *e) {
        if (done) done(e);
    }];
}

- (void)dialogs:(NSInteger)limit done:(TGArrayBlock)done {
    NSArray *q = @[[NSURLQueryItem queryItemWithName:@"limit" value:@(limit).stringValue]];
    [self getPath:@"dialogs" query:q done:^(id json, NSError *e) {
        if (e) { if (done) done(nil, e); return; }
        if (done) done([TGChat fromArray:json], nil);
    }];
}

- (void)filesForChat:(long long)chat limit:(NSInteger)limit done:(TGArrayBlock)done {
    NSArray *q = @[[NSURLQueryItem queryItemWithName:@"chat" value:@(chat).stringValue],
                   [NSURLQueryItem queryItemWithName:@"limit" value:@(limit).stringValue]];
    [self getPath:@"files" query:q done:^(id json, NSError *e) {
        if (e) { if (done) done(nil, e); return; }
        if (done) done([TGFile fromArray:json], nil);
    }];
}

- (void)probeChat:(long long)chat msg:(long long)msg done:(TGDictBlock)done {
    NSArray *q = @[[NSURLQueryItem queryItemWithName:@"chat" value:@(chat).stringValue],
                   [NSURLQueryItem queryItemWithName:@"msg" value:@(msg).stringValue]];
    [self getPath:@"probe" query:q done:^(id json, NSError *e) {
        if (e) { if (done) done(nil, e); return; }
        if (done) done([json isKindOfClass:[NSDictionary class]] ? json : nil, nil);
    }];
}

- (void)messagesForChat:(long long)chat limit:(NSInteger)limit done:(TGArrayBlock)done {
    NSArray *q = @[[NSURLQueryItem queryItemWithName:@"chat" value:@(chat).stringValue],
                   [NSURLQueryItem queryItemWithName:@"limit" value:@(limit).stringValue]];
    [self getPath:@"messages" query:q done:^(id json, NSError *e) {
        if (e) { if (done) done(nil, e); return; }
        if (done) done([TGMessage fromArray:json], nil);
    }];
}

- (void)search:(NSString *)q chat:(long long)chat filesOnly:(BOOL)filesOnly
         limit:(NSInteger)limit done:(TGArrayBlock)done {
    NSMutableArray *items = [@[[NSURLQueryItem queryItemWithName:@"q" value:q ?: @""],
                              [NSURLQueryItem queryItemWithName:@"limit" value:@(limit).stringValue]] mutableCopy];
    if (chat) [items addObject:[NSURLQueryItem queryItemWithName:@"chat" value:@(chat).stringValue]];
    if (filesOnly) [items addObject:[NSURLQueryItem queryItemWithName:@"files_only" value:@"1"]];
    [self getPath:@"search" query:items done:^(id json, NSError *e) {
        if (e) { if (done) done(nil, e); return; }
        if (done) done([TGMessage fromArray:json], nil);
    }];
}

- (void)photoForChat:(long long)chat msg:(long long)msg done:(TGDataBlock)done {
    NSArray *q = @[[NSURLQueryItem queryItemWithName:@"chat" value:@(chat).stringValue],
                   [NSURLQueryItem queryItemWithName:@"msg" value:@(msg).stringValue]];
    NSMutableURLRequest *r = [self requestForPath:@"file" query:q];
    if (!r) { if (done) done(nil, [self err:@"bad url"]); return; }
    NSURLSessionDataTask *t = [[NSURLSession sharedSession] dataTaskWithRequest:r
        completionHandler:^(NSData *data, NSURLResponse *resp, NSError *error) {
        NSInteger code = [resp isKindOfClass:[NSHTTPURLResponse class]]
            ? [(NSHTTPURLResponse *)resp statusCode] : 0;
        NSData *out = (!error && code >= 200 && code < 300) ? data : nil;
        dispatch_async(dispatch_get_main_queue(), ^{ if (done) done(out, error); });
    }];
    [t resume];
}

- (void)sendToChat:(long long)chat text:(NSString *)text done:(TGErrorBlock)done {
    NSURL *u = [self.baseURL URLByAppendingPathComponent:@"send"];
    NSMutableURLRequest *r = [NSMutableURLRequest requestWithURL:u];
    r.HTTPMethod = @"POST";
    r.timeoutInterval = 60;
    [r setValue:[@"Bearer " stringByAppendingString:self.token ?: @""]
       forHTTPHeaderField:@"Authorization"];
    [r setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    NSDictionary *body = @{ @"chat": @(chat), @"text": text ?: @"" };
    r.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
    __weak typeof(self) ws = self;
    NSURLSessionDataTask *t = [[NSURLSession sharedSession] dataTaskWithRequest:r
        completionHandler:^(NSData *data, NSURLResponse *resp, NSError *error) {
        NSError *outErr = error;
        NSInteger code = [resp isKindOfClass:[NSHTTPURLResponse class]]
            ? [(NSHTTPURLResponse *)resp statusCode] : 0;
        if (!error && (code < 200 || code >= 300)) {
            outErr = [ws err:[NSString stringWithFormat:@"Send failed (%ld).", (long)code]];
        }
        dispatch_async(dispatch_get_main_queue(), ^{ if (done) done(outErr); });
    }];
    [t resume];
}

- (void)pressChat:(long long)chat msg:(long long)msg
              row:(NSInteger)row col:(NSInteger)col done:(TGDictBlock)done {
    NSURL *u = [self.baseURL URLByAppendingPathComponent:@"press"];
    NSMutableURLRequest *r = [NSMutableURLRequest requestWithURL:u];
    r.HTTPMethod = @"POST";
    r.timeoutInterval = 60;
    [r setValue:[@"Bearer " stringByAppendingString:self.token ?: @""]
       forHTTPHeaderField:@"Authorization"];
    [r setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    NSDictionary *body = @{ @"chat": @(chat), @"msg": @(msg), @"row": @(row), @"col": @(col) };
    r.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
    __weak typeof(self) ws = self;
    NSURLSessionDataTask *t = [[NSURLSession sharedSession] dataTaskWithRequest:r
        completionHandler:^(NSData *data, NSURLResponse *resp, NSError *error) {
        id json = nil; NSError *outErr = error;
        NSInteger code = [resp isKindOfClass:[NSHTTPURLResponse class]]
            ? [(NSHTTPURLResponse *)resp statusCode] : 0;
        if (!error && code >= 200 && code < 300 && data) {
            json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        } else if (!error) {
            outErr = [ws err:[NSString stringWithFormat:@"Button press failed (%ld).", (long)code]];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (done) done([json isKindOfClass:[NSDictionary class]] ? json : nil, outErr);
        });
    }];
    [t resume];
}

- (void)resolveLink:(NSString *)url done:(TGDictBlock)done {
    NSArray *q = @[[NSURLQueryItem queryItemWithName:@"url" value:url ?: @""]];
    [self getPath:@"resolve" query:q done:^(id json, NSError *e) {
        if (e) { if (done) done(nil, e); return; }
        if (done) done([json isKindOfClass:[NSDictionary class]] ? json : nil, nil);
    }];
}

- (void)meInfo:(TGDictBlock)done {
    [self getPath:@"me" query:nil done:^(id json, NSError *e) {
        if (e) { if (done) done(nil, e); return; }
        if (done) done([json isKindOfClass:[NSDictionary class]] ? json : nil, nil);
    }];
}

- (void)joinLink:(NSString *)url done:(TGDictBlock)done {
    NSURL *u = [self.baseURL URLByAppendingPathComponent:@"join"];
    NSMutableURLRequest *r = [NSMutableURLRequest requestWithURL:u];
    r.HTTPMethod = @"POST";
    r.timeoutInterval = 60;
    [r setValue:[@"Bearer " stringByAppendingString:self.token ?: @""]
       forHTTPHeaderField:@"Authorization"];
    [r setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    r.HTTPBody = [NSJSONSerialization dataWithJSONObject:@{ @"url": url ?: @"" } options:0 error:nil];
    __weak typeof(self) ws = self;
    NSURLSessionDataTask *t = [[NSURLSession sharedSession] dataTaskWithRequest:r
        completionHandler:^(NSData *data, NSURLResponse *resp, NSError *error) {
        id json = nil; NSError *outErr = error;
        NSInteger code = [resp isKindOfClass:[NSHTTPURLResponse class]]
            ? [(NSHTTPURLResponse *)resp statusCode] : 0;
        if (!error && code >= 200 && code < 300 && data) {
            json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        } else if (!error) {
            outErr = [ws err:[NSString stringWithFormat:@"Join failed (%ld).", (long)code]];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (done) done([json isKindOfClass:[NSDictionary class]] ? json : nil, outErr);
        });
    }];
    [t resume];
}

- (NSURLRequest *)avatarRequestForChat:(long long)chat {
    NSArray *q = @[[NSURLQueryItem queryItemWithName:@"chat" value:@(chat).stringValue]];
    return [self requestForPath:@"avatar" query:q];
}

- (NSURLRequest *)thumbRequestForChat:(long long)chat msg:(long long)msg {
    NSArray *q = @[[NSURLQueryItem queryItemWithName:@"chat" value:@(chat).stringValue],
                   [NSURLQueryItem queryItemWithName:@"msg" value:@(msg).stringValue]];
    return [self requestForPath:@"thumb" query:q];
}

- (NSURLRequest *)fileRequestForChat:(long long)chat msg:(long long)msg {
    NSArray *q = @[[NSURLQueryItem queryItemWithName:@"chat" value:@(chat).stringValue],
                   [NSURLQueryItem queryItemWithName:@"msg" value:@(msg).stringValue]];
    return [self requestForPath:@"file" query:q];
}

- (NSMutableURLRequest *)downloadRequestForChat:(long long)chat msg:(long long)msg {
    NSArray *q = @[[NSURLQueryItem queryItemWithName:@"chat" value:@(chat).stringValue],
                   [NSURLQueryItem queryItemWithName:@"msg" value:@(msg).stringValue]];
    NSMutableURLRequest *r = [self requestForPath:@"download" query:q];
    // This is an IDLE timeout — it resets whenever bytes arrive, and the relay
    // streams continuously — so a generous value just covers a slow start on
    // the little box, not the whole (possibly multi-minute) transfer.
    r.timeoutInterval = 300;
    return r;
}

@end
