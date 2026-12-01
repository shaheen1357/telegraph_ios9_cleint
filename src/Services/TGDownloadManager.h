#import <Foundation/Foundation.h>
@class TGRelayClient;

// Posted as a download moves and finishes. userInfo keys below.
extern NSString *const TGDownloadProgressNotification;  // name, received, total, fraction
extern NSString *const TGDownloadFinishedNotification;  // name, path (on success), ok, error

// Owns a background NSURLSession so a movie keeps downloading while the iPad is
// locked or the app is backgrounded. Files land in Documents/Downloads.
@interface TGDownloadManager : NSObject

+ (instancetype)shared;

// The system hands this back when it wakes the app to finish a background
// transfer; stash it from the app delegate and we fire it when events drain.
@property (nonatomic, copy) void (^backgroundCompletion)(void);

- (void)startChat:(long long)chat msg:(long long)msg
             name:(NSString *)name size:(long long)size
      usingClient:(TGRelayClient *)client;

- (BOOL)isDownloadingName:(NSString *)name;
- (NSArray<NSDictionary *> *)activeDownloads;   // [{name, received, total}]

// Completed files already on the device.
+ (NSString *)downloadsDirectory;
- (NSArray<NSURL *> *)localFiles;               // newest first
- (BOOL)removeLocalFile:(NSURL *)url;

@end
