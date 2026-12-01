#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, TGIcon) {
    TGIconChats,       // speech bubble
    TGIconDownloads,   // down-arrow into a tray
    TGIconSettings,    // three sliders
    TGIconPlay,        // filled triangle
    TGIconDownload,    // down arrow
    TGIconWarning,     // triangle + exclamation
};

// Vector glyphs drawn with UIBezierPath (iOS 9 shows unicode symbols as tofu).
// Returned as template images so a tab bar / button tint colours them.
@interface TGIcons : NSObject
+ (UIImage *)icon:(TGIcon)type size:(CGFloat)size;
@end
