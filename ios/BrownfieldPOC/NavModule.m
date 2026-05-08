#import <React/RCTBridgeModule.h>

// Nav (JS-side name) -> NavModule (Swift @objc alias).
@interface RCT_EXTERN_REMAP_MODULE(Nav, NavModule, NSObject)

RCT_EXTERN_METHOD(dismiss)

@end
