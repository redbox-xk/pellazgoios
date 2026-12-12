#import <XCTest/XCTest.h>
#import <JavaScriptCore/JavaScriptCore.h>
#import "GNNewWindowPolicy.h"

@interface GNNewWindowPolicyTests : XCTestCase
@end

@implementation GNNewWindowPolicyTests

- (GNNavigationFacts *)ruleLinkFacts {
    GNNavigationFacts *facts = [[GNNavigationFacts alloc] init];
    facts.isMainFrame = YES;
    facts.httpMethod = @"GET";
    facts.kind = GNNavigationKindLink;
    facts.isInitialLoad = NO;
    facts.isCurrentDocument = NO;
    facts.staysInApp = YES;
    facts.matchesRule = YES;
    return facts;
}

- (void)testLinkToRuleUrlOpens {
    XCTAssertTrue([GNNewWindowPolicy shouldOpenInNewWindow:[self ruleLinkFacts]]);
}

- (void)testEachConditionBlocks {
    NSDictionary<NSString *, void (^)(GNNavigationFacts *)> *blockers = @{
        @"sub frame": ^(GNNavigationFacts *facts) { facts.isMainFrame = NO; },
        @"POST": ^(GNNavigationFacts *facts) { facts.httpMethod = @"POST"; },
        @"initial load": ^(GNNavigationFacts *facts) { facts.isInitialLoad = YES; },
        @"current document": ^(GNNavigationFacts *facts) { facts.isCurrentDocument = YES; },
        @"leaves the app": ^(GNNavigationFacts *facts) { facts.staysInApp = NO; },
        @"no rule": ^(GNNavigationFacts *facts) { facts.matchesRule = NO; },
    };
    [blockers enumerateKeysAndObjectsUsingBlock:^(NSString *name, void (^block)(GNNavigationFacts *), BOOL *stop) {
        GNNavigationFacts *facts = [self ruleLinkFacts];
        block(facts);
        XCTAssertFalse([GNNewWindowPolicy shouldOpenInNewWindow:facts], @"%@", name);
    }];
}

- (void)testOtherNavigationNeedsTap {
    GNNavigationFacts *facts = [self ruleLinkFacts];
    facts.kind = GNNavigationKindOther;
    facts.tapStarted = NO;
    XCTAssertFalse([GNNewWindowPolicy shouldOpenInNewWindow:facts]);
    facts.tapStarted = YES;
    XCTAssertTrue([GNNewWindowPolicy shouldOpenInNewWindow:facts]);
}

- (void)testHistoryNavigationNeverOpens {
    GNNavigationFacts *facts = [self ruleLinkFacts];
    facts.kind = GNNavigationKindHistory;
    facts.tapStarted = YES;
    XCTAssertFalse([GNNewWindowPolicy shouldOpenInNewWindow:facts]);
}

- (void)testFormSubmitWithGetOpens {
    GNNavigationFacts *facts = [self ruleLinkFacts];
    facts.kind = GNNavigationKindFormSubmit;
    XCTAssertTrue([GNNewWindowPolicy shouldOpenInNewWindow:facts]);
}

- (GNNavigationFacts *)startUrlLinkFacts {
    GNNavigationFacts *facts = [self ruleLinkFacts];
    facts.matchesRule = NO;
    facts.isStartUrl = YES;
    facts.isRootWindow = NO;
    return facts;
}

- (void)testStartUrlLinkInAPushedWindowReturnsToRoot {
    XCTAssertTrue([GNNewWindowPolicy shouldReturnToRoot:[self startUrlLinkFacts]]);
}

- (void)testEachConditionKeepsTheStartUrlInPlace {
    NSDictionary<NSString *, void (^)(GNNavigationFacts *)> *blockers = @{
        // WebKit reports a server redirect's target as the webview's URL while it decides on it.
        @"server redirect": ^(GNNavigationFacts *facts) { facts.isCurrentDocument = YES; },
        @"root window": ^(GNNavigationFacts *facts) { facts.isRootWindow = YES; },
        @"not the start URL": ^(GNNavigationFacts *facts) { facts.isStartUrl = NO; },
        @"POST": ^(GNNavigationFacts *facts) { facts.httpMethod = @"POST"; },
        @"history": ^(GNNavigationFacts *facts) { facts.kind = GNNavigationKindHistory; },
        @"script without a tap": ^(GNNavigationFacts *facts) { facts.kind = GNNavigationKindOther; facts.tapStarted = NO; },
    };
    [blockers enumerateKeysAndObjectsUsingBlock:^(NSString *name, void (^block)(GNNavigationFacts *), BOOL *stop) {
        GNNavigationFacts *facts = [self startUrlLinkFacts];
        block(facts);
        XCTAssertFalse([GNNewWindowPolicy shouldReturnToRoot:facts], @"%@", name);
    }];
}

- (void)testTapCountsOnce {
    GNTapTracker *tracker = [[GNTapTracker alloc] init];
    [tracker recordTapAt:10.0];
    XCTAssertTrue([tracker consumeTapAt:10.5]);
    XCTAssertFalse([tracker consumeTapAt:10.6]);
}

- (void)testTapExpires {
    GNTapTracker *tracker = [[GNTapTracker alloc] init];
    [tracker recordTapAt:10.0];
    XCTAssertFalse([tracker consumeTapAt:11.01]);
}

- (void)testTapReporterReportsEveryClickAndLeavesItAlone {
    JSContext *context = [[JSContext alloc] init];
    [context evaluateScript:@"var window = this; var posted = []; var listeners = [];"
        "window.webkit = { messageHandlers: { medianTap: { postMessage: function (message) { posted.push(message); } } } };"
        "var document = { addEventListener: function (type, handler, capture) { listeners.push({ type: type, handler: handler, capture: capture }); } };"];
    [context evaluateScript:[GNTapTracker tapReporterScript]];
    [context evaluateScript:[GNTapTracker tapReporterScript]];
    [context evaluateScript:@"var event = { cancelled: false, stopped: false,"
        "  preventDefault: function () { this.cancelled = true; },"
        "  stopPropagation: function () { this.stopped = true; }, stopImmediatePropagation: function () { this.stopped = true; } };"
        "listeners.forEach(function (listener) { listener.handler(event); });"];
    XCTAssertNil(context.exception);
    XCTAssertEqual([context[@"listeners"][@"length"] toInt32], 1, @"installed twice, listening once");
    XCTAssertEqualObjects([context[@"listeners"][0][@"type"] toString], @"click");
    XCTAssertTrue([context[@"listeners"][0][@"capture"] toBool]);
    XCTAssertEqualObjects([context[@"posted"] toArray], (@[@{ @"tap": @YES }]));
    XCTAssertFalse([context[@"event"][@"cancelled"] toBool]);
    XCTAssertFalse([context[@"event"][@"stopped"] toBool]);
}

- (void)testSameUrlRepeatsTheOpeningWindow {
    NSURL *opening = [NSURL URLWithString:@"https://example.com/post/1"];
    XCTAssertTrue([GNNewWindowPolicy url:[NSURL URLWithString:@"https://example.com/post/1"] repeatsOpeningWindowUrl:opening]);
    XCTAssertTrue([GNNewWindowPolicy url:[NSURL URLWithString:@"https://example.com/post/1#top"] repeatsOpeningWindowUrl:opening]);
    XCTAssertFalse([GNNewWindowPolicy url:[NSURL URLWithString:@"https://example.com/post/2"] repeatsOpeningWindowUrl:opening]);
    XCTAssertFalse([GNNewWindowPolicy url:opening repeatsOpeningWindowUrl:nil]);
}

@end
