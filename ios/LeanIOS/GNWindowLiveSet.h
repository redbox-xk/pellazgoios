#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// Stack indexes count from the root (0); the top `liveLimit` windows keep a live webview.
@interface GNWindowLiveSet : NSObject
+ (NSIndexSet *)indexesToDiscardInStackOfCount:(NSUInteger)count discarded:(NSIndexSet *)discarded liveLimit:(NSUInteger)liveLimit;
+ (NSIndexSet *)indexesToRestoreInStackOfCount:(NSUInteger)count discarded:(NSIndexSet *)discarded liveLimit:(NSUInteger)liveLimit;
@end

NS_ASSUME_NONNULL_END
