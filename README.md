# Flutter Platform Views Demo

A standard Flutter app for learning how to embed a native Android View or iOS UIKit view in a Flutter screen. The demo will send an initial value when the native view is created and then let both sides exchange messages through a view-specific `MethodChannel`.

## Contents

- [Project status](#project-status)
- [Platform Views and Add-to-App](#platform-views-and-add-to-app)
- [Project structure](#project-structure)
- [Android factory registration](#android-factory-registration)
- [iOS factory registration](#ios-factory-registration)
- [Android view embedding](#android-view-embedding)
- [iOS view embedding](#ios-view-embedding)
- [Creation parameters](#creation-parameters)
- [Runtime communication](#runtime-communication)
- [Setup](#setup)
- [Verification](#verification)
- [References and related project](#references-and-related-project)

## Project status

| Milestone | Status |
| --- | --- |
| Android and iOS app scaffold | Built and launched on both platforms |
| Flutter message field | Implemented and covered by a widget test |
| Android native view | Kotlin view and registered factory embedded below the Flutter controls with `AndroidView`. |
| iOS native view | UIKit view and registered Swift factory embedded below the Flutter controls with `UiKitView`. |
| Creation parameters | Both native fields start with `Hello from Flutter`. |
| Bidirectional communication | Implemented on Android. iOS support is planned. |

Both platforms show the Flutter and native controls on the same screen. The native field starts with `Hello from Flutter` on both. Android can send text in either direction after its channel is ready. The iOS send buttons stay disabled until runtime communication is connected.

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
│   │   ├── Info.plist
│   │   ├── NativeTextView.swift
│   │   ├── NativeViewFactory.swift
│   │   └── SceneDelegate.swift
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
| `lib/main.dart` | Starts Flutter and defines the single message screen. The screen's state owns its `TextEditingController` and the Dart side of the active view channel. |
| `lib/native_platform_view.dart` | Selects `AndroidView` or `UiKitView`, reserves finite space for the native view, and supplies the shared initial message. |
| `test/widget_test.dart` | Simulates each platform's creation request and checks view bounds and the initialization payload. The Android case also covers channel readiness, text exchange, error replies, and Dart handler cleanup. |
| `MainActivity.kt` | Hosts Flutter with `FlutterActivity`, gets the engine's messenger, and registers the Android factory. |
| `NativeTextView.kt` | Owns the native Android controls and handles runtime messages for that view. Its `getView()` returns the same root throughout the instance's lifetime. |
| `NativeViewFactory.kt` | Defines the view type and creation codec and supplies the initial message and view-specific channel to each new `NativeTextView`. |
| `AndroidManifest.xml` | Declares the launcher activity and requests window resizing for the soft keyboard. |
| `android/settings.gradle.kts` and `android/app/build.gradle.kts` | Locate the Flutter Gradle plugin, declare the Android app, and set its SDK and JVM options. The wrapper properties pin Gradle. |
| `AppDelegate.swift` and `SceneDelegate.swift` | Use the template's Flutter application and scene lifecycle. The app delegate registers generated plugins and the UIKit view factory when Flutter initializes the implicit engine. |
| `NativeTextView.swift` | Implements `FlutterPlatformView`. Its root `UIView` contains a vertical `UIStackView` with a `UILabel`, a single-line `UITextField`, and a `UIButton`. Auto Layout positions the controls inside the root. Sending stays disabled until the iOS channel is connected. |
| `NativeViewFactory.swift` | Implements `FlutterPlatformViewFactory`, selects the creation-argument codec, and supplies the frame and decoded initial message to the UIKit view. |
| `Info.plist` and `project.pbxproj` | Configure the iOS app and scene lifecycle, bundle identifier, and deployment target. |
| `pubspec.yaml` and `pubspec.lock` | Declare the SDK and dependencies and record their resolved versions. Retain the lockfile to reproduce dependency resolution. |
| `analysis_options.yaml` | Enables the Flutter lint rules and leaves build output and native sources to their own tooling. |

The Dart sources, native sources, and platform build settings are editable project files. The Xcode project explicitly lists Swift files under the Runner target's **Compile Sources** build phase. Adding a file to the Runner directory also requires adding it to that target. Flutter regenerates machine-specific files such as `android/local.properties`, `ios/Flutter/Generated.xcconfig`, and `.dart_tool/package_config.json` from the local environment and project configuration.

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

Registration records how the engine can build a view. Creation happens when Dart's `AndroidView` requests that type. The engine resolves the factory and passes it an Android `Context`, a numeric `viewId`, and any decoded creation arguments. The type identifies the factory, while the numeric ID identifies one view instance. [Android factory API](https://api.flutter.dev/javadoc/io/flutter/plugin/platform/PlatformViewFactory.html)

## iOS factory registration

Runner uses the template's `UIScene` lifecycle, with `SceneDelegate` inheriting from `FlutterSceneDelegate`. The app delegate conforms to `FlutterImplicitEngineDelegate`. When the existing engine is initialized, Flutter calls `didInitializeImplicitFlutterEngine(_:)` and supplies a bridge to that engine's plugin registry. Runner registers generated plugins first, then requests a `FlutterPluginRegistrar` and registers `NativeViewFactory` under `com.dharam.platform_view_demo/native_text_view`. The registrar's plugin key identifies Runner's registration entry. The view type string is the key Dart will use to request view creation. [Flutter UIScene lifecycle guide](https://docs.flutter.dev/release/breaking-changes/uiscenedelegate) · [iOS Platform View guide](https://docs.flutter.dev/platform-integration/ios/platform-views)

```mermaid
flowchart TD
    Start["Runner starts under the UIScene lifecycle"] --> Engine["Flutter initializes its implicit engine"]
    Engine --> Hook["AppDelegate receives the engine bridge"]
    Hook --> Plugins["Register generated plugins"]
    Plugins --> Registrar["Obtain the native view registrar"]
    Registrar --> Register["Register NativeViewFactory under the shared view type"]
```

When Flutter requests the type through `UiKitView`, the engine calls `create(withFrame:viewIdentifier:arguments:)`. The frame is the starting rectangle, the ID identifies the new instance, and the optional arguments carry creation data. The factory constructs `NativeTextView`, whose `view()` method returns the UIKit root that Flutter embeds. [FlutterPlatformViewFactory API](https://api.flutter.dev/ios-embedder/protocol_flutter_platform_view_factory-p.html)

## Android view embedding

`NativePlatformView` checks the current platform and adds an `AndroidView` on Android. Flutter assigns an instance ID and sends the creation request once the view has a size. The engine resolves the type through the registry, invokes `NativeViewFactory.create()`, and embeds the Android root returned by `NativeTextView.getView()`. [AndroidView widget](https://api.flutter.dev/flutter/widgets/AndroidView-class.html)

The screen uses a vertical scroll view so the controls remain reachable when the keyboard reduces the viewport. A `SizedBox` gives the native view a height of 220 logical pixels and the width available in the screen's content area. These bounds matter because the scrolling axis would otherwise offer unlimited height. With the default gesture recognizers, Flutter can claim a vertical drag for scrolling and forward unclaimed taps to the native controls. [AndroidView constraints and gesture behavior](https://api.flutter.dev/flutter/widgets/AndroidView-class.html)

This project uses the default `AndroidView` composition path. Flutter 3.50's `initAndroidView` attempts Texture Layer Hybrid Composition (TLHC) and can fall back to Virtual Display when needed. TLHC lets Flutter composite the native view output as a texture. The simple `LinearLayout` and text controls fit this path without custom controller or composition setup. [Flutter Android composition guide](https://docs.flutter.dev/platform-integration/android/platform-views)

## iOS view embedding

On iOS, `NativePlatformView` selects `UiKitView` with the same registered type string and reuses the same bounded slot below the Flutter controls. The engine resolves the Swift factory asynchronously and integrates the returned root `UIView` into the iOS view hierarchy. Flutter calls this approach hybrid composition on iOS. The native view retains its UIKit controls and layout while Flutter lays out the surrounding screen. [UiKitView widget](https://api.flutter.dev/flutter/widgets/UiKitView-class.html) · [iOS composition guide](https://docs.flutter.dev/platform-integration/ios/platform-views)

`NativeTextView` pins the vertical stack to the top and sides of the root using Auto Layout. The label wraps when space is tight. The `UITextField` uses UIKit's single-line editor. UIKit is ready to receive taps after the view is embedded, and the outer Flutter scroll view can expose controls when the keyboard reduces the available height.

## Creation parameters

`creationParams` provides configuration when Flutter asks the native factory to create a view. `AndroidView` and `UiKitView` use the same map with one key, `initialMessage`. Dart's `StandardMessageCodec` encodes the map as binary data. The codec supports null, booleans, numbers, strings, typed buffers such as byte arrays, and lists and maps of supported values. [StandardMessageCodec types and mappings](https://api.flutter.dev/flutter/services/StandardMessageCodec-class.html)

- Android selects the native `StandardMessageCodec` in the factory constructor. The embedding decodes the payload before passing the result as `args` to `create()`. The factory extracts the string and passes it to the `EditText` initializer code.
- iOS returns `FlutterStandardMessageCodec` from `createArgsCodec()`. The embedding decodes the payload before calling `create(withFrame:viewIdentifier:arguments:)`. Swift reads it as a dictionary with string keys, extracts the message, and sets `UITextField.text` during construction.

```mermaid
sequenceDiagram
    participant Dart as AndroidView or UiKitView
    participant Engine as Flutter platform embedding
    participant Factory as NativeViewFactory
    participant View as NativeTextView
    Dart->>Engine: Request view with encoded initialMessage
    Engine->>Engine: Decode with the registered factory codec
    Engine->>Factory: Create with view ID and decoded arguments
    Factory->>View: Construct with decoded message
    View->>View: Populate the native text field
    Factory-->>Engine: Return the PlatformView
```

Each factory checks that the arguments form a map and that `initialMessage` is a string. A missing key or invalid value produces an empty field. A supplied empty string is accepted as-is. Each new view applies the starter text during construction. Runtime updates use `MethodChannel`, which calls into an already-created view. [AndroidView creation parameters](https://api.flutter.dev/flutter/widgets/AndroidView/creationParams.html) · [UiKitView creation parameters](https://api.flutter.dev/flutter/widgets/UiKitView/creationParams.html)

## Runtime communication

The channel name is `com.dharam.platform_view_demo/native_text_view/<viewId>`. Flutter assigns the ID when it creates a Platform View. Android receives the ID in `NativeViewFactory.create()`, and Dart receives it in `onPlatformViewCreated`. A per-view name lets multiple instances use the same method contract without replacing each other's handlers or sending a message to the wrong text field.

`MainActivity` gets the `BinaryMessenger` from the host engine's `DartExecutor`. The messenger carries binary messages between Dart and Android. `MethodChannel` uses `StandardMethodCodec` by default to encode a method name and its arguments, then decode the success or error reply. The engine shared with the Flutter screen also hosts the native view. [Dart MethodChannel API](https://api.flutter.dev/flutter/services/MethodChannel-class.html) · [Android MethodChannel API](https://api.flutter.dev/javadoc/io/flutter/plugin/common/MethodChannel.html)

### Method contract

| Method | Direction | Arguments | Success result | Purpose |
| --- | --- | --- | --- | --- |
| `initialize` | Flutter → native | `null` | `null` | Confirm that Dart installed its receiver and enable the native send button. Preserve both fields. |
| `setMessage` | Flutter → native | `String` | `null` | Set the text of the existing native field. |
| `onMessageSubmitted` | Native → Flutter | `String` | `null` | Set the value of the existing Flutter field. |

The two message methods accept empty strings. An incorrect argument type returns `invalid_arguments`. An unknown method receives an unimplemented reply, represented by `MissingPluginException` when Dart calls an unavailable native method. Dart shows a brief error if a call on the active channel fails. Android logs a reply failure without recording the submitted text.

### Startup and message flow

```mermaid
sequenceDiagram
    participant D as Flutter message screen
    participant E as Flutter engine
    participant A as NativeTextView on Android
    D->>E: AndroidView requests a native view
    E->>A: Build view through the registered factory
    A->>A: Register native handler during construction
    A-->>E: Factory returns view with handler installed
    E-->>D: Creation callback provides view ID
    D->>D: Register Dart handler for the same ID
    Note over D,A: Runtime calls use the per-view MethodChannel
    D->>A: initialize(null)
    A->>A: Enable Send to Flutter
    A-->>D: Success enables Send to Native
    D->>A: setMessage(text)
    A->>A: Update the existing EditText
    A-->>D: null
    A->>D: onMessageSubmitted(text)
    D->>D: Update the existing TextEditingController
    D-->>A: null
```

The factory installs the native receiver before Flutter reports creation. Dart installs its receiver before calling `initialize`, so an immediate native tap has a Dart handler ready. Dart awaits the acknowledgement before enabling its own send button. Android handles the default channel callbacks on the Android main thread and changes the native controls there. Dart awaits Android's asynchronous replies and updates Flutter UI from the app's isolate.

### Identity and cleanup

The `AndroidView` stays in the same position in the widget tree as readiness or field contents change. Its controller and native view therefore survive ordinary Flutter rebuilds. The channel only updates the field. Removing the screen clears the Dart handler before disposing the text controller. Android's `PlatformView.dispose()` clears both its native click listener and the channel handler, releasing the messenger's reference to the view. The native acknowledgement callback has no view reference. Before changing its readiness state or reporting an error, Dart checks that the screen is still mounted and the reply belongs to its current channel.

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
| Flutter widget tests | Passed for both registered view creation requests, encoded initialization payloads, and finite bounds. The Android case also covered readiness, two-way Unicode and empty input, error cases, and Dart handler cleanup. |
| Android factory registration | The app built and launched with the startup registration check enabled. |
| Android 17, API 37 emulator | Both sections rendered together. Both fields accepted independent text, and tapping the native field moved focus to it with the soft keyboard shown. Tapping the disabled native button left both fields unchanged. The engine logged view-hierarchy hosting with the SurfaceProducer backend. |
| Android creation parameters | A cold launch showed `Hello from Flutter` in the native field and an empty Flutter field. The native field accepted an edit and kept it when focus moved to Flutter. Missing and malformed payloads were not exercised on the emulator. |
| iPhone 18 Pro simulator, iOS 27.3 | Runner built and launched. A capture showed both sections together. A local XCTest UI check tapped the native field, showed the soft keyboard, entered text, and confirmed the native send button was disabled. This check used a temporary harness under the ignored build directory. |
| iOS creation parameters | A local XCTest UI check verified that a fresh launch showed `Hello from Flutter` in the UIKit field and accepted an edit. Missing and malformed payloads were not exercised on the simulator. |
| Android MethodChannel | Repeated sends passed in both directions on the Android 17 emulator with the soft keyboard open. Cases included the two Hello messages, empty messages clearing the receiving field, and multiline text with punctuation. Unicode transport and error replies were exercised in the Dart widget test. Native disposal and malformed calls to the Android handler remain unverified. |

Start a fresh app instance and confirm the native field already shows `Hello from Flutter`. Tap the native field and edit the value with the soft keyboard. On Android, enter a different message in Flutter and tap **Send to Native**, then edit the native field and tap **Send to Flutter**. Repeat with a blank input to confirm you can clear either field. If Flutter cannot list the Android targets, run `adb devices -l` to check the ADB connection. On macOS, use `xcrun simctl list devices available` to check which iOS simulators are available.

## References and related project

- [Flutter Platform Views on Android](https://docs.flutter.dev/platform-integration/android/platform-views)
- [Flutter Platform Views on iOS](https://docs.flutter.dev/platform-integration/ios/platform-views)
- [Flutter Add-to-App](https://docs.flutter.dev/add-to-app)
- [Flutter SDK archive](https://docs.flutter.dev/install/archive)
- Dharam's companion project demonstrates embedding Flutter in native apps. [Flutter Add-to-App demo](https://github.com/dharambudh1/flutter-add-to-app-demo)
