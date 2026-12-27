// Services supplies the Platform View system channel, codec, and byte types.
import 'package:flutter/services.dart';
// flutter_test runs and interacts with widgets without launching a device.
import 'package:flutter_test/flutter_test.dart';
// Load the app's entry point widgets directly into the test environment.
import 'package:flutter_platform_view_demo/main.dart';
// Material types let the test inspect the controls rendered by the app.
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('The screen requests a bounded Android view and accepts text', (
    tester,
  ) async {
    // The widget test has no Android engine. Record its creation request and
    // return a simulated texture ID for the rendering slot.
    final messenger = tester.binding.defaultBinaryMessenger;
    final creationRequests = <Map<Object?, Object?>>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        creationRequests.add(call.arguments as Map<Object?, Object?>);
        return 0;
      }
      // Resize replies echo the dimensions of the simulated native surface.
      if (call.method == 'resize') {
        final arguments = call.arguments as Map<Object?, Object?>;
        return {'width': arguments['width'], 'height': arguments['height']};
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        null,
      ),
    );

    // Mount the app and check that the Flutter section is visible.
    await tester.pumpWidget(const MainApp());
    await tester.pump();
    expect(find.text('Flutter UI'), findsOneWidget);
    expect(find.text('Enter a message to send to Native.'), findsOneWidget);

    // Confirm the embedding sends the registered key and provides finite bounds.
    expect(find.text('Native UI'), findsOneWidget);
    expect(find.byType(AndroidView), findsOneWidget);
    final request = creationRequests.single;
    expect(
      request['viewType'],
      'com.dharam.platform_view_demo/native_text_view',
    );
    // Decode the payload just as Android does and verify the initial message.
    final params = ByteData.sublistView(request['params'] as Uint8List);
    expect(const StandardMessageCodec().decodeMessage(params), {
      'initialMessage': 'Hello from Flutter',
    });
    final bounds = tester.getSize(find.byType(AndroidView));
    expect(bounds.width.isFinite && bounds.width > 0, isTrue);
    expect(bounds.height.isFinite && bounds.height > 0, isTrue);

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
