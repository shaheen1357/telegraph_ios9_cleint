#import "TGDownloadFlow.h"
#import "TGFile.h"
#import "TGApp.h"
#import "TGRelayClient.h"
#import "TGDownloadManager.h"
#import "TGTheme.h"
#import "TGHUD.h"

@implementation TGDownloadFlow

+ (BOOL)isOnDevice:(TGFile *)f {
    NSString *name = [f displayName];
    for (NSURL *u in [[TGDownloadManager shared] localFiles]) {
        if ([[u lastPathComponent] isEqualToString:name]) return YES;
    }
    return NO;
}

+ (void)offerFile:(TGFile *)f fromViewController:(UIViewController *)vc {
    if (!f) return;
    if ([self isOnDevice:f]) {
        [self alertFrom:vc title:@"Already downloaded"
                message:@"This file is on your iPad — open the Downloads tab."];
        return;
    }
    if ([[TGDownloadManager shared] isDownloadingName:[f displayName]]) {
        [self alertFrom:vc title:@"Downloading"
                message:@"This file is already downloading — see the Downloads tab."];
        return;
    }
    [TGHUD show:@"Checking format…" in:(vc.navigationController.view ?: vc.view)];
    [[TGApp shared].client probeChat:f.chatId msg:f.msgId done:^(NSDictionary *d, NSError *e) {
        [TGHUD hide];
        if (e) {
            [self offer:f from:vc heading:@"Couldn't check the format"
                  body:[NSString stringWithFormat:@"%@\n\nDownload anyway?", e.localizedDescription]
                danger:YES];
            return;
        }
        BOOL checked = [d[@"checked"] boolValue];
        BOOL playable = [d[@"playable"] boolValue];
        NSString *reason = [d[@"reason"] isKindOfClass:[NSString class]] ? d[@"reason"] : @"";
        NSString *codec = [d[@"codec"] isKindOfClass:[NSString class]] ? d[@"codec"] : @"";
        NSInteger h = [d[@"height"] integerValue];
        if (playable) {
            NSString *dim = h > 0 ? [NSString stringWithFormat:@"%@ · %ldp", codec, (long)h] : codec;
            [self offer:f from:vc heading:@"Ready to download"
                  body:[NSString stringWithFormat:@"%@\n%@ · %@\n\nThis should play on your iPad.",
                        [f displayName], dim, [TGFile humanSize:f.size]]
                danger:NO];
        } else if (!checked) {
            [self offer:f from:vc heading:@"Couldn't read the format"
                  body:[(reason.length ? reason : @"This may be an archive or an unusual container.")
                        stringByAppendingString:@"\n\nDownload anyway?"]
                danger:YES];
        } else {
            [self offer:f from:vc heading:@"Your iPad can't play this"
                  body:[NSString stringWithFormat:@"%@\n\nDownload anyway?",
                        reason.length ? reason : @"It's not an 8-bit H.264 the A5 can decode."]
                danger:YES];
        }
    }];
}

+ (void)offer:(TGFile *)f from:(UIViewController *)vc
      heading:(NSString *)heading body:(NSString *)body danger:(BOOL)danger {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:heading
        message:body preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:(danger ? @"Download anyway" : @"Download")
        style:(danger ? UIAlertActionStyleDestructive : UIAlertActionStyleDefault)
        handler:^(UIAlertAction *x) {
            [[TGDownloadManager shared] startChat:f.chatId msg:f.msgId
                name:[f displayName] size:f.size usingClient:[TGApp shared].client];
            [self alertFrom:vc title:@"Downloading"
                message:@"It's downloading in the background — watch the Downloads tab. You can lock the iPad; it keeps going."];
        }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [vc presentViewController:a animated:YES completion:nil];
}

+ (void)alertFrom:(UIViewController *)vc title:(NSString *)title message:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg
        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [vc presentViewController:a animated:YES completion:nil];
}

@end
