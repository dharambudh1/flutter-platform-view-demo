package com.dharam.flutter_platform_view_demo

// Context supplies Android resources, display density, and widget styling.
import android.content.Context
// InputType tells the keyboard what kind of text the field accepts.
import android.text.InputType
// Log records transport failures without exposing the user's message text.
import android.util.Log
// View is the root type Flutter expects. LayoutParams describe child sizes.
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
// Android draws these widgets and handles their touch and text input.
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
// A method call contains its name and arguments. The channel carries its reply.
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
// Flutter uses this interface to obtain the root view and signal its disposal.
import io.flutter.plugin.platform.PlatformView
// Convert dp to the integer pixel values expected by Android layout parameters.
import kotlin.math.roundToInt

/**
 * Owns the Android view hierarchy for one Platform View instance.
 *
 * @param context supplies Android resources and the widget theme.
 * @param initialMessage contains the text decoded by the view factory.
 * @param channel exchanges method calls for this specific view ID.
 */
class NativeTextView(
    context: Context,
    initialMessage: String,
    private val channel: MethodChannel,
) : PlatformView {
    // Keep the editor for both the native click listener and the Dart receiver.
    private val messageField = EditText(context).apply {
        hint = "Message"
        inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE
        // Grow up to three lines. Longer input scrolls within the field.
        minLines = 1
        maxLines = 3
        // Seed the existing editable field once, while constructing the view.
        setText(initialMessage)
    }

    private val sendButton = Button(context).apply {
        text = "Send to Flutter"
        // Override the uppercase transformation used by some Android themes.
        isAllCaps = false
        // Dart enables this after it has installed its method handler.
        isEnabled = false
    }

    // A vertical LinearLayout stacks the controls in the order they are added.
    private val root = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        val padding = context.dp(16)
        setPadding(padding, padding, padding, padding)
        val instruction = TextView(context).apply {
            text = "Enter a message to send to Flutter."
        }
        addView(instruction, context.rowLayout())
        addView(messageField, context.rowLayout(topMarginDp = 8))
        addView(sendButton, context.rowLayout(topMarginDp = 8))
    }

    init {
        // Register the handler before the factory can return the view to Flutter.
        // With the default channel messenger, incoming calls run on the main thread.
        channel.setMethodCallHandler(::handleMethodCall)
        sendButton.setOnClickListener {
            // EditText exposes Editable. Convert it to a String for the wire contract.
            channel.invokeMethod("onMessageSubmitted", messageField.text.toString(), SubmissionResult)
        }
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "initialize" -> {
                if (call.arguments != null) {
                    result.error("invalid_arguments", "initialize expects no arguments.", null)
                    return
                }
                // Acknowledge Dart's readiness without changing the initial text.
                sendButton.isEnabled = true
                result.success(null)
            }
            "setMessage" -> {
                val message = call.arguments as? String
                if (message == null) {
                    result.error("invalid_arguments", "setMessage expects a String.", null)
                    return
                }
                // Change the contents of the existing editor, keeping the same view.
                messageField.setText(message)
                messageField.setSelection(message.length)
                result.success(null)
            }
            // An unrecognized method produces MissingPluginException in Dart.
            else -> result.notImplemented()
        }
    }

    // An object singleton handles acknowledgements without retaining this view.
    private object SubmissionResult : MethodChannel.Result {
        override fun success(result: Any?) = Unit

        override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
            Log.w("NativeTextView", "Dart rejected onMessageSubmitted ($errorCode).")
        }

        override fun notImplemented() {
            Log.w("NativeTextView", "Dart has no onMessageSubmitted handler.")
        }
    }

    // Return the same hierarchy so the controls and their text keep their identity.
    override fun getView(): View = root

    // The engine calls this when it disposes the Platform View. Removing both
    // callbacks prevents later delivery and breaks the messenger's reference to us.
    override fun dispose() {
        sendButton.setOnClickListener(null)
        channel.setMethodCallHandler(null)
    }

    // Layout margins and padding take pixels. Converting from density-independent
    // pixels (dp) keeps the spacing comparable across display densities.
    private fun Context.dp(value: Int): Int =
        (value * resources.displayMetrics.density).roundToInt()

    // Width follows the available slot. Height follows each control's contents.
    private fun Context.rowLayout(topMarginDp: Int = 0): LinearLayout.LayoutParams =
        LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply {
            topMargin = dp(topMarginDp)
        }
}
