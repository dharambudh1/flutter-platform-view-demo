package com.dharam.flutter_platform_view_demo

// FlutterActivity is the template host for Dart execution and Flutter rendering.
import io.flutter.embedding.android.FlutterActivity
// FlutterEngine owns services for this Flutter instance, including platform views.
import io.flutter.embedding.engine.FlutterEngine

/** Registers native view types on the engine used by this Flutter activity. */
class MainActivity : FlutterActivity() {
    // The embedding calls this hook when it configures the activity's engine.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        // Keep the standard FlutterActivity setup, including plugin registration.
        super.configureFlutterEngine(flutterEngine)

        // The platform views controller handles native view requests from Flutter.
        // Its registry maps a type string to the factory that can create that view.
        val registry = flutterEngine.platformViewsController.registry
        // DartExecutor runs the app's Dart code. Its BinaryMessenger carries
        // encoded messages between Dart and the Android embedding on this engine.
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val factory = NativeViewFactory(messenger)
        // The registry returns false if this type already has a factory. Fail at
        // startup on a duplicate so the engine cannot silently use a different one.
        check(registry.registerViewFactory(NativeViewFactory.VIEW_TYPE, factory)) {
            "Platform View type already registered: ${NativeViewFactory.VIEW_TYPE}"
        }
    }
}
