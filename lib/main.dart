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

  @override
  void dispose() {
    // Release the controller and its listeners when this screen is removed.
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
              // A null callback disables the button until a native receiver
              // exists. The channel phase will supply the send callback.
              const FilledButton(
                onPressed: null,
                child: Text('Send to Native'),
              ),
              const NativePlatformView(),
            ],
          ),
        ),
      ),
    );
  }
}
