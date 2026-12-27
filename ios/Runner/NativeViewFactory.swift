// Flutter supplies the factory and Platform View protocols used by Runner.
import Flutter
// UIKit exposes CGRect for the view's initial position and size.
import UIKit

/// Builds a NativeTextView whenever the Flutter engine resolves this factory.
final class NativeViewFactory: NSObject, FlutterPlatformViewFactory {
  // The registrar and Dart's UiKitView use this same lookup key.
  // It also matches the Android key so Dart can reuse one view type.
  static let viewType = "com.dharam.platform_view_demo/native_text_view"

  // Share the engine's binary transport across all instances of this factory.
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  // The engine calls this after looking up the factory by view type. It gives
  // the instance a numeric ID and can pass optional creation arguments.
  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    // Flutter has already decoded the arguments using the factory's codec.
    // A conditional cast returns nil for absent or unexpected input types.
    // The fallback keeps the editor usable with a blank value in either case.
    let parameters = args as? [String: Any]
    let initialMessage = parameters?["initialMessage"] as? String ?? ""
    // Swift string interpolation appends this instance's ID to the view type.
    // Dart constructs the same name after the creation callback.
    let channel = FlutterMethodChannel(
      name: "\(Self.viewType)/\(viewId)",
      binaryMessenger: messenger
    )
    return NativeTextView(frame: frame, initialMessage: initialMessage, channel: channel)
  }

  // The engine asks the factory which codec decodes the incoming bytes.
  // The returned Objective-C-compatible codec matches Dart's StandardMessageCodec.
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
}
