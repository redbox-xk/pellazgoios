#import "GNSessionStorageHandover.h"

@implementation GNSessionStorageHandover

+ (NSString *)sessionStorageRestoreScriptWithJson:(NSString *)json {
    return [NSString stringWithFormat:@"(function (saved) {\n"
        "  if (!saved || !saved.items || location.origin !== saved.origin) return;\n"
        "  Object.keys(saved.items).forEach(function (key) {\n"
        "    try { sessionStorage.setItem(key, saved.items[key]); } catch (e) {}\n"
        "  });\n"
        "})(%@);", json];
}

+ (NSString *)sessionStorageCaptureScript {
    return @"(function () {\n"
        "  var items = {};\n"
        "  for (var i = 0; i < sessionStorage.length; i++) {\n"
        "    var key = sessionStorage.key(i);\n"
        "    items[key] = sessionStorage.getItem(key);\n"
        "  }\n"
        "  return items;\n"
        "})()";
}

+ (nullable NSString *)sessionStorageJsonWithItems:(nullable id)items pageUrl:(nullable NSURL *)url {
    NSString *origin = [self originOfUrl:url];
    if (!origin || ![items isKindOfClass:[NSDictionary class]]) return nil;
    NSMutableDictionary<NSString *, NSString *> *stringItems = [NSMutableDictionary dictionary];
    [(NSDictionary *)items enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
        if ([key isKindOfClass:[NSString class]] && [value isKindOfClass:[NSString class]]) stringItems[key] = value;
    }];
    NSData *json = [NSJSONSerialization dataWithJSONObject:@{ @"origin": origin, @"items": stringItems } options:0 error:nil];
    return json ? [[NSString alloc] initWithData:json encoding:NSUTF8StringEncoding] : nil;
}

+ (nullable NSString *)originOfUrl:(nullable NSURL *)url {
    NSString *scheme = url.scheme.lowercaseString;
    NSString *host = url.host.lowercaseString;
    if (!host.length || !([scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"])) return nil;
    NSInteger defaultPort = [scheme isEqualToString:@"https"] ? 443 : 80;
    BOOL showsPort = url.port && url.port.integerValue != defaultPort;
    return showsPort ? [NSString stringWithFormat:@"%@://%@:%@", scheme, host, url.port] : [NSString stringWithFormat:@"%@://%@", scheme, host];
}

@end
