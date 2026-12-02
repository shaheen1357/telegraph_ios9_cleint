#import "TGTheme.h"

static UIColor *hex(unsigned int rgb) {
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                           green:((rgb >> 8) & 0xFF) / 255.0
                            blue:(rgb & 0xFF) / 255.0
                           alpha:1.0];
}

@implementation TGTheme

+ (UIColor *)bg       { return hex(0xFFFFFF); }
+ (UIColor *)card     { return hex(0xFFFFFF); }
+ (UIColor *)hover    { return hex(0xF3F4F6); }
+ (UIColor *)sel      { return hex(0xEAF3FC); }
+ (UIColor *)text     { return hex(0x0F0F0F); }
+ (UIColor *)dim      { return hex(0x707579); }
+ (UIColor *)faint    { return hex(0xA0A6AC); }
+ (UIColor *)line     { return hex(0xE7E8EC); }
+ (UIColor *)accent   { return hex(0x3390EC); }
+ (UIColor *)link     { return hex(0x1C93E3); }
+ (UIColor *)warn     { return hex(0xC98A2E); }
+ (UIColor *)danger   { return hex(0xE0533D); }

+ (UIColor *)inBubble  { return hex(0xFFFFFF); }
+ (UIColor *)outBubble { return hex(0xEEFFDE); }
+ (UIColor *)green     { return hex(0x4FAE4E); }
+ (UIColor *)badge     { return hex(0x58B5F5); }
+ (UIColor *)wall      { return hex(0xCFE6C3); }

+ (UIColor *)peerColorForId:(long long)pid {
    static const unsigned int palette[7] = {
        0xE17076, 0x7BC862, 0xE5CA77, 0x65AADD, 0xA695E7, 0xEE7AAE, 0x6EC9CB };
    long long v = pid < 0 ? -pid : pid;
    return hex(palette[(NSUInteger)(v % 7)]);
}

+ (void)styleNavBar:(UINavigationBar *)bar {
    bar.barTintColor = [self bg];
    bar.tintColor = [self accent];
    bar.translucent = NO;
    bar.titleTextAttributes = @{ NSForegroundColorAttributeName: [self text] };
}

+ (void)styleTabBar:(UITabBar *)bar {
    bar.barTintColor = [self bg];
    bar.tintColor = [self accent];
    bar.translucent = NO;
    if ([bar respondsToSelector:@selector(setUnselectedItemTintColor:)]) {
        bar.unselectedItemTintColor = [self faint];
    }
}

@end
