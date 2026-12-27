# Flutter Platform Views Demo

A standard Flutter app for learning how to embed a native Android View or iOS UIKit view in a Flutter screen. The demo will send an initial value when the native view is created and then let both sides exchange messages through a view-specific `MethodChannel`.

## Contents

- [Project status](#project-status)
- [Platform Views and Add-to-App](#platform-views-and-add-to-app)
- [Project structure](#project-structure)
- [Android factory registration](#android-factory-registration)
- [Android view embedding](#android-view-embedding)
- [Setup](#setup)
- [Verification](#verification)
- [References and related project](#references-and-related-project)

## Project status

| Milestone | Status |
| --- | --- |
| Android and iOS app scaffold | Built and launched on both platforms |
| Flutter message field | Implemented and covered by a widget test |
| Android native view | Kotlin view and registered factory embedded below the Flutter controls with `AndroidView`. |
| iOS native view registration and embedding | Planned |
| Creation parameters and bidirectional communication | Planned |

On Android, the screen shows the Flutter controls and a native Android text field below a divider. Both send buttons are disabled until the runtime communication phase. The iOS screen currently shows the Flutter controls.

## Platform Views and Add-to-App

A Platform View lets a Flutter widget reserve space for a real view managed by the operating system's UI toolkit. This is useful when an SDK exposes its interface as a native view, such as a map, a web view, or a camera preview. The native control keeps its platform behavior. Integrating its rendering, layout, focus, and gestures into the Flutter screen needs care.

| Question | Platform Views | Add-to-App |
| --- | --- | --- |
| Who hosts the screen? | A Flutter app | An existing Android or iOS app |
| What is embedded? | An Android View or UIKit UIView | A Flutter screen or a region rendered by Flutter |
| What does the Flutter code use? | Widgets such as `AndroidView` and `UiKitView` | Typically a Flutter module integrated by the native host |
| When is it a fit? | A Flutter screen needs an existing native control or SDK view | A native app needs to adopt Flutter for part of its UI |

`FlutterActivity` and `FlutterViewController` host Flutter rendering on Android and iOS. They provide Flutter with a place to draw. A Platform View handles the reverse relationship within a Flutter screen by placing native UI in the layout. [Flutter Add-to-App documentation](https://docs.flutter.dev/add-to-app)

```mermaid
flowchart LR
    subgraph PV["Platform Views"]
        FlutterHost["Flutter app"] --> NativeChild["Embedded Android View or UIKit UIView"]
    end
    subgraph ATA["Add-to-App"]
        NativeHost["Existing Android or iOS app"] --> FlutterChild["Embedded Flutter screen or region"]
    end
```

## Project structure

The tree lists the main source and configuration files. Build outputs, IDE files, local settings, and generated plugin files are omitted.

```text
flutter_platform_view_demo/
├── android/
│   ├── app/
│   │   ├── build.gradle.kts
│   │   └── src/main/
│   │       ├── AndroidManifest.xml
│   │       └── kotlin/com/dharam/flutter_platform_view_demo/
│   │           ├── MainActivity.kt
│   │           ├── NativeTextView.kt
│   │           └── NativeViewFactory.kt
│   ├── gradle/wrapper/gradle-wrapper.properties
│   ├── build.gradle.kts
│   ├── gradle.properties
│   └── settings.gradle.kts
├── ios/
│   ├── Runner/
│   │   ├── AppDelegate.swift
│   │   ├── SceneDelegate.swift
│   │   └── Info.plist
│   └── Runner.xcodeproj/
│       └── project.pbxproj
├── lib/
│   ├── main.dart
│   └── native_platform_view.dart
├── test/
│   └── widget_test.dart
├── .gitignore
├── analysis_options.yaml
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

| File | Responsibility |
| --- | --- |
| `lib/main.dart` | Starts Flutter and defines the single message screen. The screen's state owns and disposes its `TextEditingController`. |
| `lib/native_platform_view.dart` | Selects the supported platform and reserves finite space for the native view. |
| `test/widget_test.dart` | Checks the Android view creation request and layout bounds using a simulated engine response. It also checks multiline Unicode input and the disabled Flutter send action. |
| `MainActivity.kt` | Hosts Flutter with `FlutterActivity` and registers the Android factory on the activity's engine. |
| `NativeTextView.kt` | Owns a vertical `LinearLayout` with a `TextView`, multiline `EditText`, and `Button`. Its `getView()` method returns the same root throughout the instance's lifetime. Sending stays disabled until a Dart method handler can receive the message. |
| `NativeViewFactory.kt` | Defines the view type, selects the creation-argument codec, and creates one `NativeTextView` per request. |
| `AndroidManifest.xml` | Declares the launcher activity and requests window resizing for the soft keyboard. |
| `android/settings.gradle.kts` and `android/app/build.gradle.kts` | Locate the Flutter Gradle plugin, declare the Android app, and set its SDK and JVM options. The wrapper properties pin Gradle. |
| `AppDelegate.swift` and `SceneDelegate.swift` | Use the template's Flutter application and scene lifecycle. The app delegate registers generated plugins when Flutter initializes the implicit engine. |
| `Info.plist` and `project.pbxproj` | Configure the iOS app and scene lifecycle, bundle identifier, and deployment target. |
| `pubspec.yaml` and `pubspec.lock` | Declare the SDK and dependencies and record their resolved versions. Retain the lockfile to reproduce dependency resolution. |
| `analysis_options.yaml` | Enables the Flutter lint rules and leaves build output and native sources to their own tooling. |

The Dart sources, Kotlin and Swift entry points, and platform build settings are editable project files. Flutter regenerates machine-specific files such as `android/local.properties`, `ios/Flutter/Generated.xcconfig`, and `.dart_tool/package_config.json` from the local environment and project configuration.

## Android factory registration

When the app starts, `FlutterActivity` supplies its `FlutterEngine` to `MainActivity.configureFlutterEngine`. The override calls the superclass for normal plugin setup, then uses the engine's `PlatformViewRegistry` to register `NativeViewFactory`. The required type string is `com.dharam.platform_view_demo/native_text_view`. Android and Dart must match this string exactly because the registry uses it as a lookup key. Android returns `false` if the type is already registered, and this app treats that as a startup error. [Android registry API](https://api.flutter.dev/javadoc/io/flutter/plugin/platform/PlatformViewRegistry.html)

```mermaid
flowchart TD
    Start["FlutterActivity configures its engine"] --> Configure["MainActivity.configureFlutterEngine"]
    Configure --> Super["Run superclass plugin setup"]
    Super --> Registry["Get the engine's PlatformViewRegistry"]
    Registry --> Register["Register NativeViewFactory under the view type"]
    Register --> Result{"Registration succeeded?"}
    Result -->|Yes| Ready["Factory available for future view requests"]
    Result -->|No| Failure["Report duplicate type at startup"]
```

Registration records how the engine can build a view. Creation happens when Dart's `AndroidView` requests that type. The engine resolves the factory and passes it an Android `Context`, a numeric `viewId`, and any decoded creation arguments. The type identifies the factory, while the numeric ID identifies one view instance. The factory is configured with `StandardMessageCodec` and currently uses the context to build `NativeTextView`. [Android factory API](https://api.flutter.dev/javadoc/io/flutter/plugin/platform/PlatformViewFactory.html)

## Android view embedding

`NativePlatformView` checks the current platform and adds an `AndroidView` on Android. Flutter assigns an instance ID and sends the creation request once the view has a size. The engine resolves the type through the registry, invokes `NativeViewFactory.create()`, and embeds the Android root returned by `NativeTextView.getView()`. [AndroidView widget](https://api.flutter.dev/flutter/widgets/AndroidView-class.html)

The screen uses a vertical scroll view so the controls remain reachable when the keyboard reduces the viewport. A `SizedBox` gives the native view a height of 220 logical pixels and the width available in the screen's content area. These bounds matter because the scrolling axis would otherwise offer unlimited height. With the default gesture recognizers, Flutter can claim a vertical drag for scrolling and forward unclaimed taps to the native controls. [AndroidView constraints and gesture behavior](https://api.flutter.dev/flutter/widgets/AndroidView-class.html)

This project uses the default `AndroidView` composition path. Flutter 3.50's `initAndroidView` attempts Texture Layer Hybrid Composition (TLHC) and can fall back to Virtual Display when needed. TLHC lets Flutter composite the native view output as a texture. The simple `LinearLayout` and text controls fit this path without custom controller or composition setup. [Flutter Android composition guide](https://docs.flutter.dev/platform-integration/android/platform-views)

## Setup

### Versions used for the starter

| Component | Version or setting |
| --- | --- |
| Flutter and Dart | Flutter 3.50.0 stable and Dart 3.14.0 |
| Dart packages | `material_ui` 1.14.0, `flutter_lints` 6.0.0, and `flutter_test` from the SDK |
| Android build | Gradle 9.5.0, Android Gradle Plugin 9.3.1, Kotlin 2.4.20, and JDK 17.0.14 |
| Android SDK settings | Minimum API 24, compile and target API 36 from Flutter 3.50.0 |
| iOS build | Xcode 27.3, simulator runtime iOS 27.3, deployment target iOS 15.0 |

The Flutter 3.50 template supplies `material_ui` for standard Material widgets. The Android template sets Java and Kotlin bytecode targets to JVM 17. It uses the debug signing configuration for local builds. Distribution signing is a separate setup step.

### Run from an existing checkout

Install Flutter and the toolchain for the platform you want to run. Android requires the Android SDK and a device or emulator. iOS requires macOS with Xcode and an iOS device or simulator. A physical iOS device also needs development signing. [Flutter installation guide](https://docs.flutter.dev/install)

From the project root:

```bash
flutter doctor -v
flutter pub get
flutter devices
flutter run -d <device-id>
```

Use an ID from `flutter devices`. `flutter doctor -v` reports toolchain and SDK details. `flutter pub get` resolves packages and creates the local configuration that Dart uses to find them.

### Reproduce the empty scaffold

Run this command in the parent directory to generate the original starter. The checked-in app files add the message screen and widget test.

```bash
flutter create --template=app --platforms=android,ios --android-language=kotlin \
  --org=com.dharam --empty \
  --description='A Flutter Platform Views demo for Android and iOS.' \
  flutter_platform_view_demo
```

The platform list limits the generated host projects to Android and iOS. The empty template skips the default counter. Kotlin and Swift are the generated native host languages, and the Android template uses Gradle Kotlin DSL. Add `--offline` when the required packages are already available in your pub cache.

## Verification

```bash
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
```

| Check | Result |
| --- | --- |
| Static analysis | Passed with no issues |
| Flutter widget test | Passed for the registered type, finite view bounds, multiline Unicode input, and the disabled send action. |
| Android factory registration | The app built and launched with the startup registration check enabled. |
| Android 17, API 37 emulator | Both sections rendered together. Both fields accepted independent text, and tapping the native field moved focus to it with the soft keyboard shown. Tapping the disabled native button left both fields unchanged. The engine logged view-hierarchy hosting with the SurfaceProducer backend. |
| iPhone 18 Pro simulator, iOS 27.3 | Built and launched. The Flutter field and disabled send button rendered. Interactive keyboard and focus checks are pending. |
| Creation parameters and MethodChannel | Verification begins when those features are implemented. |

For a manual starter check, enter text in the Flutter field. On Android, confirm the native section appears on the same screen and enter text in its field as well. Both send buttons stay disabled until the communication channel is implemented. If Flutter cannot list the Android targets, run `adb devices -l` to check the ADB connection. On macOS, use `xcrun simctl list devices available` to check which iOS simulators are available.

## References and related project

- [Flutter Platform Views on Android](https://docs.flutter.dev/platform-integration/android/platform-views)
- [Flutter Platform Views on iOS](https://docs.flutter.dev/platform-integration/ios/platform-views)
- [Flutter Add-to-App](https://docs.flutter.dev/add-to-app)
- [Flutter SDK archive](https://docs.flutter.dev/install/archive)
- Dharam's companion project demonstrates embedding Flutter in native apps. [Flutter Add-to-App demo](https://github.com/dharambudh1/flutter-add-to-app-demo)
