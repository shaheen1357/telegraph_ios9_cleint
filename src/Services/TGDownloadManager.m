#import "TGDownloadManager.h"
#import "TGRelayClient.h"

NSString *const TGDownloadProgressNotification = @"TGDownloadProgressNotification";
NSString *const TGDownloadFinishedNotification = @"TGDownloadFinishedNotification";

@interface TGDownloadManager () <NSURLSessionDownloadDelegate>
@property (nonatomic, strong) NSURLSession *session;
// taskIdentifier -> { name, received, total }
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, NSMutableDictionary *> *progress;
@end

@implementation TGDownloadManager

+ (instancetype)shared {
    static TGDownloadManager *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [[TGDownloadManager alloc] init]; });
    return s;
}

- (instancetype)init {
    if ((self = [super init])) {
        _progress = [NSMutableDictionary dictionary];
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration
            backgroundSessionConfigurationWithIdentifier:@"com.shehin.telegraph.dl"];
        cfg.sessionSendsLaunchEvents = YES;
        cfg.discretionary = NO;
        _session = [NSURLSession sessionWithConfiguration:cfg delegate:self delegateQueue:nil];
        [self ensureDownloadsDir];
        // adopt any tasks still running from a previous launch
        [_session getTasksWithCompletionHandler:^(NSArray *data, NSArray *upload, NSArray *download) {
            for (NSURLSessionDownloadTask *t in download) {
                NSDictionary *meta = [self metaFromDescription:t.taskDescription];
                if (!meta[@"name"]) continue;
                self.progress[@(t.taskIdentifier)] = [@{ @"name": meta[@"name"],
                    @"received": @(0), @"total": meta[@"size"] ?: @(0) } mutableCopy];
            }
        }];
    }
    return self;
}

#pragma mark - paths

+ (NSString *)downloadsDirectory {
    NSString *docs = [NSSearchPathForDirectoriesInDomains(
        NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    return [docs stringByAppendingPathComponent:@"Downloads"];
}

- (void)ensureDownloadsDir {
    [[NSFileManager defaultManager] createDirectoryAtPath:[TGDownloadManager downloadsDirectory]
        withIntermediateDirectories:YES attributes:nil error:nil];
}

- (NSString *)sanitize:(NSString *)name {
    if (!name.length) name = @"file";
    NSCharacterSet *bad = [NSCharacterSet characterSetWithCharactersInString:@"/\\:*?\"<>|"];
    NSString *clean = [[name componentsSeparatedByCharactersInSet:bad] componentsJoinedByString:@"_"];
    if (clean.length > 150) clean = [clean substringToIndex:150];
    return clean;
}

- (NSString *)uniqueDestinationFor:(NSString *)name {
    NSString *dir = [TGDownloadManager downloadsDirectory];
    NSString *base = [self sanitize:name];
    NSString *path = [dir stringByAppendingPathComponent:base];
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:path]) return path;
    NSString *stem = [base stringByDeletingPathExtension];
    NSString *ext = [base pathExtension];
    for (int i = 2; i < 1000; i++) {
        NSString *cand = ext.length
            ? [NSString stringWithFormat:@"%@ (%d).%@", stem, i, ext]
            : [NSString stringWithFormat:@"%@ (%d)", stem, i];
        NSString *p = [dir stringByAppendingPathComponent:cand];
        if (![fm fileExistsAtPath:p]) return p;
    }
    return path;
}

#pragma mark - task metadata (survives relaunch via taskDescription)

- (NSString *)descriptionForName:(NSString *)name size:(long long)size {
    NSDictionary *d = @{ @"name": name ?: @"file", @"size": @(size) };
    NSData *j = [NSJSONSerialization dataWithJSONObject:d options:0 error:nil];
    return [[NSString alloc] initWithData:j encoding:NSUTF8StringEncoding];
}

- (NSDictionary *)metaFromDescription:(NSString *)desc {
    if (!desc.length) return @{};
    NSData *d = [desc dataUsingEncoding:NSUTF8StringEncoding];
    id j = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
    return [j isKindOfClass:[NSDictionary class]] ? j : @{};
}

#pragma mark - start

- (void)startChat:(long long)chat msg:(long long)msg
             name:(NSString *)name size:(long long)size
      usingClient:(TGRelayClient *)client {
    NSMutableURLRequest *req = [client downloadRequestForChat:chat msg:msg];
    if (!req) return;
    NSURLSessionDownloadTask *task = [self.session downloadTaskWithRequest:req];
    task.taskDescription = [self descriptionForName:name size:size];
    self.progress[@(task.taskIdentifier)] = [@{ @"name": name ?: @"file",
        @"received": @(0), @"total": @(size) } mutableCopy];
    [task resume];
}

- (BOOL)isDownloadingName:(NSString *)name {
    for (NSDictionary *d in self.progress.allValues) {
        if ([d[@"name"] isEqualToString:name]) return YES;
    }
    return NO;
}

- (NSArray<NSDictionary *> *)activeDownloads {
    NSMutableArray *out = [NSMutableArray array];
    for (NSDictionary *d in self.progress.allValues) [out addObject:[d copy]];
    [out sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"name"] compare:b[@"name"]];
    }];
    return out;
}

#pragma mark - local files

- (NSArray<NSURL *> *)localFiles {
    NSURL *dir = [NSURL fileURLWithPath:[TGDownloadManager downloadsDirectory]];
    NSArray *keys = @[NSURLContentModificationDateKey, NSURLFileSizeKey];
    NSArray *items = [[NSFileManager defaultManager]
        contentsOfDirectoryAtURL:dir includingPropertiesForKeys:keys
        options:NSDirectoryEnumerationSkipsHiddenFiles error:nil];
    return [items sortedArrayUsingComparator:^NSComparisonResult(NSURL *a, NSURL *b) {
        NSDate *da = nil, *db = nil;
        [a getResourceValue:&da forKey:NSURLContentModificationDateKey error:nil];
        [b getResourceValue:&db forKey:NSURLContentModificationDateKey error:nil];
        return [db compare:da ?: [NSDate distantPast]];   // newest first
    }];
}

- (BOOL)removeLocalFile:(NSURL *)url {
    return [[NSFileManager defaultManager] removeItemAtURL:url error:nil];
}

#pragma mark - NSURLSessionDownloadDelegate

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)task
      didWriteData:(int64_t)bytesWritten
 totalBytesWritten:(int64_t)total
totalBytesExpectedToWrite:(int64_t)expected {
    NSMutableDictionary *p = self.progress[@(task.taskIdentifier)];
    if (!p) {
        NSDictionary *meta = [self metaFromDescription:task.taskDescription];
        p = [@{ @"name": meta[@"name"] ?: @"file" } mutableCopy];
        self.progress[@(task.taskIdentifier)] = p;
    }
    p[@"received"] = @(total);
    p[@"total"] = @(expected > 0 ? expected : [p[@"total"] longLongValue]);
    double frac = expected > 0 ? (double)total / (double)expected : 0;
    NSDictionary *info = @{ @"name": p[@"name"] ?: @"file",
        @"received": @(total), @"total": p[@"total"] ?: @(0), @"fraction": @(frac) };
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter]
            postNotificationName:TGDownloadProgressNotification object:nil userInfo:info];
    });
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)task
didFinishDownloadingToURL:(NSURL *)location {
    // Must move the file out synchronously here — the temp URL is gone after this returns.
    NSDictionary *meta = [self metaFromDescription:task.taskDescription];
    NSString *name = meta[@"name"] ?: @"file";
    NSString *dest = [self uniqueDestinationFor:name];
    NSError *moveErr = nil;
    [[NSFileManager defaultManager] moveItemAtURL:location
        toURL:[NSURL fileURLWithPath:dest] error:&moveErr];
    NSNumber *tid = @(task.taskIdentifier);
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.progress removeObjectForKey:tid];
        [[NSNotificationCenter defaultCenter] postNotificationName:TGDownloadFinishedNotification
            object:nil userInfo:@{ @"name": name, @"path": dest ?: @"",
            @"ok": @(moveErr == nil), @"error": moveErr.localizedDescription ?: @"" }];
    });
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
didCompleteWithError:(NSError *)error {
    if (!error) return;  // success path handled in didFinishDownloadingToURL
    NSDictionary *meta = [self metaFromDescription:task.taskDescription];
    NSString *name = meta[@"name"] ?: @"file";
    NSNumber *tid = @(task.taskIdentifier);
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.progress removeObjectForKey:tid];
        [[NSNotificationCenter defaultCenter] postNotificationName:TGDownloadFinishedNotification
            object:nil userInfo:@{ @"name": name, @"ok": @(NO),
            @"error": error.localizedDescription ?: @"Download failed" }];
    });
}

- (void)URLSessionDidFinishEventsForBackgroundURLSession:(NSURLSession *)session {
    dispatch_async(dispatch_get_main_queue(), ^{
        void (^h)(void) = self.backgroundCompletion;
        self.backgroundCompletion = nil;
        if (h) h();
    });
}

@end
