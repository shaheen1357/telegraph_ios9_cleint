#import <UIKit/UIKit.h>
@class TGMessage, TGButton, TGRelayClient;

// One message in the conversation: incoming/outgoing bubble over the wallpaper,
// sender name, forwarded-from, an optional inline photo or file card (with its
// thumbnail), attributed text with tappable links, and the inline-keyboard
// button rows below. Height and layout are driven by one shared geometry pass.
@interface TGBubbleCell : UITableViewCell

- (void)configureWithMessage:(TGMessage *)m client:(TGRelayClient *)client;
+ (CGFloat)heightForMessage:(TGMessage *)m width:(CGFloat)width;

@property (nonatomic, copy) void (^onFileTap)(void);
@property (nonatomic, copy) void (^onButtonTap)(TGButton *button);
@property (nonatomic, copy) void (^onLinkTap)(NSString *target);
@end
