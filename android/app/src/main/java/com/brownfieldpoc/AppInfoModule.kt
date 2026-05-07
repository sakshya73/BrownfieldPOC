package com.brownfieldpoc

import com.brownfieldpoc.spec.NativeAppInfoSpec
import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.annotations.ReactModule

// @ReactModule.name MUST match the string passed to TurboModuleRegistry.getEnforcing<Spec>('AppInfo')
// in JS. Codegen uses this annotation to wire the module into the registry. A mismatch produces
// the classic "Module 'AppInfo' is not registered" error at JS load time.
@ReactModule(name = AppInfoModule.NAME)
class AppInfoModule(reactContext: ReactApplicationContext) : NativeAppInfoSpec(reactContext) {

  // Required override — the runtime's lookup table uses this string.
  override fun getName(): String = NAME

  // Async method. The generated spec gives us a `Promise` parameter; we resolve/reject from native.
  // We could make this sync too, but doing one of each illustrates both call shapes.
  override fun getAppVersion(promise: Promise) {
    try {
      val ctx = reactApplicationContext
      val info = ctx.packageManager.getPackageInfo(ctx.packageName, 0)
      // versionName is nullable in the platform API; fall back to "unknown" rather than throwing.
      promise.resolve(info.versionName ?: "unknown")
    } catch (e: Exception) {
      // Reject with a code + message — JS side gets a rejected Promise it can .catch() on.
      promise.reject("E_APP_VERSION", e)
    }
  }

  // SYNCHRONOUS — JSI lets us return a value straight back to JS, no bridge round-trip.
  // The Old Arch could not do this for non-trivial methods. If the interviewer asks
  // "what's the difference between TurboModules and NativeModules" — this is the headline answer.
  override fun getThemeColor(): String = "#3F51B5"

  companion object {
    const val NAME = "AppInfo"
  }
}
