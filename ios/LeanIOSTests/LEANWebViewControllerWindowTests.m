#import <XCTest/XCTest.h>
#import <WebKit/WebKit.h>
#import "LEANWebViewController.h"
#import "GNNewWindowPolicy.h"
@import MedianCoreKMP;

@interface LEANWebViewController (WindowTesting)
- (void)releaseWebview:(WKWebView *)webview;
- (void)pushWindowWithUrl:(NSURL *)url sessionStorageJson:(NSString *)sessionStorageJson;
- (BOOL)isStartUrl:(NSURL *)url;
+ (BOOL)url:(NSURL *)url matchesStartUrl:(NSString *)startUrl;
@end

@interface LEANWebViewControllerWindowTests : XCTestCase
@end

@implementation LEANWebViewControllerWindowTests

- (LEANWebViewController *)window {
    UIStoryboard *storyboard = [UIStoryboard storyboardWithName:@"Main" bundle:nil];
    return [storyboard instantiateViewControllerWithIdentifier:@"webviewController"];
}

// A window.open window shares its opener's content controller.
- (void)testClosingAWindowKeepsTheHandlersOfTheWindowSharingItsContentController {
    WKWebViewConfiguration *configuration = [[WKWebViewConfiguration alloc] init];
    LEANWebViewController *opener = [self window];
    opener.initialWebview = [[WKWebView alloc] initWithFrame:CGRectZero configuration:configuration];
    [opener loadViewIfNeeded];

    LEANWebViewController *child = [self window];
    WKWebView *childWebview = [[WKWebView alloc] initWithFrame:CGRectZero configuration:configuration];
    child.initialWebview = childWebview;
    [child loadViewIfNeeded];

    WKUserContentController *shared = childWebview.configuration.userContentController;
    WKWebView *openerWebview = [opener valueForKey:@"wkWebview"];
    XCTAssertEqual(shared, openerWebview.configuration.userContentController);

    [child releaseWebview:childWebview];

    GNWeakScriptMessageHandler *probe = [[GNWeakScriptMessageHandler alloc] initWithTarget:(id<WKScriptMessageHandler>)opener];
    XCTAssertThrows([shared addScriptMessageHandler:probe name:GNTapMessageHandlerName],
                    @"the opener's handler should still be registered");
}

- (void)testAWindowOutsideTheStackDoesNotPushWindows {
    LEANWebViewController *detached = [self window];
    [detached pushWindowWithUrl:[NSURL URLWithString:@"https://example.com/post/1"] sessionStorageJson:nil];
    XCTAssertNil(detached.navigationController);
}

- (void)testStartUrlMatchesWithOrWithoutTrailingSlashAndFragment {
    NSString *initialUrl = MCKMPMutableConfig.shared.instance.initialUrl;
    NSString *bare = [initialUrl hasSuffix:@"/"] ? [initialUrl substringToIndex:initialUrl.length - 1] : initialUrl;
    XCTAssertGreaterThan(bare.length, 0);
    LEANWebViewController *window = [self window];
    XCTAssertTrue([window isStartUrl:[NSURL URLWithString:bare]]);
    XCTAssertTrue([window isStartUrl:[NSURL URLWithString:[bare stringByAppendingString:@"/"]]]);
    XCTAssertTrue([window isStartUrl:[NSURL URLWithString:[bare stringByAppendingString:@"/#top"]]]);
    XCTAssertFalse([window isStartUrl:[NSURL URLWithString:[bare stringByAppendingString:@"/other"]]]);
    XCTAssertFalse([window isStartUrl:nil]);
}

- (void)testStartUrlWithAFragmentStillMatches {
    XCTAssertTrue([LEANWebViewController url:[NSURL URLWithString:@"https://example.com/#home"] matchesStartUrl:@"https://example.com/#home"]);
    XCTAssertTrue([LEANWebViewController url:[NSURL URLWithString:@"https://example.com/"] matchesStartUrl:@"https://example.com/#home"]);
    XCTAssertTrue([LEANWebViewController url:[NSURL URLWithString:@"https://example.com/index.html"] matchesStartUrl:@"https://example.com/index.html#top"]);
    XCTAssertFalse([LEANWebViewController url:[NSURL URLWithString:@"https://example.com/other"] matchesStartUrl:@"https://example.com/#home"]);
    XCTAssertFalse([LEANWebViewController url:[NSURL URLWithString:@"https://example.com/"] matchesStartUrl:nil]);
}

@end
