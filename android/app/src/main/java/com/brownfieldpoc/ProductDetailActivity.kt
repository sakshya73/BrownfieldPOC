package com.brownfieldpoc

import android.os.Bundle
import androidx.appcompat.app.AppCompatActivity
import com.facebook.react.interfaces.fabric.ReactSurface
import com.facebook.react.modules.core.DefaultHardwareBackBtnHandler

// The brownfield seam. This Activity bridges your native app to an RN screen.
//
// NEW-ARCH (Bridgeless) HOSTING PATTERN:
//   1. Get the singleton ReactHost from MainApplication
//   2. reactHost.createSurface(activity, moduleName, initialProps) -> ReactSurface
//   3. surface.start()   (async, kicks off Fabric mount)
//   4. surface.view is a ViewGroup (actually a ReactRootView under the hood) — add it to the screen
//   5. on destroy: surface.stop() + reactHost.onHostDestroy(activity)
//
// OLD-ARCH (Bridged) hosting was different — you would do:
//   ReactRootView(this).apply { startReactApplication(reactInstanceManager, "ProductDetail", initialProps) }
// We do NOT use that here. The ReactInstanceManager API is what New Arch deprecates in favor of
// ReactHost. Knowing both names — and which goes with which arch — is the kind of detail an
// interviewer probes for.
//
// Implements DefaultHardwareBackBtnHandler so RN can hand the back button back to us
// when JS doesn't consume it.
class ProductDetailActivity : AppCompatActivity(), DefaultHardwareBackBtnHandler {

  // The single React Native surface owned by this Activity.
  // ReactSurface ~= "one window into the shared JS runtime, rendering one React tree".
  // Multiple surfaces can coexist (e.g., two RN screens at once); each maps to its own React tree.
  private lateinit var reactSurface: ReactSurface

  // CRITICAL: pull the SINGLETON ReactHost off the Application. Never construct your own.
  // Building a second ReactHost wastes ~100MB native memory and gives you two disconnected
  // module registries (your AppInfo from screen A becomes a different instance from screen B,
  // breaking any shared in-memory state).
  private val reactHost
    get() = (application as MainApplication).reactHost

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)

    // Marshal Intent extras -> Bundle. The Bundle becomes the React component's `props` at mount.
    // Anything you can put in a Bundle (String, Int, Double, Boolean, primitive arrays, nested
    // Bundles) maps to a JS prop. NO custom class instances — props must serialize.
    val initialProps = Bundle().apply {
      putString("productId", intent.getStringExtra("productId") ?: "")
      putString("userToken", intent.getStringExtra("userToken") ?: "")
    }

    // The string "ProductDetail" MUST match AppRegistry.registerComponent('ProductDetail', ...)
    // on the JS side. Single most common cause of a blank screen: a typo in this name.
    reactSurface = reactHost.createSurface(this, "ProductDetail", initialProps)
    reactSurface.start()                           // async kickoff; render happens on UI thread

    setContentView(reactSurface.view)              // .view is the ReactRootView the surface manages
  }

  // --- LIFECYCLE FORWARDING ---
  // ReactHost holds an internal "current host activity" reference so it can dispatch UI work
  // (Toasts, Dialogs, native module calls that need an Activity context). If we don't tell it
  // when this Activity goes away, it keeps the reference past Activity death — memory leak.

  override fun onPause() {
    super.onPause()
    reactHost.onHostPause(this)
  }

  override fun onResume() {
    super.onResume()
    // Second arg = the back-button handler. RN calls it when JS doesn't consume the back press.
    reactHost.onHostResume(this, this)
  }

  override fun onDestroy() {
    // Stop the surface BEFORE telling the host we're going away. This unmounts the React tree,
    // runs JS cleanup effects, and releases native references the surface holds.
    reactSurface.stop()
    reactHost.onHostDestroy(this)
    super.onDestroy()
  }

  // --- BACK BUTTON ---

  @Suppress("OVERRIDE_DEPRECATION")
  override fun onBackPressed() {
    // Give JS first chance. RN's BackHandler module can register listeners; if any returns true,
    // RN swallows the press and we never get invokeDefaultOnBackPressed below.
    reactHost.onBackPressed()
  }

  // Called by RN if its JS handlers didn't consume the back press. We fall through to the
  // standard Activity finish behavior (pops us off the back stack, returns to HomeActivity).
  override fun invokeDefaultOnBackPressed() {
    @Suppress("DEPRECATION")
    super.onBackPressed()
  }
}
