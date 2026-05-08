import Foundation
import React
import UIKit

@objc(NavModule)
class NavModule: NSObject {

  @objc static func requiresMainQueueSetup() -> Bool { return false }

  @objc func dismiss() {
    // popViewController must run on main. TurboModule methods can arrive off-main.
    DispatchQueue.main.async {
      // Walk: keyWindow -> rootViewController (our UINavigationController) -> popViewController.
      // Robust to having modals presented on top: if the topmost VC is a modal we dismiss it
      // instead of popping the nav stack underneath it. In our POC we never present modally,
      // so this is mostly defensive — but it's the right shape for a production Nav module.
      guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let window = scene.windows.first(where: { $0.isKeyWindow }),
            let root = window.rootViewController else { return }

      // Climb to the topmost presented VC (modals stacked on top of the nav).
      var top: UIViewController = root
      while let presented = top.presentedViewController { top = presented }

      // Case 1: a modal is on top — dismiss the modal.
      if top !== root {
        top.dismiss(animated: true)
        return
      }
      // Case 2: a UINavigationController is the root — pop the top VC off its stack.
      if let nav = root as? UINavigationController {
        nav.popViewController(animated: true)
      }
      // (If the rootVC is neither a modal stack nor a nav controller, we silently no-op.
      //  In a real app you'd add logging or a different fallback.)
    }
  }
}
