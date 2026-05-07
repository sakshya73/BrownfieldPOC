import UIKit

// Pure-native ViewController. Zero React Native involvement.
// In a real brownfield app this is a pre-existing screen — built years before RN was added.
// The point: app launch costs ZERO RN startup time. The bridge / Hermes don't load until the
// user navigates into a screen that hosts an RN surface (ProductDetailViewController).
class HomeViewController: UIViewController {

  override func viewDidLoad() {
    super.viewDidLoad()
    title = "Home"
    view.backgroundColor = .systemBackground

    // Programmatic Auto Layout — no Storyboard. Keeps the file self-contained and the navigation
    // wiring obvious. Storyboards are fine in production but they hide the constraints from grep.

    let titleLabel = UILabel()
    titleLabel.text = "Native Home Screen (Swift)"
    titleLabel.font = .systemFont(ofSize: 22, weight: .semibold)
    titleLabel.textAlignment = .center

    let subtitleLabel = UILabel()
    subtitleLabel.text = "This screen is 100% native. Tap below to push a screen that hosts a React Native surface."
    subtitleLabel.font = .systemFont(ofSize: 14)
    subtitleLabel.textColor = .secondaryLabel
    subtitleLabel.numberOfLines = 0
    subtitleLabel.textAlignment = .center

    let button = UIButton(type: .system)
    button.setTitle("View Product (Opens RN)", for: .normal)
    button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
    button.backgroundColor = UIColor(red: 0x3F/255, green: 0x51/255, blue: 0xB5/255, alpha: 1)
    button.setTitleColor(.white, for: .normal)
    button.layer.cornerRadius = 6
    button.contentEdgeInsets = UIEdgeInsets(top: 12, left: 18, bottom: 12, right: 18)
    button.addTarget(self, action: #selector(didTapView), for: .touchUpInside)

    let stack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel, button])
    stack.axis = .vertical
    stack.alignment = .center
    stack.spacing = 16
    stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
      stack.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
      stack.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24),
    ])
  }

  @objc private func didTapView() {
    // Push the brownfield screen onto the nav stack with hardcoded demo data.
    // In a real app these would come from your domain layer (a tapped product, a deep link, etc.).
    let vc = ProductDetailViewController(
      productId: "SKU-12345",
      userToken: "abc-123-token"
    )
    navigationController?.pushViewController(vc, animated: true)
  }
}
