#import <UIKit/UIKit.h>

// A deliberately small image cache for a 512 MB device.
//
// Avatars and thumbnails are the fastest way to run an iPad 2 out of memory, so
// nothing here ever holds a full-size image: every picture is decoded straight
// to the size of the view it lands in (via ImageIO, which never inflates the
// whole bitmap), the in-memory cache is capped by BOTH count and byte-cost and
// is dumped whole on a memory warning, and a disk copy under Caches/ means a
// relaunch doesn't refetch. Requests for the same key are coalesced so a fast
// scroll doesn't fire the same download ten times.
@interface TGImageCache : NSObject

+ (instancetype)shared;

// key is a stable string the caller owns ("avatar:<id>", "thumb:<chat>:<msg>").
// request carries the relay's Bearer auth. maxPixel is the longest edge to
// decode to, in pixels. completion fires on the main thread; image is nil on
// any failure (no photo, network, decode) — the caller shows its fallback.
- (void)loadKey:(NSString *)key
        request:(NSURLRequest *)request
       maxPixel:(CGFloat)maxPixel
     completion:(void (^)(UIImage *image))completion;

- (UIImage *)memoryImageForKey:(NSString *)key;   // synchronous peek, or nil
- (void)flushMemory;

@end

// Cell-reuse-safe loading: tags the image view with the key so a row that gets
// recycled mid-flight doesn't end up showing the previous cell's picture.
@interface UIImageView (TGImageCache)
- (void)tg_setImageKey:(NSString *)key
               request:(NSURLRequest *)request
              maxPixel:(CGFloat)maxPixel
           placeholder:(UIImage *)placeholder;
@end
