import Foundation
import React

// @objc(AppInfoModule) — exposes this Swift class to the ObjC runtime under the name "AppInfoModule".
// The .m bridging file (AppInfoModule.m) re-exports it as the RN module named "AppInfoModule",
// and JS resolves the module by the name passed to TurboModuleRegistry.getEnforcing<Spec>('AppInfo').
//
// IMPORTANT NAMING:
//   Swift class name (Obj-C alias) -> "AppInfoModule"
//   The RN module name as declared in .m's RCT_EXTERN_MODULE -> "AppInfo"
//   JS lookup string -> "AppInfo"
// The Obj-C alias and RN module name DO NOT have to match each other; only the RN module name
// must match the JS lookup string. Confusing but standard.
@objc(AppInfoModule)
class AppInfoModule: NSObject {

  // requiresMainQueueSetup tells RN whether construction must happen on the main thread.
  // We don't touch UI in init, so false is correct (cheaper — RN can set us up off-main).
  // Modules that subclass RCTViewManager or read UIApplication state in init MUST return true.
  @objc static func requiresMainQueueSetup() -> Bool { return false }

  // Async, Promise-based. Codegen-generated NativeAppInfoSpec.h declares this as
  //   - (void)getAppVersion:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject;
  // The Swift signature here matches via @objc selector mangling.
  @objc func getAppVersion(_ resolve: @escaping RCTPromiseResolveBlock,
                           reject: @escaping RCTPromiseRejectBlock) {
    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    resolve(version ?? "unknown")
  }

  // SYNC — direct return. JSI passes this back to JS without crossing a thread boundary.
  // Old-arch NativeModules on iOS could declare RCT_EXPORT_BLOCKING_SYNCHRONOUS_METHOD but
  // it was discouraged because it stalled the JS thread. With TurboModules / JSI this is the
  // intended pattern for cheap reads (constants, theme, capability flags, etc.).
  @objc func getThemeColor() -> String { return "#3F51B5" }
}
