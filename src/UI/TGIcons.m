#import "TGIcons.h"

@implementation TGIcons

+ (UIImage *)icon:(TGIcon)type size:(CGFloat)size {
    CGSize s = CGSizeMake(size, size);
    UIGraphicsBeginImageContextWithOptions(s, NO, 0.0);
    UIColor *ink = [UIColor blackColor];  // template — real colour comes from tint
    [ink setStroke];
    [ink setFill];
    CGFloat w = size, h = size;
    CGFloat lw = MAX(1.5, size / 14.0);

    switch (type) {
        case TGIconChats: {
            CGRect r = CGRectInset(CGRectMake(0, 0, w, h * 0.82), w * 0.08, w * 0.08);
            UIBezierPath *b = [UIBezierPath bezierPathWithRoundedRect:r cornerRadius:r.size.height * 0.32];
            b.lineWidth = lw; [b stroke];
            UIBezierPath *tail = [UIBezierPath bezierPath];
            [tail moveToPoint:CGPointMake(w * 0.30, CGRectGetMaxY(r) - lw * 0.4)];
            [tail addLineToPoint:CGPointMake(w * 0.22, h * 0.96)];
            [tail addLineToPoint:CGPointMake(w * 0.46, CGRectGetMaxY(r) - lw * 0.4)];
            tail.lineWidth = lw; [tail stroke];
            break;
        }
        case TGIconSearch: {
            CGFloat r = size * 0.30;
            CGFloat cx = w * 0.42, cy = h * 0.42;
            UIBezierPath *ring = [UIBezierPath bezierPathWithOvalInRect:
                CGRectMake(cx - r, cy - r, r * 2, r * 2)];
            ring.lineWidth = lw; [ring stroke];
            UIBezierPath *handle = [UIBezierPath bezierPath];
            [handle moveToPoint:CGPointMake(cx + r * 0.7, cy + r * 0.7)];
            [handle addLineToPoint:CGPointMake(w * 0.84, h * 0.84)];
            handle.lineWidth = lw + 0.5; handle.lineCapStyle = kCGLineCapRound; [handle stroke];
            break;
        }
        case TGIconDownloads: {
            CGFloat cx = w / 2.0;
            UIBezierPath *arrow = [UIBezierPath bezierPath];
            [arrow moveToPoint:CGPointMake(cx, h * 0.12)];
            [arrow addLineToPoint:CGPointMake(cx, h * 0.58)];
            arrow.lineWidth = lw; [arrow stroke];
            UIBezierPath *head = [UIBezierPath bezierPath];
            [head moveToPoint:CGPointMake(cx - w * 0.16, h * 0.42)];
            [head addLineToPoint:CGPointMake(cx, h * 0.62)];
            [head addLineToPoint:CGPointMake(cx + w * 0.16, h * 0.42)];
            head.lineWidth = lw; head.lineJoinStyle = kCGLineJoinRound; [head stroke];
            UIBezierPath *tray = [UIBezierPath bezierPath];
            [tray moveToPoint:CGPointMake(w * 0.16, h * 0.74)];
            [tray addLineToPoint:CGPointMake(w * 0.16, h * 0.88)];
            [tray addLineToPoint:CGPointMake(w * 0.84, h * 0.88)];
            [tray addLineToPoint:CGPointMake(w * 0.84, h * 0.74)];
            tray.lineWidth = lw; tray.lineJoinStyle = kCGLineJoinRound; [tray stroke];
            break;
        }
        case TGIconSettings: {
            CGFloat rows[3] = { h * 0.26, h * 0.5, h * 0.74 };
            CGFloat knobX[3] = { w * 0.66, w * 0.36, w * 0.60 };
            for (int i = 0; i < 3; i++) {
                UIBezierPath *line = [UIBezierPath bezierPath];
                [line moveToPoint:CGPointMake(w * 0.14, rows[i])];
                [line addLineToPoint:CGPointMake(w * 0.86, rows[i])];
                line.lineWidth = lw; [line stroke];
                CGFloat kr = size * 0.09;
                UIBezierPath *knob = [UIBezierPath bezierPathWithOvalInRect:
                    CGRectMake(knobX[i] - kr, rows[i] - kr, kr * 2, kr * 2)];
                [[UIColor whiteColor] setFill]; [knob fill];
                knob.lineWidth = lw; [ink setStroke]; [knob stroke];
            }
            break;
        }
        case TGIconPlay: {
            UIBezierPath *t = [UIBezierPath bezierPath];
            [t moveToPoint:CGPointMake(w * 0.28, h * 0.18)];
            [t addLineToPoint:CGPointMake(w * 0.82, h * 0.5)];
            [t addLineToPoint:CGPointMake(w * 0.28, h * 0.82)];
            [t closePath]; [t fill];
            break;
        }
        case TGIconDownload: {
            CGFloat cx = w / 2.0;
            UIBezierPath *arrow = [UIBezierPath bezierPath];
            [arrow moveToPoint:CGPointMake(cx, h * 0.14)];
            [arrow addLineToPoint:CGPointMake(cx, h * 0.66)];
            arrow.lineWidth = lw; [arrow stroke];
            UIBezierPath *head = [UIBezierPath bezierPath];
            [head moveToPoint:CGPointMake(cx - w * 0.18, h * 0.46)];
            [head addLineToPoint:CGPointMake(cx, h * 0.70)];
            [head addLineToPoint:CGPointMake(cx + w * 0.18, h * 0.46)];
            head.lineWidth = lw; head.lineJoinStyle = kCGLineJoinRound; [head stroke];
            UIBezierPath *base = [UIBezierPath bezierPath];
            [base moveToPoint:CGPointMake(w * 0.22, h * 0.86)];
            [base addLineToPoint:CGPointMake(w * 0.78, h * 0.86)];
            base.lineWidth = lw; [base stroke];
            break;
        }
        case TGIconWarning: {
            UIBezierPath *tri = [UIBezierPath bezierPath];
            [tri moveToPoint:CGPointMake(w * 0.5, h * 0.12)];
            [tri addLineToPoint:CGPointMake(w * 0.92, h * 0.86)];
            [tri addLineToPoint:CGPointMake(w * 0.08, h * 0.86)];
            [tri closePath];
            tri.lineWidth = lw; tri.lineJoinStyle = kCGLineJoinRound; [tri stroke];
            UIBezierPath *stem = [UIBezierPath bezierPath];
            [stem moveToPoint:CGPointMake(w * 0.5, h * 0.38)];
            [stem addLineToPoint:CGPointMake(w * 0.5, h * 0.62)];
            stem.lineWidth = lw; [stem stroke];
            CGFloat dr = lw * 0.7;
            UIBezierPath *dot = [UIBezierPath bezierPathWithOvalInRect:
                CGRectMake(w * 0.5 - dr, h * 0.70 - dr, dr * 2, dr * 2)];
            [dot fill];
            break;
        }
        case TGIconMenu: {
            for (int i = 0; i < 3; i++) {
                CGFloat y = h * (0.28 + 0.22 * i);
                UIBezierPath *line = [UIBezierPath bezierPath];
                [line moveToPoint:CGPointMake(w * 0.16, y)];
                [line addLineToPoint:CGPointMake(w * 0.84, y)];
                line.lineWidth = lw; line.lineCapStyle = kCGLineCapRound; [line stroke];
            }
            break;
        }
        case TGIconBack: {
            UIBezierPath *c = [UIBezierPath bezierPath];
            [c moveToPoint:CGPointMake(w * 0.62, h * 0.22)];
            [c addLineToPoint:CGPointMake(w * 0.36, h * 0.5)];
            [c addLineToPoint:CGPointMake(w * 0.62, h * 0.78)];
            c.lineWidth = lw + 0.5; c.lineCapStyle = kCGLineCapRound;
            c.lineJoinStyle = kCGLineJoinRound; [c stroke];
            break;
        }
        case TGIconSend: {
            UIBezierPath *p = [UIBezierPath bezierPath];
            [p moveToPoint:CGPointMake(w * 0.14, h * 0.5)];
            [p addLineToPoint:CGPointMake(w * 0.86, h * 0.16)];
            [p addLineToPoint:CGPointMake(w * 0.50, h * 0.84)];
            [p addLineToPoint:CGPointMake(w * 0.44, h * 0.56)];
            [p closePath]; [p fill];
            break;
        }
        case TGIconAttach: {
            UIBezierPath *clip = [UIBezierPath bezierPath];
            [clip moveToPoint:CGPointMake(w * 0.66, h * 0.30)];
            [clip addLineToPoint:CGPointMake(w * 0.34, h * 0.62)];
            [clip addArcWithCenter:CGPointMake(w * 0.44, h * 0.72) radius:w * 0.14
                        startAngle:M_PI * 1.25 endAngle:M_PI * 0.25 clockwise:YES];
            [clip addLineToPoint:CGPointMake(w * 0.70, h * 0.34)];
            [clip addArcWithCenter:CGPointMake(w * 0.60, h * 0.24) radius:w * 0.14
                        startAngle:M_PI * 0.25 endAngle:M_PI * 1.25 clockwise:NO];
            clip.lineWidth = lw; clip.lineCapStyle = kCGLineCapRound;
            clip.lineJoinStyle = kCGLineJoinRound; [clip stroke];
            break;
        }
        case TGIconDots: {
            CGFloat cx = w * 0.5, r = size * 0.075;
            CGFloat ys[3] = { h * 0.26, h * 0.5, h * 0.74 };
            for (int i = 0; i < 3; i++) {
                UIBezierPath *d = [UIBezierPath bezierPathWithOvalInRect:
                    CGRectMake(cx - r, ys[i] - r, r * 2, r * 2)];
                [d fill];
            }
            break;
        }
        case TGIconBookmark: {
            UIBezierPath *b = [UIBezierPath bezierPath];
            [b moveToPoint:CGPointMake(w * 0.28, h * 0.14)];
            [b addLineToPoint:CGPointMake(w * 0.72, h * 0.14)];
            [b addLineToPoint:CGPointMake(w * 0.72, h * 0.86)];
            [b addLineToPoint:CGPointMake(w * 0.50, h * 0.66)];
            [b addLineToPoint:CGPointMake(w * 0.28, h * 0.86)];
            [b closePath];
            b.lineWidth = lw; b.lineJoinStyle = kCGLineJoinRound; [b stroke];
            break;
        }
        case TGIconCheck: {
            UIBezierPath *ring = [UIBezierPath bezierPathWithOvalInRect:
                CGRectInset(CGRectMake(0, 0, w, h), w * 0.1, h * 0.1)];
            [ring fill];
            UIBezierPath *tick = [UIBezierPath bezierPath];
            [tick moveToPoint:CGPointMake(w * 0.34, h * 0.52)];
            [tick addLineToPoint:CGPointMake(w * 0.46, h * 0.64)];
            [tick addLineToPoint:CGPointMake(w * 0.68, h * 0.38)];
            tick.lineWidth = lw; tick.lineCapStyle = kCGLineCapRound;
            tick.lineJoinStyle = kCGLineJoinRound;
            [[UIColor whiteColor] setStroke]; [tick stroke];
            break;
        }
        case TGIconMute: {
            UIBezierPath *sp = [UIBezierPath bezierPath];
            [sp moveToPoint:CGPointMake(w * 0.18, h * 0.40)];
            [sp addLineToPoint:CGPointMake(w * 0.30, h * 0.40)];
            [sp addLineToPoint:CGPointMake(w * 0.46, h * 0.26)];
            [sp addLineToPoint:CGPointMake(w * 0.46, h * 0.74)];
            [sp addLineToPoint:CGPointMake(w * 0.30, h * 0.60)];
            [sp addLineToPoint:CGPointMake(w * 0.18, h * 0.60)];
            [sp closePath];
            sp.lineWidth = lw; sp.lineJoinStyle = kCGLineJoinRound; [sp stroke];
            UIBezierPath *slash = [UIBezierPath bezierPath];
            [slash moveToPoint:CGPointMake(w * 0.58, h * 0.34)];
            [slash addLineToPoint:CGPointMake(w * 0.84, h * 0.66)];
            slash.lineWidth = lw; slash.lineCapStyle = kCGLineCapRound; [slash stroke];
            break;
        }
    }

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

@end
