#import "GNNewWindowPolicy.h"

static const CFTimeInterval kTapLifetime = 1.0;

NSString * const GNTapMessageHandlerName = @"medianTap";

@implementation GNNavigationFacts
@end

@implementation GNNewWindowPolicy

+ (BOOL)isUserStartedGet:(GNNavigationFacts *)facts {
    BOOL isGet = !facts.httpMethod || [facts.httpMethod caseInsensitiveCompare:@"GET"] == NSOrderedSame;
    BOOL userStarted = facts.kind == GNNavigationKindLink || facts.kind == GNNavigationKindFormSubmit
        || (facts.kind == GNNavigationKindOther && facts.tapStarted);
    return facts.isMainFrame && isGet && userStarted;
}

+ (BOOL)shouldOpenInNewWindow:(GNNavigationFacts *)facts {
    return [self isUserStartedGet:facts]
        && !facts.isInitialLoad && !facts.isCurrentDocument
        && facts.staysInApp && facts.matchesRule;
}

// While WebKit decides on a server redirect it already reports the target as the current URL,
// so isCurrentDocument also keeps a redirect to the start URL in place.
+ (BOOL)shouldReturnToRoot:(GNNavigationFacts *)facts {
    return [self isUserStartedGet:facts] && facts.isStartUrl && !facts.isRootWindow && !facts.isCurrentDocument;
}

+ (BOOL)url:(NSURL *)url repeatsOpeningWindowUrl:(NSURL *)openingWindowUrl {
    NSString *opening = [self stringWithoutFragment:openingWindowUrl.absoluteString];
    return opening && [opening isEqualToString:[self stringWithoutFragment:url.absoluteString]];
}

+ (NSString *)stringWithoutFragment:(NSString *)url {
    NSRange fragmentStart = [url rangeOfString:@"#"];
    return fragmentStart.location == NSNotFound ? url : [url substringToIndex:fragmentStart.location];
}

@end

@interface GNTapTracker ()
@property CFTimeInterval lastTapTime;
@property BOOL hasUnusedTap;
@end

@implementation GNTapTracker

+ (NSString *)tapReporterScript {
    return [NSString stringWithFormat:@"(function () {\n"
        "  if (window.__medianTapReporter) return;\n"
        "  window.__medianTapReporter = true;\n"
        "  document.addEventListener('click', function () {\n"
        "    window.webkit.messageHandlers.%@.postMessage({ tap: true });\n"
        "  }, true);\n"
        "})();", GNTapMessageHandlerName];
}

- (void)recordTapAt:(CFTimeInterval)time {
    self.lastTapTime = time;
    self.hasUnusedTap = YES;
}

- (BOOL)consumeTapAt:(CFTimeInterval)time {
    CFTimeInterval age = time - self.lastTapTime;
    if (!self.hasUnusedTap || age < 0 || age > kTapLifetime) return NO;
    self.hasUnusedTap = NO;
    return YES;
}

@end

@implementation GNWeakScriptMessageHandler

- (instancetype)initWithTarget:(id<WKScriptMessageHandler>)target {
    if (self = [super init]) {
        _target = target;
    }
    return self;
}

- (void)userContentController:(WKUserContentController *)userContentController didReceiveScriptMessage:(WKScriptMessage *)message {
    [self.target userContentController:userContentController didReceiveScriptMessage:message];
}

@end
