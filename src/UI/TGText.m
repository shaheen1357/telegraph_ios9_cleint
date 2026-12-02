#import "TGText.h"

@implementation TGText

+ (NSString *)linkURLStringForTarget:(NSString *)target {
    NSCharacterSet *set = [NSCharacterSet alphanumericCharacterSet];
    NSString *enc = [target stringByAddingPercentEncodingWithAllowedCharacters:set] ?: @"";
    return [@"tglink://" stringByAppendingString:enc];
}

+ (NSString *)targetFromLinkURL:(NSURL *)url {
    NSString *s = url.absoluteString ?: @"";
    if ([s hasPrefix:@"tglink://"]) s = [s substringFromIndex:9];
    return [s stringByRemovingPercentEncoding] ?: s;
}

+ (NSAttributedString *)attributedFrom:(NSString *)text
                              entities:(NSArray *)entities
                                  font:(UIFont *)font
                                 color:(UIColor *)color
                             linkColor:(UIColor *)linkColor {
    NSString *src = text.length ? text : @"";
    NSMutableAttributedString *out = [[NSMutableAttributedString alloc]
        initWithString:src attributes:@{ NSFontAttributeName: font,
                                         NSForegroundColorAttributeName: color }];
    NSUInteger len = out.length;

    UIFont *bold = [UIFont boldSystemFontOfSize:font.pointSize];
    UIFont *ital = [UIFont italicSystemFontOfSize:font.pointSize];
    UIFont *mono = [UIFont fontWithName:@"Menlo" size:font.pointSize - 1] ?: font;

    for (id e in entities) {
        if (![e isKindOfClass:[NSDictionary class]]) continue;
        NSString *type = e[@"type"];
        if (![type isKindOfClass:[NSString class]]) continue;
        NSInteger off = [e[@"offset"] integerValue];
        NSInteger L = [e[@"length"] integerValue];
        if (off < 0 || L <= 0 || (NSUInteger)(off + L) > len) continue;   // guard
        NSRange r = NSMakeRange(off, L);

        if ([type isEqualToString:@"bold"]) {
            [out addAttribute:NSFontAttributeName value:bold range:r];
        } else if ([type isEqualToString:@"italic"]) {
            [out addAttribute:NSFontAttributeName value:ital range:r];
        } else if ([type isEqualToString:@"code"]) {
            [out addAttribute:NSFontAttributeName value:mono range:r];
        } else if ([type isEqualToString:@"underline"]) {
            [out addAttribute:NSUnderlineStyleAttributeName value:@(NSUnderlineStyleSingle) range:r];
        } else if ([type isEqualToString:@"strike"]) {
            [out addAttribute:NSStrikethroughStyleAttributeName value:@(NSUnderlineStyleSingle) range:r];
        } else if ([type isEqualToString:@"spoiler"]) {
            [out addAttribute:NSBackgroundColorAttributeName
                        value:[UIColor colorWithWhite:0.55 alpha:0.35] range:r];
        } else if ([type isEqualToString:@"url"] ||
                   [type isEqualToString:@"text_url"] ||
                   [type isEqualToString:@"mention"]) {
            NSString *target;
            if ([type isEqualToString:@"text_url"]) {
                target = [e[@"url"] isKindOfClass:[NSString class]] ? e[@"url"] : @"";
            } else {
                target = [src substringWithRange:r];
            }
            if (target.length) {
                NSURL *u = [NSURL URLWithString:[self linkURLStringForTarget:target]];
                if (u) [out addAttribute:NSLinkAttributeName value:u range:r];
            }
            [out addAttribute:NSForegroundColorAttributeName value:linkColor range:r];
        }
    }
    return out;
}

@end
