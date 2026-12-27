package com.dharam.flutter_platform_view_demo

// Context supplies Android resources, display density, and widget styling.
import android.content.Context
// InputType tells the keyboard what kind of text the field accepts.
import android.text.InputType
// View is the root type Flutter expects. LayoutParams describe child sizes.
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
// Android draws these widgets and handles their touch and text input.
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
// Flutter uses this interface to obtain the root view and signal its disposal.
import io.flutter.plugin.platform.PlatformView
import kotlin.math.roundToInt

/**
 * Owns the Android view hierarchy for one Platform View instance.
 *
 * @param context supplies Android resources and the widget theme.
 * @param initialMessage contains the text decoded by the view factory.
 */
class NativeTextView(context: Context, initialMessage: String) : PlatformView {
    // A vertical LinearLayout stacks its children in the order they are added.
    // Every child uses the Context supplied by the engine through NativeViewFactory.
    private val root = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        val padding = context.dp(16)
        setPadding(padding, padding, padding, padding)

        val instruction = TextView(context).apply {
            text = "Enter a message to send to Flutter."
        }
        addView(instruction, context.rowLayout())

        // EditText owns the native text, selection, and keyboard connection.
        val messageField = EditText(context).apply {
            hint = "Message"
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE
            // Grow up to three lines. Longer input scrolls within the field.
            minLines = 1
            maxLines = 3
            // Seed the existing editable field once, while constructing the view.
            setText(initialMessage)
        }
        addView(messageField, context.rowLayout(topMarginDp = 8))

        val sendButton = Button(context).apply {
            text = "Send to Flutter"
            // Override the uppercase transformation used by some Android themes.
            isAllCaps = false
            // Enable sending when a runtime channel can deliver the message to Dart.
            isEnabled = false
        }
        addView(sendButton, context.rowLayout(topMarginDp = 8))
    }

    // Return the same hierarchy so the controls and their text keep their identity.
    override fun getView(): View = root

    // PlatformView requires this hook. The communication phase will use it to
    // release the native click listener and messenger handler.
    override fun dispose() = Unit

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
