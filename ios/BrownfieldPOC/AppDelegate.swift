import UIKit
import React
import React_RCTAppDelegate
import ReactAppDependencyProvider

// In a greenfield RN app, AppDelegate just calls factory.startReactNative(moduleName:in:)
// which sets up an RN-mounted UIViewController as the window's rootViewController.
//
// In brownfield, we still construct the RN factory (we need its runtime ready for the secondary
// screen to mount surfaces against), but we OVERRIDE the rootViewController to be a
// UINavigationController whose root is HomeViewController — pure native at app launch.
@main
class AppDelegate: UIResponder, UIApplicationDelegate {
  var window: UIWindow?

  // Public so ProductDetailViewController can pull the factory off us.
  // The factory owns the RCTHost (the Bridgeless equivalent of RCTBridge), which owns Hermes,
  // the TurboModule registry, the Fabric scheduler — all the heavy stuff. Exactly one per app.
  var reactNativeDelegate: ReactNativeDelegate?
  var reactNativeFactory: RCTReactNativeFactory?

  func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {

    // Build the RN factory + its delegate. RCTAppDependencyProvider is what wires up codegen
    // outputs (TurboModule providers, Fabric component providers) into the runtime.
    let delegate = ReactNativeDelegate()
    let factory = RCTReactNativeFactory(delegate: delegate)
    delegate.dependencyProvider = RCTAppDependencyProvider()
    reactNativeDelegate = delegate
    reactNativeFactory = factory

    window = UIWindow(frame: UIScreen.main.bounds)

    // BROWNFIELD-SPECIFIC PART: the rootViewController is OUR navigation stack rooted at
    // HomeViewController, NOT an RN-mounted module screen. The greenfield call would be:
    //   factory.startReactNative(withModuleName: "BrownfieldPOC", in: window, ...)
    // which we deliberately replace with the lines below.
    let nav = UINavigationController(rootViewController: HomeViewController())
    window?.rootViewController = nav
    window?.makeKeyAndVisible()

    return true
  }
}

// RCTDefaultReactNativeFactoryDelegate provides the JS bundle URL.
// In DEBUG: Metro at localhost:8081 (the simulator can hit localhost directly, unlike Android
// which needs 10.0.2.2 because the emulator runs in its own VM with a separate network stack).
// In RELEASE: a baked-in main.jsbundle compiled at archive time.
class ReactNativeDelegate: RCTDefaultReactNativeFactoryDelegate {
  override func sourceURL(for bridge: RCTBridge) -> URL? {
    self.bundleURL()
  }

  override func bundleURL() -> URL? {
#if DEBUG
    RCTBundleURLProvider.sharedSettings().jsBundleURL(forBundleRoot: "index")
#else
    Bundle.main.url(forResource: "main", withExtension: "jsbundle")
#endif
  }
}
