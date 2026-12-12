#import "GNWindowLiveSet.h"

@implementation GNWindowLiveSet

+ (NSUInteger)firstLiveIndexInStackOfCount:(NSUInteger)count liveLimit:(NSUInteger)liveLimit {
    return count > liveLimit ? count - liveLimit : 0;
}

+ (NSIndexSet *)indexesToDiscardInStackOfCount:(NSUInteger)count discarded:(NSIndexSet *)discarded liveLimit:(NSUInteger)liveLimit {
    NSMutableIndexSet *toDiscard = [NSMutableIndexSet indexSetWithIndexesInRange:NSMakeRange(0, [self firstLiveIndexInStackOfCount:count liveLimit:liveLimit])];
    [toDiscard removeIndexes:discarded];
    return toDiscard;
}

+ (NSIndexSet *)indexesToRestoreInStackOfCount:(NSUInteger)count discarded:(NSIndexSet *)discarded liveLimit:(NSUInteger)liveLimit {
    NSUInteger firstLive = [self firstLiveIndexInStackOfCount:count liveLimit:liveLimit];
    return [discarded indexesPassingTest:^BOOL(NSUInteger index, BOOL *stop) {
        return index >= firstLive && index < count;
    }];
}

@end
