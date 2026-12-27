// Flutter's platform detection is also configurable in widget tests.
import 'package:flutter/foundation.dart';
// The codec turns the initial Dart values into bytes the factory can decode.
import 'package:flutter/services.dart';
// Material supplies the section heading and divider. AndroidView comes from Flutter.
import 'package:material_ui/material_ui.dart';

/// Reserves a section of the Flutter screen for the real native controls.
class NativePlatformView extends StatelessWidget {
  const NativePlatformView({super.key, required this.onPlatformViewCreated});

  // This is the factory lookup key registered by Android's NativeViewFactory.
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
    // Only Android has a factory in this milestone. On other targets this
    // section takes up no space and sends no platform view creation request.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const Divider(),
        Text('Native UI', style: Theme.of(context).textTheme.titleMedium),
        // The scroll view offers unbounded vertical space to its children.
        // AndroidView needs finite dimensions to size the native view. Let it
        // fill the available width and give it room for the multiline input.
        SizedBox(
          width: double.infinity,
          height: 220,
          // AndroidView requests this view type from the engine and displays
          // the returned Android view. Its default gesture handling lets native
          // controls receive taps while the outer scroll view handles drags.
          child: AndroidView(
            viewType: viewType,
            creationParams: _creationParams,
            // The native factory must use the same codec to read this map.
            creationParamsCodec: const StandardMessageCodec(),
            onPlatformViewCreated: onPlatformViewCreated,
          ),
        ),
      ],
    );
  }
}
