// Flutter supplies the app delegate, implicit-engine hook, and registrar APIs.
import Flutter
// UIKit supplies application launch types and callbacks.
import UIKit

// @main makes this the application entry point. @objc exposes the delegate
// class to the Objective-C runtime used by UIKit and Flutter's embedding.
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  // Keep the template's launch path so FlutterAppDelegate can initialize UIKit
  // and Flutter integration for the standard Runner application.
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // Flutter calls this once the implicit engine is ready to register plugins
  // for Runner's UIScene lifecycle. The bridge refers to that existing engine.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // A registrar is the registration interface for this engine. The plugin
    // key identifies the registrar and the view type identifies the factory.
    // Swift's guard let unwraps the optional registrar before using it.
    guard let registrar = engineBridge.pluginRegistry.registrar(
      forPlugin: "com.dharam.platform_view_demo.native_view_factory"
    ) else {
      preconditionFailure("Runner could not obtain the native view registrar.")
    }

    // Registration records the factory. The engine calls create only when
    // Dart requests a view with this exact type string.
    // The registrar's messenger exchanges encoded data with Dart on this engine.
    let factory = NativeViewFactory(messenger: registrar.messenger())
    registrar.register(factory, withId: NativeViewFactory.viewType)
  }
}
