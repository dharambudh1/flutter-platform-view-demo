// Flutter's platform detection is also configurable in widget tests.
import 'package:flutter/foundation.dart';
// The codec turns the initial Dart values into bytes the factory can decode.
import 'package:flutter/services.dart';
// Flutter supplies the platform widgets. Material styles the section heading.
import 'package:material_ui/material_ui.dart';

/// Reserves a section of the Flutter screen for the real native controls.
class NativePlatformView extends StatelessWidget {
  const NativePlatformView({super.key, required this.onPlatformViewCreated});

  // Both native factories register this same lookup key with their engine.
  static const viewType = 'com.dharam.platform_view_demo/native_text_view';

  // Flutter reports the numeric instance ID here once the platform view exists.
  final PlatformViewCreatedCallback onPlatformViewCreated;

  // Flutter sends this map when the engine creates a native view. The text
  // belongs to the new native field after creation and can be edited there.
  static const _creationParams = <String, Object?>{
    'initialMessage': 'Hello from Flutter',
  };

  @override
  Widget build(BuildContext context) {
    // The browser can report Android or iOS as its host, so exclude web first.
    if (kIsWeb) return const SizedBox.shrink();

    // Each platform widget requests the type from the current native engine.
    // Its default gesture handling forwards unclaimed taps to the native view.
    final platformView = switch (defaultTargetPlatform) {
      TargetPlatform.android => AndroidView(
        viewType: viewType,
        creationParams: _creationParams,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: onPlatformViewCreated,
      ),
      // The iOS factory decodes the same data with FlutterStandardMessageCodec
      // and provides the view ID through the same creation callback.
      TargetPlatform.iOS => UiKitView(
        viewType: viewType,
        creationParams: _creationParams,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: onPlatformViewCreated,
      ),
      _ => null,
    };
    if (platformView == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const Divider(),
        Text('Native UI', style: Theme.of(context).textTheme.titleMedium),
        // The scroll view offers unbounded vertical space to its children.
        // Both platform widgets need finite dimensions. Use the available
        // width and a height that leaves room for the controls.
        SizedBox(width: double.infinity, height: 220, child: platformView),
      ],
    );
  }
}
