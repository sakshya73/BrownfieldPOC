package com.brownfieldpoc

import android.app.Application
import com.facebook.react.PackageList
import com.facebook.react.ReactApplication
import com.facebook.react.ReactHost
import com.facebook.react.ReactNativeApplicationEntryPoint.loadReactNative
import com.facebook.react.defaults.DefaultReactHost.getDefaultReactHost

class MainApplication : Application(), ReactApplication {

  override val reactHost: ReactHost by lazy {
    getDefaultReactHost(
      context = applicationContext,
      packageList =
        PackageList(this).packages.apply {
          // PackageList(this).packages is auto-generated from autolinked npm libraries.
          // Our in-app TurboModules (AppInfo, Cart) are NOT an npm library, so we add them
          // manually here. Do NOT replace the autolinked list — RN core ships some required
          // packages through the same mechanism and removing them breaks built-in components.
          add(AppPackage())
        },
    )
  }

  override fun onCreate() {
    super.onCreate()
    loadReactNative(this)
  }
}
