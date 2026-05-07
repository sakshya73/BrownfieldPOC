import UIKit
import React
import React_RCTAppDelegate

// The brownfield seam on iOS. This UIViewController bridges your native nav stack to an RN screen.
//
// NEW-ARCH (Bridgeless) HOSTING PATTERN ON iOS:
//   1. Get the shared RCTReactNativeFactory from the AppDelegate (singleton, holds the runtime)
//   2. factory.rootViewFactory.view(withModuleName: "ProductDetail", initialProperties: [...])
//      -> returns a UIView wrapping an RCTRootView. The factory under the hood is using RCTHost
//      (Bridgeless) to mount a Fabric surface.
//   3. Add the view as a subview of self.view, pinned to bounds.
//
// OLD-ARCH (Bridged) hosting was different — you would do:
//   let bridge = (UIApplication.shared.delegate as! AppDelegate).bridge
//   let rootView = RCTRootView(bridge: bridge, moduleName: "ProductDetail",
//                              initialProperties: [...])
// The RCTBridge type still exists but the Bridgeless path is what New Arch uses.
//
// LIFECYCLE NOTE: unlike Android, iOS RN does NOT require explicit lifecycle forwarding.
// The RCTRootView listens to UIApplicationDidBecomeActive / WillResignActive notifications
// itself. We just have to NOT retain the view past the VC's life — it's released when the VC
// deinits, which happens when the nav controller pops us.
class ProductDetailViewController: UIViewController {

  private let productId: String
  private let userToken: String

  init(productId: String, userToken: String) {
    self.productId = productId
    self.userToken = userToken
    super.init(nibName: nil, bundle: nil)
    title = "Product Detail"
  }

  required init?(coder: NSCoder) {
    fatalError("Not used — this VC is created programmatically by HomeViewController.")
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground

    // Pull the shared factory off the AppDelegate. This is the iOS analogue of
    // (application as MainApplication).reactHost on Android. There is exactly ONE per process —
    // creating a second factory would mean two RCTHosts, two Hermes runtimes, two module
    // registries. Same lecture as Android: don't.
    guard let appDelegate = UIApplication.shared.delegate as? AppDelegate,
          let factory = appDelegate.reactNativeFactory else {
      assertionFailure("RN factory not available — AppDelegate didn't set it up")
      return
    }

    // The string "ProductDetail" MUST match AppRegistry.registerComponent('ProductDetail', ...)
    // on the JS side. Single most common cause of a blank screen.
    //
    // initialProperties is an [AnyHashable: Any] dictionary that becomes the React component's
    // props at mount. Dictionaries can hold String/Number/Bool/Array/Dictionary — no custom
    // class instances (the marshaller uses NSJSONSerialization-compatible types under the hood).
    let rnView = factory.rootViewFactory.view(
      withModuleName: "ProductDetail",
      initialProperties: [
        "productId": productId,
        "userToken": userToken,
      ],
      launchOptions: nil
    )

    rnView.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(rnView)
    NSLayoutConstraint.activate([
      rnView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
      rnView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      rnView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      rnView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
    ])
  }
}
