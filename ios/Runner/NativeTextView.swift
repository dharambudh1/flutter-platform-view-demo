// Flutter supplies the protocol used by the iOS Platform View embedding.
import Flutter
// UIKit supplies the real iOS views, text input, and Auto Layout constraints.
import UIKit

/// Owns the UIKit view hierarchy for one Platform View instance.
/// NSObject supplies the Objective-C runtime identity required by the Flutter protocol.
final class NativeTextView: NSObject, FlutterPlatformView {
  // Keep one root so the embedded controls retain their identity and contents.
  private let rootView: UIView
  // Keep the controls that callbacks update and the channel specific to this view.
  private let messageField = UITextField()
  private let sendButton = UIButton(type: .system)
  private let channel: FlutterMethodChannel

  /// Creates the root, seeds the editor, and registers the per-view method handler.
  init(frame: CGRect, initialMessage: String, channel: FlutterMethodChannel) {
    // A CGRect holds a position and size. The initial frame may be zero;
    // Flutter supplies the actual bounds when it lays out the Platform View.
    rootView = UIView(frame: frame)
    self.channel = channel
    super.init()

    let instruction = UILabel()
    instruction.text = "Enter a message to send to Flutter."
    instruction.numberOfLines = 0
    instruction.font = UIFont.preferredFont(forTextStyle: .body)
    // Let the label follow the user's preferred system text size.
    instruction.adjustsFontForContentSizeCategory = true

    // UITextField is UIKit's standard single-line, editable text control.
    messageField.placeholder = "Message"
    messageField.accessibilityLabel = "Native message"
    messageField.borderStyle = .roundedRect
    messageField.font = UIFont.preferredFont(forTextStyle: .body)
    messageField.adjustsFontForContentSizeCategory = true
    // Apply the initial value once, while constructing the editable control.
    messageField.text = initialMessage

    sendButton.setTitle("Send to Flutter", for: .normal)
    // Start disabled until Dart confirms that its receiver is listening.
    sendButton.isEnabled = false
    // UIKit's target-action mechanism calls the selector on a completed tap.
    // UIControl keeps a non-owning reference to the selector's target.
    sendButton.addTarget(self, action: #selector(submitMessage), for: .touchUpInside)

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

    // Register before the factory returns. The default iOS channel runs this
    // handler on the main thread so it can edit UIKit controls directly.
    // Capture self weakly because the messenger retains the handler closure.
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterError(code: "view_unavailable", message: nil, details: nil))
        return
      }
      self.handleMethodCall(call, result: result)
    }
  }

  private func handleMethodCall(_ call: FlutterMethodCall, result: FlutterResult) {
    switch call.method {
    case "initialize":
      guard call.arguments == nil else {
        result(FlutterError(code: "invalid_arguments", message: "initialize expects no arguments.", details: nil))
        return
      }
      // Acknowledge readiness while preserving the text set by creationParams.
      sendButton.isEnabled = true
      result(nil)
    case "setMessage":
      guard let message = call.arguments as? String else {
        result(FlutterError(code: "invalid_arguments", message: "setMessage expects a String.", details: nil))
        return
      }
      // Replace the text in the existing editor and place its caret at the end.
      messageField.text = message
      let end = messageField.endOfDocument
      messageField.selectedTextRange = messageField.textRange(from: end, to: end)
      result(nil)
    default:
      // Flutter maps this sentinel to an unimplemented method reply.
      result(FlutterMethodNotImplemented)
    }
  }

  // @objc exposes this Swift method to UIKit's selector-based target-action API.
  @objc private func submitMessage() {
    // UITextField.text is optional. Treat nil as an empty message.
    channel.invokeMethod("onMessageSubmitted", arguments: messageField.text ?? "") { reply in
      // This callback captures no view. Log failure codes without logging input.
      if let error = reply as? FlutterError {
        NSLog("NativeTextView: Dart rejected onMessageSubmitted (%@).", error.code)
      } else if (reply as AnyObject?) === FlutterMethodNotImplemented {
        NSLog("NativeTextView: Dart has no onMessageSubmitted handler.")
      }
    }
  }

  // ARC runs deinit when Flutter and any other owners release this instance.
  // Removing the receiver stops delivery through the old view's channel name.
  deinit {
    channel.setMethodCallHandler(nil)
  }

  // Flutter calls the protocol method to obtain the actual UIView to embed.
  func view() -> UIView {
    rootView
  }
}
