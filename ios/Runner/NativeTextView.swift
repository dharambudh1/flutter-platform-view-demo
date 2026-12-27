// Flutter supplies the protocol used by the iOS Platform View embedding.
import Flutter
// UIKit supplies the real iOS views, text input, and Auto Layout constraints.
import UIKit

/// Owns the UIKit view hierarchy for one Platform View instance.
/// NSObject supplies the Objective-C runtime identity required by the Flutter protocol.
final class NativeTextView: NSObject, FlutterPlatformView {
  // Keep one root so the embedded controls retain their identity and contents.
  private let rootView: UIView

  /// Creates the root from the factory's rectangle and seeds the native text field.
  init(frame: CGRect, initialMessage: String) {
    // A CGRect holds a position and size. The initial frame may be zero;
    // Flutter supplies the actual bounds when it lays out the Platform View.
    rootView = UIView(frame: frame)
    super.init()

    let instruction = UILabel()
    instruction.text = "Enter a message to send to Flutter."
    instruction.numberOfLines = 0
    instruction.font = UIFont.preferredFont(forTextStyle: .body)
    // Let the label follow the user's preferred system text size.
    instruction.adjustsFontForContentSizeCategory = true

    // UITextField is UIKit's standard single-line, editable text control.
    let messageField = UITextField()
    messageField.placeholder = "Message"
    messageField.accessibilityLabel = "Native message"
    messageField.borderStyle = .roundedRect
    messageField.font = UIFont.preferredFont(forTextStyle: .body)
    messageField.adjustsFontForContentSizeCategory = true
    // Apply the initial value once, while constructing the editable control.
    messageField.text = initialMessage

    let sendButton = UIButton(type: .system)
    sendButton.setTitle("Send to Flutter", for: .normal)
    // The native channel will enable this when Dart can receive a submission.
    sendButton.isEnabled = false

    // The stack measures its children and arranges them vertically in order.
    let stack = UIStackView(arrangedSubviews: [instruction, messageField, sendButton])
    stack.axis = .vertical
    stack.spacing = 8
    // Let explicit constraints position the stack inside Flutter's view bounds.
    stack.translatesAutoresizingMaskIntoConstraints = false
    rootView.addSubview(stack)

    // Pin the stack to the top and sides. The flexible bottom lets the controls
    // keep their natural heights while leaving any additional space underneath.
    rootView.layoutMargins = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
    let margins = rootView.layoutMarginsGuide
    NSLayoutConstraint.activate([
      stack.topAnchor.constraint(equalTo: margins.topAnchor),
      stack.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
      stack.bottomAnchor.constraint(lessThanOrEqualTo: margins.bottomAnchor),
      // UIKit measures these minimum touch targets in points.
      messageField.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
      sendButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
    ])
  }

  // Flutter calls the protocol method to obtain the actual UIView to embed.
  func view() -> UIView {
    rootView
  }
}
