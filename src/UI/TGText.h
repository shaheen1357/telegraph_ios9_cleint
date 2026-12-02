#import <UIKit/UIKit.h>

// Builds an attributed string from message text + Telegram's entity ranges
// (bold, italic, mono, the blue links). Entity offsets are UTF-16 units, which
// is exactly how NSString measures, so they map straight to NSRange — but every
// range is still bounds-checked, because one bad offset should never crash a cell.
//
// Link entities (url / text_url / mention) are tagged with NSLinkAttributeName
// as "tglink://<percent-encoded target>", so a UITextView delegate can recover
// the real target and resolve it in-app rather than bouncing to Safari.
@interface TGText : NSObject

+ (NSAttributedString *)attributedFrom:(NSString *)text
                              entities:(NSArray *)entities
                                  font:(UIFont *)font
                                 color:(UIColor *)color
                             linkColor:(UIColor *)linkColor;

// Pull the real target back out of a tglink:// URL handed to the delegate.
+ (NSString *)targetFromLinkURL:(NSURL *)url;

@end
