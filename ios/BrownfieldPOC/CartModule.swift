import Foundation
import React
import UIKit

@objc(CartModule)
class CartModule: NSObject {

  @objc static func requiresMainQueueSetup() -> Bool {
    // We touch UIApplication.shared.connectedScenes -> rootViewController in addToCart.
    // Returning true would force construction on main; here we only need main when METHODS run,
    // which we explicitly hop to via DispatchQueue.main.async. So false at init time is fine.
    return false
  }

  @objc func addToCart(_ productId: NSString) {
    // 1) NSLog — visible in Xcode console / Console.app, equivalent to Logcat on Android.
    NSLog("[CartModule] addToCart called from JS with productId=%@", productId)

    // 2) Native UI feedback. UIAlertController MUST be presented from the main thread.
    // RN may call this method from a background queue (TurboModule methods can be invoked from
    // the JS thread), so we explicitly hop to main. Forgetting this is a classic crash
    // ("UIView.layout must be used from main thread only") that will fail erratically.
    DispatchQueue.main.async {
      let alert = UIAlertController(
        title: "Cart",
        message: "Added \(productId) to cart",
        preferredStyle: .alert
      )
      alert.addAction(UIAlertAction(title: "OK", style: .default))

      // Find the topmost view controller to present from. In a brownfield app with a
      // UINavigationController, walking up from the rootViewController is the simplest
      // correct path. In production you'd factor this into a shared helper.
      guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let window = scene.windows.first(where: { $0.isKeyWindow }),
            var top = window.rootViewController else { return }
      while let presented = top.presentedViewController { top = presented }
      top.present(alert, animated: true)
    }
  }
}
