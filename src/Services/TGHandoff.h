#import <UIKit/UIKit.h>

// Hands a downloaded file to VLC the right way.
//
// The system share sheet drops a file in VLC's Documents/Inbox, which the old
// iOS-9 VLC build doesn't read. On the jailbreak we can do better: find VLC's
// own data container and move the file straight into its Documents root. Both
// live on the same volume, so the move is instant and never leaves a second
// copy — which also honours the 16 GB "one copy only" rule for free.
//
// Reaching another app's container needs the build to be platformed out of the
// sandbox; if it isn't (or VLC isn't installed), vlcDocumentsDir returns nil and
// the caller falls back to the share sheet.
@interface TGHandoff : NSObject

// VLC's Documents directory, or nil if it can't be reached.
+ (NSString *)vlcDocumentsDir;

// Move the file into VLC's Documents (off the main thread); completion on main.
+ (void)moveToVLC:(NSURL *)fileURL
       documents:(NSString *)vlcDocs
      completion:(void (^)(BOOL ok, NSError *error))completion;

@end
