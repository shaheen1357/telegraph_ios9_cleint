#import "TGTheme.h"

static UIColor *hex(unsigned int rgb) {
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                           green:((rgb >> 8) & 0xFF) / 255.0
                            blue:(rgb & 0xFF) / 255.0
                           alpha:1.0];
}

@implementation TGTheme

+ (UIColor *)bg      { return hex(0x12161C); }
+ (UIColor *)card    { return hex(0x1A2029); }
+ (UIColor *)text    { return hex(0xE8EAED); }
+ (UIColor *)dim     { return hex(0x97A0AA); }
+ (UIColor *)faint   { return hex(0x6B7480); }
+ (UIColor *)line    { return hex(0x262D37); }
+ (UIColor *)accent  { return hex(0x86B0A1); }
+ (UIColor *)warn    { return hex(0xC9A26B); }

+ (void)styleNavBar:(UINavigationBar *)bar {
    bar.barTintColor = [self card];
    bar.tintColor = [self accent];
    bar.translucent = NO;
    bar.titleTextAttributes = @{ NSForegroundColorAttributeName: [self text] };
    // keep the old hairline, just colour it into the palette
    bar.shadowImage = [[UIImage alloc] init];
}

+ (void)styleTabBar:(UITabBar *)bar {
    bar.barTintColor = [self card];
    bar.tintColor = [self accent];
    bar.translucent = NO;
    if ([bar respondsToSelector:@selector(setUnselectedItemTintColor:)]) {
        bar.unselectedItemTintColor = [self faint];
    }
}

@end
