#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface GNSessionStorageHandover : NSObject
+ (NSString *)sessionStorageRestoreScriptWithJson:(NSString *)json;
+ (NSString *)sessionStorageCaptureScript;
// Builds the restore JSON natively from captured values, so nothing the page controls reaches the script as code.
+ (nullable NSString *)sessionStorageJsonWithItems:(nullable id)items pageUrl:(nullable NSURL *)url;
@end

NS_ASSUME_NONNULL_END
