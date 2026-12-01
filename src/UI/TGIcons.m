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
    }

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

@end
