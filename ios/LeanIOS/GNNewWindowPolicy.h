#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#import <WebKit/WebKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, GNNavigationKind) {
    GNNavigationKindLink,
    GNNavigationKindFormSubmit,
    // Back, forward and reload: never started by a tap on the page.
    GNNavigationKindHistory,
    GNNavigationKindOther
};

@interface GNNavigationFacts : NSObject
@property BOOL isMainFrame;
@property (copy, nullable) NSString *httpMethod;
@property GNNavigationKind kind;
@property BOOL tapStarted;
@property BOOL isInitialLoad;
@property BOOL isCurrentDocument;
@property BOOL staysInApp;
@property BOOL matchesRule;
@property BOOL isStartUrl;
@property BOOL isRootWindow;
@end

@interface GNNewWindowPolicy : NSObject
+ (BOOL)shouldOpenInNewWindow:(GNNavigationFacts *)facts;
+ (BOOL)shouldReturnToRoot:(GNNavigationFacts *)facts;
+ (BOOL)url:(nullable NSURL *)url repeatsOpeningWindowUrl:(nullable NSURL *)openingWindowUrl;
+ (nullable NSString *)stringWithoutFragment:(nullable NSString *)url;
@end

extern NSString * const GNTapMessageHandlerName;

@interface GNTapTracker : NSObject
// WebKit has no user-gesture flag for script navigations, so the page reports each tap.
+ (NSString *)tapReporterScript;
- (void)recordTapAt:(CFTimeInterval)time;
// A tap starts at most one navigation, and only within a second of it.
- (BOOL)consumeTapAt:(CFTimeInterval)time;
@end

// WKUserContentController retains its handlers; this keeps it from retaining the window.
@interface GNWeakScriptMessageHandler : NSObject <WKScriptMessageHandler>
@property (weak, nullable) id<WKScriptMessageHandler> target;
- (instancetype)initWithTarget:(id<WKScriptMessageHandler>)target;
@end

NS_ASSUME_NONNULL_END
