import type { TurboModule } from 'react-native';
import { TurboModuleRegistry } from 'react-native';

// TurboModule spec — the JS-side source of truth.
// Codegen reads this file and generates:
//   Android: an abstract Kotlin class NativeAppInfoSpec (in the package set by codegenConfig.android.javaPackageName)
//   iOS:     a C++ protocol NativeAppInfoSpec via ObjC++ headers
// Our native impls EXTEND those generated specs, so the JS↔native shape can never drift.
export interface Spec extends TurboModule {
  // Async — returns Promise<string>. Codegen emits `getAppVersion(promise: Promise)` on Kotlin
  // and `RCTPromiseResolveBlock/RCTPromiseRejectBlock` pair on iOS.
  getAppVersion(): Promise<string>;

  // SYNCHRONOUS call — JSI lets native return a value directly to JS without going through the
  // legacy bridge (no JSON serialization, no async wrapper). This is one of the headline wins
  // of TurboModules over Old-Arch NativeModules (which were async-only).
  getThemeColor(): string;
}

// `getEnforcing<T>(name)` — name MUST match the native `getName()` registration.
// Throws at JS module-load time if no native module of that name is registered, instead of
// silently returning a no-op proxy. In Old Arch, a typo here just produced runtime undefineds.
export default TurboModuleRegistry.getEnforcing<Spec>('AppInfo');
