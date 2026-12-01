#import <UIKit/UIKit.h>
@class TGFile;

@interface TGFileCell : UITableViewCell
- (void)configureWithFile:(TGFile *)file downloading:(BOOL)downloading onDevice:(BOOL)onDevice;
@end
