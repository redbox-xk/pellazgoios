#import <XCTest/XCTest.h>
#import "GNWindowLiveSet.h"

@interface GNWindowLiveSetTests : XCTestCase
@end

@implementation GNWindowLiveSetTests

- (void)testSixthWindowDiscardsTheBottomOne {
    NSIndexSet *discard = [GNWindowLiveSet indexesToDiscardInStackOfCount:6 discarded:[NSIndexSet indexSet] liveLimit:5];
    XCTAssertEqualObjects(discard, [NSIndexSet indexSetWithIndex:0]);
}

- (void)testPoppingBackRestores {
    NSIndexSet *restore = [GNWindowLiveSet indexesToRestoreInStackOfCount:5 discarded:[NSIndexSet indexSetWithIndex:0] liveLimit:5];
    XCTAssertEqualObjects(restore, [NSIndexSet indexSetWithIndex:0]);
}

- (void)testFiftyWindows {
    NSIndexSet *discard = [GNWindowLiveSet indexesToDiscardInStackOfCount:50 discarded:[NSIndexSet indexSet] liveLimit:5];
    XCTAssertEqualObjects(discard, [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, 45)]);
}

- (void)testAlreadyDiscardedIsNotDiscardedAgain {
    NSIndexSet *discard = [GNWindowLiveSet indexesToDiscardInStackOfCount:7 discarded:[NSIndexSet indexSetWithIndex:0] liveLimit:5];
    XCTAssertEqualObjects(discard, [NSIndexSet indexSetWithIndex:1]);
}

- (void)testNothingToRestoreWhileStillBelowTheLiveSet {
    NSIndexSet *restore = [GNWindowLiveSet indexesToRestoreInStackOfCount:7 discarded:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, 2)] liveLimit:5];
    XCTAssertEqual(restore.count, 0);
}

@end
