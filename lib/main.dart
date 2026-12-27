// Services supplies MethodChannel and the exceptions returned across it.
import 'package:flutter/services.dart';
// The Flutter template's Material package supplies app, layout, and input widgets.
import 'package:material_ui/material_ui.dart';

// This section embeds a native view when the current platform supports it.
import 'native_platform_view.dart';

// Dart starts here. runApp attaches the root widget to Flutter's widget tree.
void main() {
  runApp(const MainApp());
}

// The app configuration is fixed, so the root widget needs no mutable state.
class MainApp extends StatelessWidget {
  // Forward the optional key so Flutter can identify this widget in the tree.
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    // MaterialApp provides the Material defaults and opens the single screen.
    return const MaterialApp(
      title: 'Platform Views Demo',
      home: MessageScreen(),
    );
  }
}

// One screen owns the editable Flutter message for as long as it is mounted.
class MessageScreen extends StatefulWidget {
  const MessageScreen({super.key});

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  // Store the controller on State so a rebuild preserves text and selection.
  // The same controller will let the native message handler replace the text.
  final _messageController = TextEditingController();

  // Each native view gets its own channel, even if views share a factory type.
  MethodChannel? _nativeChannel;
  // Readiness controls the Flutter button and follows the native acknowledgement.
  bool _nativeReady = false;

  Future<void> _connectNativeView(int viewId) async {
    // A late creation callback must not register a handler after disposal.
    if (!mounted) return;
    final channel = MethodChannel('${NativePlatformView.viewType}/$viewId');
    if (_nativeChannel?.name == channel.name) return;

    // If the view is replaced, disconnect the old handler before using its ID.
    _nativeChannel?.setMethodCallHandler(null);
    _nativeChannel = channel;
    if (_nativeReady) setState(() => _nativeReady = false);

    // Register Dart's receiver first. The native button can send immediately
    // after initialize, so this ordering avoids losing the first submission.
    channel.setMethodCallHandler(
      (call) => _receiveNativeMessage(channel, call),
    );
    final ready = await _invokeNative(channel, 'initialize');
    if (ready && mounted && identical(_nativeChannel, channel)) {
      // Rebuild the button while the AndroidView remains in the same tree slot.
      setState(() => _nativeReady = true);
    }
  }

  Future<void> _receiveNativeMessage(
    MethodChannel channel,
    MethodCall call,
  ) async {
    // MissingPluginException tells the caller the requested method is unknown.
    if (call.method != 'onMessageSubmitted') {
      throw MissingPluginException(call.method);
    }
    if (!mounted || !identical(_nativeChannel, channel)) {
      throw PlatformException(code: 'view_unavailable');
    }
    final message = call.arguments;
    if (message is! String) {
      throw PlatformException(
        code: 'invalid_arguments',
        message: 'onMessageSubmitted expects a String.',
      );
    }

    // Assign the whole editing value to replace text and clear any old
    // composing range. Place the caret after the received text.
    _messageController.value = TextEditingValue(
      text: message,
      selection: TextSelection.collapsed(offset: message.length),
    );
  }

  Future<void> _sendToNative() async {
    final channel = _nativeChannel;
    if (channel == null || !_nativeReady) return;
    // Read the field at the moment of the tap, including empty strings.
    await _invokeNative(channel, 'setMessage', _messageController.text);
  }

  // invokeMethod returns a Future that completes when the native handler replies.
  // Both Android methods acknowledge success with null.
  Future<bool> _invokeNative(
    MethodChannel channel,
    String method, [
    String? message,
  ]) async {
    try {
      await channel.invokeMethod<void>(method, message);
      return true;
    } on PlatformException catch (error) {
      _showChannelError(channel, error.message ?? error.code);
    } on MissingPluginException {
      _showChannelError(channel, 'The native message handler is unavailable.');
    }
    return false;
  }

  void _showChannelError(MethodChannel channel, String message) {
    // An asynchronous error from a previous view must not update this screen.
    if (!mounted || !identical(_nativeChannel, channel)) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    // Unregister the handler before releasing the controller it updates.
    _nativeChannel?.setMethodCallHandler(null);
    _nativeChannel = null;
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Platform Views Demo')),
      // Scaffold resizes its body for the keyboard by default. The scroll view
      // lets the user reach controls when that leaves less vertical space.
      body: SafeArea(
        child: SingleChildScrollView(
          // Padding is measured in Flutter logical pixels across screen densities.
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The heading separates the Flutter controls from the native section.
              Text(
                'Flutter UI',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text('Enter a message to send to Native.'),
              const SizedBox(height: 12),
              TextField(
                controller: _messageController,
                decoration: const InputDecoration(
                  labelText: 'Message',
                  border: OutlineInputBorder(),
                ),
                // Start with one line and grow up to three. Longer input scrolls
                // inside the field, keeping room for the rest of the screen.
                minLines: 1,
                maxLines: 3,
                keyboardType: TextInputType.multiline,
              ),
              const SizedBox(height: 12),
              // A null callback keeps the button disabled until both sides
              // of the current Platform View channel are ready.
              FilledButton(
                onPressed: _nativeReady ? _sendToNative : null,
                child: const Text('Send to Native'),
              ),
              NativePlatformView(onPlatformViewCreated: _connectNativeView),
            ],
          ),
        ),
      ),
    );
  }
}
