// Flutter supplies the factory and Platform View protocols used by Runner.
import Flutter
// UIKit exposes CGRect for the view's initial position and size.
import UIKit

/// Builds a NativeTextView whenever the Flutter engine resolves this factory.
final class NativeViewFactory: NSObject, FlutterPlatformViewFactory {
  // The registrar and Dart's UiKitView use this same lookup key.
  // It also matches the Android key so Dart can reuse one view type.
  static let viewType = "com.dharam.platform_view_demo/native_text_view"

  // The engine calls this after looking up the factory by view type. It gives
  // the instance a numeric ID and can pass optional creation arguments.
  // For now, only the initial frame determines how the view is constructed.
  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    NativeTextView(frame: frame)
  }
}
