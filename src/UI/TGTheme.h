#import <UIKit/UIKit.h>

// The quiet palette — same family as glass-music's locked design: a deep
// desaturated navy, near-monochrome text, one muted sage-teal accent, and a
// soft amber for "careful" rather than an alarming red.
@interface TGTheme : NSObject

+ (UIColor *)bg;        // window / table background
+ (UIColor *)card;      // cell / raised surface
+ (UIColor *)text;      // primary text
+ (UIColor *)dim;       // secondary text
+ (UIColor *)faint;     // tertiary / separators-as-text
+ (UIColor *)line;      // hairline separators
+ (UIColor *)accent;    // sage-teal — the one accent
+ (UIColor *)warn;      // muted amber — "the iPad may not play this"

// Style a navigation bar / tab bar into the quiet palette.
+ (void)styleNavBar:(UINavigationBar *)bar;
+ (void)styleTabBar:(UITabBar *)bar;

@end
