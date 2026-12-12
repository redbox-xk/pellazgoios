#import <XCTest/XCTest.h>
#import <JavaScriptCore/JavaScriptCore.h>
#import "GNSessionStorageHandover.h"

@interface GNSessionStorageHandoverTests : XCTestCase
@end

@implementation GNSessionStorageHandoverTests

- (void)testSessionStorageKeepsOnlyStringsAndTakesTheOriginFromTheUrl {
    NSString *json = [GNSessionStorageHandover sessionStorageJsonWithItems:@{ @"token": @"T1", @"count": @2 }
                                                                  pageUrl:[NSURL URLWithString:@"https://X.com:443/feed"]];
    NSDictionary *saved = [NSJSONSerialization JSONObjectWithData:[json dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
    XCTAssertEqualObjects(saved, (@{ @"origin": @"https://x.com", @"items": @{ @"token": @"T1" } }));
}

- (void)testSessionStorageOriginKeepsANonDefaultPort {
    NSString *json = [GNSessionStorageHandover sessionStorageJsonWithItems:@{} pageUrl:[NSURL URLWithString:@"http://localhost:8000/"]];
    NSDictionary *saved = [NSJSONSerialization JSONObjectWithData:[json dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
    XCTAssertEqualObjects(saved[@"origin"], @"http://localhost:8000");
}

- (void)testSessionStorageNeedsAWebPageAndADictionary {
    XCTAssertNil([GNSessionStorageHandover sessionStorageJsonWithItems:@{} pageUrl:[NSURL URLWithString:@"file:///x.html"]]);
    XCTAssertNil([GNSessionStorageHandover sessionStorageJsonWithItems:@"{\"a\":\"1\"}" pageUrl:[NSURL URLWithString:@"https://x.com/"]]);
    XCTAssertNil([GNSessionStorageHandover sessionStorageJsonWithItems:@{} pageUrl:nil]);
}

- (void)testAPageValueCannotBreakOutOfTheRestoreScript {
    NSString *hostile = @"\"}});pwned = true;(function(){({\"a\":\"";
    NSString *json = [GNSessionStorageHandover sessionStorageJsonWithItems:@{ hostile: hostile } pageUrl:[NSURL URLWithString:@"https://x.com/"]];
    JSContext *context = [[JSContext alloc] init];
    [context evaluateScript:@"var window = this; var stored = {}; var pwned = false;"
        "var sessionStorage = { setItem: function (key, value) { stored[key] = value; } };"
        "var location = { origin: 'https://x.com' };"];
    [context evaluateScript:[GNSessionStorageHandover sessionStorageRestoreScriptWithJson:json]];
    XCTAssertNil(context.exception);
    XCTAssertFalse([context[@"pwned"] toBool]);
    XCTAssertEqualObjects([context[@"stored"] toDictionary], (@{ hostile: hostile }));
}

- (void)testRestoreScriptChecksOrigin {
    NSString *script = [GNSessionStorageHandover sessionStorageRestoreScriptWithJson:@"{\"origin\":\"https://x.com\",\"items\":{}}"];
    XCTAssertTrue([script containsString:@"location.origin"]);
    XCTAssertTrue([script containsString:@"https://x.com"]);
}

@end
