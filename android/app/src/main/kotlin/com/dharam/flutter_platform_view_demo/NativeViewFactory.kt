package com.dharam.flutter_platform_view_demo

// Flutter supplies the Context used to build the Android widgets.
import android.content.Context
// The factory uses the host engine's messenger to give each instance a channel.
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
// StandardMessageCodec decodes the creation arguments before create() is called.
import io.flutter.plugin.common.StandardMessageCodec
// The factory constructs a new PlatformView for each creation request.
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/** Connects Flutter's Android Platform View creation requests to NativeTextView. */
class NativeViewFactory(private val messenger: BinaryMessenger) :
    PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    companion object {
        // Registration and AndroidView must use the same string. The registry uses
        // it to select the factory, so a typo prevents Flutter from creating the view.
        const val VIEW_TYPE = "com.dharam.platform_view_demo/native_text_view"
    }

    // Flutter assigns viewId to identify this individual instance. The type string
    // identifies the kind of view and can be shared by multiple instances.
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        // The engine already decoded args using the factory's codec. Either safe
        // cast can return null if the map or string is absent or a different type.
        // An empty string is a valid value. Missing or invalid data starts blank.
        val initialMessage = (args as? Map<*, *>)?.get("initialMessage") as? String ?: ""
        // Each view uses the same engine messenger and a different channel name.
        // Dart constructs the identical name once it receives this view's ID.
        val channel = MethodChannel(messenger, "$VIEW_TYPE/$viewId")
        return NativeTextView(context, initialMessage, channel)
    }
}
