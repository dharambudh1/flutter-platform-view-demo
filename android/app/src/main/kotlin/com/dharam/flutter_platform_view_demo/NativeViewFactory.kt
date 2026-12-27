package com.dharam.flutter_platform_view_demo

// Flutter supplies the Context used to build the Android widgets.
import android.content.Context
// StandardMessageCodec decodes the creation arguments before create() is called.
import io.flutter.plugin.common.StandardMessageCodec
// The factory constructs a new PlatformView for each creation request.
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/** Connects Flutter's Android Platform View creation requests to NativeTextView. */
class NativeViewFactory : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    companion object {
        // Registration and AndroidView must use the same string. The registry uses
        // it to select the factory, so a typo prevents Flutter from creating the view.
        const val VIEW_TYPE = "com.dharam.platform_view_demo/native_text_view"
    }

    // Flutter assigns viewId to identify this individual instance. The type string
    // identifies the kind of view and can be shared by multiple instances.
    // args is the decoded creation data, or null when Dart supplies none.
    // This milestone only constructs the UI. Later phases read args and use viewId
    // to give the instance its own communication channel.
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        NativeTextView(context)
}
