#import <UIKit/UIKit.h>

// The Telegram Web (K) LIGHT face — white panels, a single blue accent, the pale
// green outgoing bubble, the doodle wallpaper behind a conversation. This is the
// "ditto" palette; it replaced the earlier navy one when the bar was raised to a
// faithful copy of the real client.
@interface TGTheme : NSObject

+ (UIColor *)bg;         // window / panel background (white)
+ (UIColor *)card;       // a raised surface / cell (white)
+ (UIColor *)hover;      // pressed / highlighted row
+ (UIColor *)sel;        // the selected chat in the two-pane list
+ (UIColor *)text;       // primary text (near-black)
+ (UIColor *)dim;        // secondary text (grey)
+ (UIColor *)faint;      // tertiary text
+ (UIColor *)line;       // hairline separators
+ (UIColor *)accent;     // Telegram blue — the one accent
+ (UIColor *)link;       // in-text link blue
+ (UIColor *)warn;       // amber — "the iPad may not play this"
+ (UIColor *)danger;     // red — destructive / can't play

+ (UIColor *)inBubble;   // incoming bubble (white)
+ (UIColor *)outBubble;  // outgoing bubble (pale green)
+ (UIColor *)green;      // the green action colour
+ (UIColor *)badge;      // unread badge (blue)
+ (UIColor *)wall;       // wallpaper base colour (behind the bundled doodle)

// Telegram's deterministic peer colour — avatars and the group sender label pick
// one of seven by id, so the same person is always the same colour.
+ (UIColor *)peerColorForId:(long long)pid;

+ (void)styleNavBar:(UINavigationBar *)bar;
+ (void)styleTabBar:(UITabBar *)bar;

@end
