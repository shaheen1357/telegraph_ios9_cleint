#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGGuess) {
    TGGuessUnknown = 0,   // name told us nothing
    TGGuessOK,            // name looks like something the A5 plays (x264/h264)
    TGGuessIncompatible,  // name looks like x265/HEVC/4K — probably won't play
};

// One downloadable document from /files.
@interface TGFile : NSObject
@property (nonatomic) long long msgId;
@property (nonatomic) long long chatId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic) long long size;      // bytes
@property (nonatomic, copy) NSString *mime;
@property (nonatomic) TGGuess guess;       // cheap, from the filename
@property (nonatomic, copy) NSString *caption;

+ (NSArray<TGFile *> *)fromArray:(id)array;
+ (NSString *)humanSize:(long long)bytes;  // "1.4 GB"
- (NSString *)displayName;                 // name, or caption, or a fallback
@end
