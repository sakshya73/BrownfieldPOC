package com.brownfieldpoc

import com.facebook.react.BaseReactPackage
import com.facebook.react.bridge.NativeModule
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.model.ReactModuleInfo
import com.facebook.react.module.model.ReactModuleInfoProvider

// A ReactPackage is the registry that tells the runtime which native modules exist.
// BaseReactPackage is the modern replacement for the now-deprecated TurboReactPackage.
//
// Two responsibilities:
//   1. getReactModuleInfoProvider — *metadata* for each module (name, class, isTurboModule, etc.).
//      The runtime uses this to know what's available WITHOUT instantiating modules eagerly.
//   2. getModule(name, ctx)       — *factory* for each module. Called lazily, on first JS access.
//
// Lazy instantiation is one reason BaseReactPackage exists: in a brownfield app you may have
// dozens of modules but only a few hot paths. We don't pay construction cost for unused ones.
class AppPackage : BaseReactPackage() {

  override fun getModule(name: String, reactContext: ReactApplicationContext): NativeModule? =
    when (name) {
      AppInfoModule.NAME -> AppInfoModule(reactContext)
      CartModule.NAME -> CartModule(reactContext)
      NavModule.NAME -> NavModule(reactContext)
      // Returning null for unknown names is the documented signal: "this package doesn't own that module".
      // The runtime keeps asking other packages until someone owns it.
      else -> null
    }

  override fun getReactModuleInfoProvider(): ReactModuleInfoProvider = ReactModuleInfoProvider {
    mapOf(
      AppInfoModule.NAME to ReactModuleInfo(
        AppInfoModule.NAME,                       // name JS uses
        AppInfoModule::class.java.name,           // FQ class name (for stack traces / debugging)
        false,                                    // canOverrideExistingModule
        false,                                    // needsEagerInit — we want lazy
        false,                                    // isCxxModule — we're Kotlin, not C++
        true,                                     // isTurboModule — yes, codegen-backed
      ),
      CartModule.NAME to ReactModuleInfo(
        CartModule.NAME,
        CartModule::class.java.name,
        false,
        false,
        false,
        true,
      ),
      NavModule.NAME to ReactModuleInfo(
        NavModule.NAME,
        NavModule::class.java.name,
        false,
        false,
        false,
        true,
      ),
    )
  }
}
