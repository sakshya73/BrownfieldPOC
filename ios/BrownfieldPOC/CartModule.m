#import <React/RCTBridgeModule.h>

// Cart (JS-side name) -> CartModule (Swift @objc alias).
@interface RCT_EXTERN_REMAP_MODULE(Cart, CartModule, NSObject)

// addToCart: matches Swift's `@objc func addToCart(_ productId: NSString)`.
// The leading underscore in Swift's parameter list makes the first arg unlabeled —
// so the Obj-C selector is `addToCart:` (single colon, no external label).
RCT_EXTERN_METHOD(addToCart:(NSString *)productId)

@end
