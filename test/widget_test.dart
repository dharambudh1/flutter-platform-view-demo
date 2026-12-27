// flutter_test runs and interacts with widgets without launching a device.
import 'package:flutter_test/flutter_test.dart';
// Load the app's entry point widgets directly into the test environment.
import 'package:flutter_platform_view_demo/main.dart';
// Material types let the test inspect the controls rendered by the app.
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('The starter screen accepts a message before native setup', (
    tester,
  ) async {
    // Mount the app and check that the Flutter section is visible.
    await tester.pumpWidget(const MainApp());
    expect(find.text('Flutter UI'), findsOneWidget);
    expect(find.text('Enter a message to send to Native.'), findsOneWidget);

    // Read the same controller used by the screen to verify the entered value.
    const message = 'Hello from Flutter\nUnicode: café 👋';
    final field = find.byType(TextField);
    await tester.enterText(field, message);
    expect(tester.widget<TextField>(field).controller?.text, message);

    // Sending stays disabled until a native Platform View channel is ready.
    final button = find.widgetWithText(FilledButton, 'Send to Native');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
  });
}
