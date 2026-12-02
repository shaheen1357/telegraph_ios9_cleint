#import "TGImageCache.h"
#import <ImageIO/ImageIO.h>
#import <objc/runtime.h>

@interface TGImageCache ()
@property (nonatomic, strong) NSCache *mem;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSMutableArray *> *inflight;
@property (nonatomic, strong) dispatch_queue_t guard;   // serialises inflight bookkeeping
@property (nonatomic, strong) dispatch_queue_t io;      // decode + disk, off the main thread
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, copy)   NSString *dir;
@end

@implementation TGImageCache

+ (instancetype)shared {
    static TGImageCache *s; static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [[TGImageCache alloc] init]; });
    return s;
}

- (instancetype)init {
    if ((self = [super init])) {
        _mem = [[NSCache alloc] init];
        _mem.countLimit = 150;                 // plenty of small avatars/thumbs
        _mem.totalCostLimit = 12 * 1024 * 1024; // ~12 MB of decoded pixels, hard ceiling
        _inflight = [NSMutableDictionary dictionary];
        _guard = dispatch_queue_create("tg.imagecache.guard", DISPATCH_QUEUE_SERIAL);
        _io = dispatch_queue_create("tg.imagecache.io", DISPATCH_QUEUE_CONCURRENT);

        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        cfg.timeoutIntervalForRequest = 25;
        cfg.HTTPMaximumConnectionsPerHost = 4;
        _session = [NSURLSession sessionWithConfiguration:cfg];

        NSString *caches = [NSSearchPathForDirectoriesInDomains(
            NSCachesDirectory, NSUserDomainMask, YES) firstObject];
        _dir = [caches stringByAppendingPathComponent:@"images"];
        [[NSFileManager defaultManager] createDirectoryAtPath:_dir
            withIntermediateDirectories:YES attributes:nil error:nil];

        [[NSNotificationCenter defaultCenter] addObserver:self
            selector:@selector(flushMemory)
            name:UIApplicationDidReceiveMemoryWarningNotification object:nil];
    }
    return self;
}

- (void)flushMemory { [self.mem removeAllObjects]; }

- (UIImage *)memoryImageForKey:(NSString *)key {
    return key ? [self.mem objectForKey:key] : nil;
}

- (NSString *)diskPathForKey:(NSString *)key {
    NSMutableString *safe = [NSMutableString stringWithCapacity:key.length];
    for (NSUInteger i = 0; i < key.length; i++) {
        unichar c = [key characterAtIndex:i];
        [safe appendFormat:@"%@",
            ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9'))
            ? [NSString stringWithCharacters:&c length:1] : @"_"];
    }
    return [self.dir stringByAppendingPathComponent:safe];
}

// Decode straight to the target size with ImageIO — the whole point: the full
// bitmap is never materialised, so a 1280-wide thumbnail costs ~a 160px image.
static UIImage *TGDownsample(NSData *data, CGFloat maxPixel) {
    if (!data.length) return nil;
    CGImageSourceRef src = CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
    if (!src) return nil;
    NSDictionary *opts = @{
        (id)kCGImageSourceCreateThumbnailFromImageAlways: @YES,
        (id)kCGImageSourceCreateThumbnailWithTransform: @YES,
        (id)kCGImageSourceShouldCacheImmediately: @YES,
        (id)kCGImageSourceThumbnailMaxPixelSize: @(MAX(16.0, maxPixel)),
    };
    CGImageRef cg = CGImageSourceCreateThumbnailAtIndex(src, 0, (__bridge CFDictionaryRef)opts);
    CFRelease(src);
    if (!cg) return nil;
    UIImage *img = [UIImage imageWithCGImage:cg scale:1.0 orientation:UIImageOrientationUp];
    CGImageRelease(cg);
    return img;
}

static NSUInteger TGCost(UIImage *img) {
    if (!img) return 0;
    return (NSUInteger)(img.size.width * img.size.height * 4.0); // rough decoded bytes
}

- (void)loadKey:(NSString *)key
        request:(NSURLRequest *)request
       maxPixel:(CGFloat)maxPixel
     completion:(void (^)(UIImage *))completion {
    if (!key.length || !request) { if (completion) completion(nil); return; }

    UIImage *hit = [self.mem objectForKey:key];
    if (hit) { if (completion) completion(hit); return; }

    dispatch_async(self.guard, ^{
        NSMutableArray *waiters = self.inflight[key];
        if (waiters) {                      // someone's already fetching this key
            if (completion) [waiters addObject:[completion copy]];
            return;
        }
        waiters = [NSMutableArray array];
        if (completion) [waiters addObject:[completion copy]];
        self.inflight[key] = waiters;

        // try disk first, then the network — both off the main thread
        dispatch_async(self.io, ^{
            NSString *path = [self diskPathForKey:key];
            NSData *disk = [NSData dataWithContentsOfFile:path];
            if (disk.length) {
                UIImage *img = TGDownsample(disk, maxPixel);
                [self finishKey:key image:img];
                return;
            }
            NSURLSessionDataTask *t = [self.session dataTaskWithRequest:request
                completionHandler:^(NSData *data, NSURLResponse *resp, NSError *error) {
                NSInteger code = [resp isKindOfClass:[NSHTTPURLResponse class]]
                    ? [(NSHTTPURLResponse *)resp statusCode] : 0;
                dispatch_async(self.io, ^{
                    UIImage *img = nil;
                    if (!error && code >= 200 && code < 300 && data.length) {
                        img = TGDownsample(data, maxPixel);
                        if (img) [data writeToFile:path atomically:YES];
                    }
                    [self finishKey:key image:img];
                });
            }];
            [t resume];
        });
    });
}

- (void)finishKey:(NSString *)key image:(UIImage *)img {
    if (img) [self.mem setObject:img forKey:key cost:TGCost(img)];
    dispatch_async(self.guard, ^{
        NSArray *waiters = self.inflight[key];
        [self.inflight removeObjectForKey:key];
        dispatch_async(dispatch_get_main_queue(), ^{
            for (void (^cb)(UIImage *) in waiters) cb(img);
        });
    });
}

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

@end

#pragma mark - cell-reuse-safe image view

static const void *kTGImageKey = &kTGImageKey;

@implementation UIImageView (TGImageCache)

- (void)tg_setImageKey:(NSString *)key
               request:(NSURLRequest *)request
              maxPixel:(CGFloat)maxPixel
           placeholder:(UIImage *)placeholder {
    objc_setAssociatedObject(self, kTGImageKey, key, OBJC_ASSOCIATION_COPY_NONATOMIC);

    UIImage *cached = [[TGImageCache shared] memoryImageForKey:key];
    if (cached) { self.image = cached; return; }

    self.image = placeholder;
    if (!key.length || !request) return;

    __weak typeof(self) ws = self;
    [[TGImageCache shared] loadKey:key request:request maxPixel:maxPixel
        completion:^(UIImage *image) {
        __strong typeof(ws) ss = ws;
        if (!ss || !image) return;
        // the cell may have been recycled to another chat mid-flight
        NSString *current = objc_getAssociatedObject(ss, kTGImageKey);
        if ([current isEqualToString:key]) ss.image = image;
    }];
}

@end
