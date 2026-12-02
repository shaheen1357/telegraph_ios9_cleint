#import "TGHandoff.h"

@implementation TGHandoff

+ (NSString *)vlcDocumentsDir {
    NSString *base = @"/var/mobile/Containers/Data/Application";
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray *apps = [fm contentsOfDirectoryAtPath:base error:nil];
    if (!apps.count) return nil;   // sandboxed build can't read this — caller falls back
    for (NSString *app in apps) {
        NSString *meta = [[base stringByAppendingPathComponent:app]
            stringByAppendingPathComponent:@".com.apple.mobile_container_manager.metadata.plist"];
        NSDictionary *d = [NSDictionary dictionaryWithContentsOfFile:meta];
        NSString *bid = d[@"MCMMetadataIdentifier"];
        if ([bid isKindOfClass:[NSString class]] && [bid hasPrefix:@"org.videolan.vlc"]) {
            NSString *docs = [[base stringByAppendingPathComponent:app]
                stringByAppendingPathComponent:@"Documents"];
            BOOL dir = NO;
            if ([fm fileExistsAtPath:docs isDirectory:&dir] && dir) return docs;
        }
    }
    return nil;
}

+ (void)moveToVLC:(NSURL *)fileURL
       documents:(NSString *)vlcDocs
      completion:(void (^)(BOOL, NSError *))completion {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSFileManager *fm = [NSFileManager defaultManager];
        NSString *dest = [vlcDocs stringByAppendingPathComponent:fileURL.lastPathComponent];
        NSError *e = nil;
        [fm removeItemAtPath:dest error:nil];   // overwrite a stale copy of the same name
        BOOL ok = [fm moveItemAtPath:fileURL.path toPath:dest error:&e];
        dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(ok, e); });
    });
}

@end
