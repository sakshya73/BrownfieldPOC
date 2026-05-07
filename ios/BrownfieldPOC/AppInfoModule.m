// ObjC bridging file for AppInfoModule.swift.
//
// RCT_EXTERN_REMAP_MODULE(js_name, objc_class_name, super_class):
//   - js_name = "AppInfo": what JS uses (TurboModuleRegistry.getEnforcing<Spec>('AppInfo'))
//   - objc_class_name = AppInfoModule: the actual ObjC class symbol — must match the Swift
//     @objc(AppInfoModule) alias.
// Using plain RCT_EXTERN_MODULE(AppInfo, NSObject) would expect an ObjC class literally named
// "AppInfo", which our Swift class is not (it's "AppInfoModule"), causing
// "Undefined symbols: _OBJC_CLASS_$_AppInfo" at link time.

#import <React/RCTBridgeModule.h>

@interface RCT_EXTERN_REMAP_MODULE(AppInfo, AppInfoModule, NSObject)

RCT_EXTERN_METHOD(getAppVersion:(RCTPromiseResolveBlock)resolve
                  reject:(RCTPromiseRejectBlock)reject)

// Sync method exposed via the dedicated macro. RN uses this to wire the method through JSI
// for synchronous dispatch (rather than async via the queue).
RCT_EXTERN__BLOCKING_SYNCHRONOUS_METHOD(getThemeColor)

@end
