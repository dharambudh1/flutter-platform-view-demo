// A Completer lets the test control when Android acknowledges readiness.
import 'dart:async';

// Services supplies the system channel, codec, and platform selection types.
import 'package:flutter/services.dart';
// flutter_test runs and interacts with widgets without launching a device.
import 'package:flutter_test/flutter_test.dart';
// Load the app's entry point widgets directly into the test environment.
import 'package:flutter_platform_view_demo/main.dart';
// Material types let the test inspect the controls rendered by the app.
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('The iOS screen requests a bounded UIKit view', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final creationRequests = <Map<Object?, Object?>>[];
    // UIKit view creation acknowledges success without an Android texture ID.
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        creationRequests.add(call.arguments as Map<Object?, Object?>);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        null,
      ),
    );

    await tester.pumpWidget(const MainApp());
    await tester.pumpAndSettle();
    expect(find.text('Flutter UI'), findsOneWidget);
    expect(find.text('Native UI'), findsOneWidget);
    expect(find.byType(AndroidView), findsNothing);
    final request = creationRequests.single;
    expect(
      request['viewType'],
      'com.dharam.platform_view_demo/native_text_view',
    );
    // Verify that UIKit gets the same initialization payload as Android.
    final params = ByteData.sublistView(request['params'] as Uint8List);
    expect(const StandardMessageCodec().decodeMessage(params), {
      'initialMessage': 'Hello from Flutter',
    });
    final bounds = tester.getSize(find.byType(UiKitView));
    expect(bounds.width.isFinite && bounds.width > 0, isTrue);
    expect(bounds.height.isFinite && bounds.height > 0, isTrue);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('The bounded Android view exchanges messages on its own channel', (
    tester,
  ) async {
    // The widget test has no Android engine. Record its creation request and
    // return a simulated texture ID for the rendering slot.
    final messenger = tester.binding.defaultBinaryMessenger;
    final creationRequests = <Map<Object?, Object?>>[];
    final initialization = Completer<void>();
    final nativeCalls = <MethodCall>[];
    Object? sendError;
    late MethodChannel nativeChannel;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        final request = call.arguments as Map<Object?, Object?>;
        creationRequests.add(request);
        // Match the real factory's order by installing the simulated Android
        // receiver before returning from creation.
        nativeChannel = MethodChannel(
          '${request['viewType']}/${request['id']}',
        );
        messenger.setMockMethodCallHandler(nativeChannel, (call) async {
          nativeCalls.add(call);
          if (call.method == 'initialize') await initialization.future;
          // Simulate both an error reply and an unimplemented native receiver.
          final error = sendError;
          if (call.method == 'setMessage' && error != null) throw error;
          return null;
        });
        return 0;
      }
      // Resize replies echo the dimensions of the simulated native surface.
      if (call.method == 'resize') {
        final arguments = call.arguments as Map<Object?, Object?>;
        return {'width': arguments['width'], 'height': arguments['height']};
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      if (creationRequests.isNotEmpty) {
        messenger.setMockMethodCallHandler(nativeChannel, null);
      }
    });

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

    // A creation callback alone cannot activate sending. The native
    // acknowledgement is what allows the Dart button to become enabled.
    final button = find.widgetWithText(FilledButton, 'Send to Native');
    expect(nativeCalls.single.method, 'initialize');
    expect(nativeCalls.single.arguments, isNull);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    initialization.complete();
    // Let the async reply schedule and render the enabled button.
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);

    // Both non-empty and empty edits travel through the same native channel.
    final field = find.byType(TextField);
    for (final message in ['Hello from Flutter\nUnicode: café 👋', '']) {
      await tester.enterText(field, message);
      await tester.tap(button);
      await tester.pump();
      expect(nativeCalls.last.method, 'setMessage');
      expect(nativeCalls.last.arguments, message);
    }
    expect(creationRequests, hasLength(1));

    // Deliver native calls through the same byte envelopes used by MethodChannel.
    const codec = StandardMethodCodec();
    Future<ByteData?> sendFromNative(String method, [Object? arguments]) =>
        messenger.handlePlatformMessage(
          nativeChannel.name,
          codec.encodeMethodCall(MethodCall(method, arguments)),
          null,
        );

    for (final message in ['Hello from Native\nUnicode: नमस्ते 👋', '']) {
      final reply = await sendFromNative('onMessageSubmitted', message);
      expect(codec.decodeEnvelope(reply!), isNull);
      expect(tester.widget<TextField>(field).controller?.text, message);
    }

    // Invalid data returns an error envelope. An unknown method has no reply.
    final invalid = await sendFromNative('onMessageSubmitted', 42);
    expect(
      () => codec.decodeEnvelope(invalid!),
      throwsA(
        isA<PlatformException>().having(
          (e) => e.code,
          'code',
          'invalid_arguments',
        ),
      ),
    );
    expect(await sendFromNative('unknown'), isNull);
    expect(tester.widget<TextField>(field).controller?.text, isEmpty);

    // The active screen should report failed sends from either error path.
    final scaffoldMessenger = tester.state<ScaffoldMessengerState>(
      find.byType(ScaffoldMessenger),
    );
    for (final (error, message) in [
      (
        PlatformException(code: 'rejected', message: 'Message rejected.'),
        'Message rejected.',
      ),
      (MissingPluginException(), 'The native message handler is unavailable.'),
    ]) {
      sendError = error;
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
      scaffoldMessenger.removeCurrentSnackBar();
      await tester.pumpAndSettle();
    }

    // Removing the screen unregisters its receiver, even for late native calls.
    await tester.pumpWidget(const SizedBox.shrink());
    expect(await sendFromNative('onMessageSubmitted', 'late'), isNull);
  });
}
