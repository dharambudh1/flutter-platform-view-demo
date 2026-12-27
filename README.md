# Flutter Platform Views Demo

A standard Flutter app for learning how to embed a native Android View or iOS UIKit view in a Flutter screen. The demo passes an initial value when it creates the native view, then lets both sides exchange messages through a view-specific `MethodChannel`.

## Contents

- [Features](#features)
- [Project status](#project-status)
- [App flow](#app-flow)
- [Screenshots](#screenshots)
- [Platform Views and Add-to-App](#platform-views-and-add-to-app)
- [Project structure](#project-structure)
- [Architecture](#architecture)
- [Android factory registration](#android-factory-registration)
- [iOS factory registration](#ios-factory-registration)
- [Android view embedding](#android-view-embedding)
- [Android composition modes](#android-composition-modes)
- [iOS view embedding](#ios-view-embedding)
- [Gestures, keyboard, and focus](#gestures-keyboard-and-focus)
- [Creation parameters](#creation-parameters)
- [Runtime communication](#runtime-communication)
- [Setup](#setup)
- [Verification](#verification)
- [Troubleshooting](#troubleshooting)
- [Related APIs and use cases](#related-apis-and-use-cases)
- [Interview preparation](#interview-preparation)
- [Scope and follow-up ideas](#scope-and-follow-up-ideas)
- [References and related project](#references-and-related-project)

## Features

- One Flutter screen with editable Flutter and native fields visible together.
- Real Android Views in Kotlin and UIKit controls in Swift.
- A native field prefilled from `creationParams` on launch.
- Bidirectional text exchange over a view-specific `MethodChannel`, including empty messages and Unicode.
- Independent editor state and channel cleanup when the native view is removed.

## Project status

| Milestone | Status |
| --- | --- |
| Android and iOS app scaffold | Built and launched on both platforms |
| Flutter message field | Implemented and covered by a widget test |
| Android native view | Kotlin view and registered factory embedded below the Flutter controls with `AndroidView`. |
| iOS native view | UIKit view and registered Swift factory embedded below the Flutter controls with `UiKitView`. |
| Creation parameters | Both native fields start with `Hello from Flutter`. |
| Bidirectional communication | Implemented between Flutter and the native view on Android and iOS. |

Tested on the Android emulator and the iPhone simulator. See [Verification](#verification) for the device checks and widget test results.

## App flow

The same flow runs on Android and iOS. Both editors stay visible on one Flutter screen throughout the exchange.

```mermaid
flowchart TD
    Launch(["Launch the Flutter app"]) --> Initial["Flutter field starts empty<br/>Native field starts with Hello from Flutter"]
    Initial --> Ready{"Which field are you sending from?"}
    Ready -->|"Flutter"| EditFlutter["Enter a message in the Flutter field"]
    EditFlutter -->|"Tap Send to Native"| UpdateNative["The native field shows the Flutter message"]
    Ready -->|"Native"| EditNative["Enter or edit a message in the native field"]
    EditNative -->|"Tap Send to Flutter"| UpdateFlutter["The Flutter field shows the native message"]
    UpdateNative --> Ready
    UpdateFlutter --> Ready
```

1. **Launch.** The native field is prefilled with `Hello from Flutter`, and the Flutter field is empty.
2. **Flutter to native.** Type in the Flutter field and tap **Send to Native**. The native field updates in place.
3. **Native to Flutter.** Edit the native field and tap **Send to Flutter**. The Flutter field updates in place.

Repeat in either direction. Sending an empty field clears the receiving field. The [screenshots below](#screenshots) show all three states, and [Runtime communication](#runtime-communication) traces the method calls that make the flow work.

## Screenshots

Captured on the Android 17 emulator and the iPhone 18 Pro simulator running iOS 27.3.

| App state | Android | iOS |
| --- | --- | --- |
| Fresh launch. The native field shows the value from `creationParams` while the Flutter field is empty. | <img src="screenshots/android/01-creation-parameters.png" width="260" alt="Android fresh launch with Hello from Flutter in the native field"> | <img src="screenshots/ios/01-creation-parameters.png" width="260" alt="iOS fresh launch with Hello from Flutter in the UIKit field"> |
| **Send to Native**. The text entered in Flutter appears in the native field. | <img src="screenshots/android/02-flutter-to-native.png" width="260" alt="Android showing Message from Flutter in both fields after Send to Native"> | <img src="screenshots/ios/02-flutter-to-native.png" width="260" alt="iOS showing Message from Flutter in both fields after Send to Native"> |
| **Send to Flutter**. The text entered in the native field appears in the Flutter field. | <img src="screenshots/android/03-native-to-flutter.png" width="260" alt="Android showing Message from Android in both fields after Send to Flutter"> | <img src="screenshots/ios/03-native-to-flutter.png" width="260" alt="iOS showing Message from iOS in both fields after Send to Flutter"> |

## Platform Views and Add-to-App

A Platform View lets a Flutter widget reserve space for a real view managed by the operating system's UI toolkit. This is useful when an SDK exposes its interface as a native view, such as a map, a web view, or a camera preview. The native control keeps its platform behavior. Integrating its rendering, layout, focus, and gestures into the Flutter screen needs care.

| Question | Platform Views | Add-to-App |
| --- | --- | --- |
| Who hosts the screen? | A Flutter app | An existing Android or iOS app |
| What is embedded? | An Android View or UIKit UIView | A Flutter screen or a region rendered by Flutter |
| What does the Flutter code use? | Widgets such as `AndroidView` and `UiKitView` | Typically a Flutter module integrated by the native host |
| When is it a fit? | A Flutter screen needs an existing native control or SDK view | A native app needs to adopt Flutter for part of its UI |
| What does it make easier? | Reuse native rendering, interaction, and SDK functionality inside Flutter | Adopt Flutter incrementally while keeping existing native screens and navigation |
| What needs extra care? | Platform composition, input focus, accessibility, and native view lifecycle | Host lifecycle, Flutter engine startup, navigation, and coordination between the host and Flutter |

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
│   │   └── src/
│   │       ├── debug/AndroidManifest.xml
│   │       ├── main/
│   │       │   ├── AndroidManifest.xml
│   │       │   ├── kotlin/com/dharam/flutter_platform_view_demo/
│   │       │   │   ├── MainActivity.kt
│   │       │   │   ├── NativeTextView.kt
│   │       │   │   └── NativeViewFactory.kt
│   │       │   └── res/
│   │       └── profile/AndroidManifest.xml
│   ├── gradle/wrapper/gradle-wrapper.properties
│   ├── .gitignore
│   ├── build.gradle.kts
│   ├── gradle.properties
│   └── settings.gradle.kts
├── ios/
│   ├── Flutter/
│   │   ├── AppFrameworkInfo.plist
│   │   ├── Debug.xcconfig
│   │   └── Release.xcconfig
│   ├── Runner/
│   │   ├── AppDelegate.swift
│   │   ├── Assets.xcassets/
│   │   ├── Base.lproj/
│   │   ├── Info.plist
│   │   ├── NativeTextView.swift
│   │   ├── NativeViewFactory.swift
│   │   ├── Runner-Bridging-Header.h
│   │   └── SceneDelegate.swift
│   ├── Runner.xcodeproj/
│   │   └── project.pbxproj
│   ├── Runner.xcworkspace/
│   ├── RunnerTests/
│   └── .gitignore
├── lib/
│   ├── main.dart
│   └── native_platform_view.dart
├── screenshots/
│   ├── android/
│   └── ios/
├── test/
│   └── widget_test.dart
├── .gitignore
├── .metadata
├── analysis_options.yaml
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

| File | Responsibility |
| --- | --- |
| `lib/main.dart` | Starts Flutter and defines the single message screen. The screen's state owns its `TextEditingController` and the Dart side of the active view channel. |
| `lib/native_platform_view.dart` | Selects `AndroidView` or `UiKitView`, reserves finite space for the native view, and supplies the shared initial message. |
| `test/widget_test.dart` | Simulates each platform's creation and channel requests. Both variants check view bounds, the initial payload, readiness, text exchange, error replies, and Dart handler cleanup. |
| `MainActivity.kt` | Hosts Flutter with `FlutterActivity`, gets the engine's messenger, and registers the Android factory. |
| `NativeTextView.kt` | Owns the native Android controls and handles runtime messages for that view. Its `getView()` returns the same root throughout the instance's lifetime. |
| `NativeViewFactory.kt` | Defines the view type and creation codec and supplies the initial message and view-specific channel to each new `NativeTextView`. |
| `AndroidManifest.xml` | Declares the launcher activity and requests window resizing for the soft keyboard. |
| `android/settings.gradle.kts` and `android/app/build.gradle.kts` | Locate the Flutter Gradle plugin, declare the Android app, and set its SDK and JVM options. The wrapper properties pin Gradle. |
| `AppDelegate.swift` and `SceneDelegate.swift` | Use the template's Flutter application and scene lifecycle. The app delegate registers generated plugins and the UIKit view factory when Flutter initializes the implicit engine. |
| `NativeTextView.swift` | Implements `FlutterPlatformView` and owns the UIKit controls and the iOS side of the message channel. Auto Layout positions the controls inside the root. |
| `NativeViewFactory.swift` | Implements `FlutterPlatformViewFactory`, selects the creation-argument codec, and supplies the frame, decoded initial message, and channel to the UIKit view. |
| `Info.plist` and `project.pbxproj` | Configure the iOS app and scene lifecycle, bundle identifier, and deployment target. |
| `pubspec.yaml` and `pubspec.lock` | Declare the SDK and dependencies and record their resolved versions. Retain the lockfile to reproduce dependency resolution. |
| `analysis_options.yaml` | Enables the Flutter lint rules and leaves build output and native sources to their own tooling. |

The Dart sources, native sources, and platform build settings are editable project files. The Xcode project explicitly lists Swift files under the Runner target's **Compile Sources** build phase. Adding a file to the Runner directory also requires adding it to that target. Flutter regenerates machine-specific files such as `android/local.properties`, `ios/Flutter/Generated.xcconfig`, and `.dart_tool/package_config.json` from the local environment and project configuration.

## Architecture

`MainApp` supplies Material defaults. `MessageScreen` owns the Flutter text editor and the Dart handler for the current native view. `NativePlatformView` selects the native widget and reserves its layout rectangle. The host engine runs Dart, renders the Flutter widgets, coordinates native view composition, and provides the messenger both sides use.

```mermaid
flowchart LR
    subgraph Dart["Flutter screen"]
        Screen["MessageScreen and TextEditingController"]
        Embed["NativePlatformView"]
        Screen --> Embed
    end
    Engine["Host FlutterEngine"]
    Embed -->|"AndroidView or UiKitView"| Engine
    Engine -->|"Resolve registered type"| Factory["Kotlin or Swift NativeViewFactory"]
    Factory -->|"Build one instance"| Native["NativeTextView and its native controls"]
    Engine -->|"Compose native view into its Flutter layout slot"| Native
    Screen <-->|"Method calls through the engine messenger"| Native
```

The screen state and native view instance can each update their own editor directly. This keeps the demo to a screen, an embedding widget, and native factory and view classes on each platform. The app uses local state and the template's standard hosts, which keep the lifecycle and message boundaries visible.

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

## Android composition modes

| Approach | How the frame is composed | Trade-offs and when to consider it |
| --- | --- | --- |
| Texture Layer Hybrid Composition (TLHC) | The Android view is hosted in the native hierarchy and its output is drawn into a texture that Flutter composites. | A good starting point for standard widgets. Flutter can transform the resulting texture, but fast native scrolling can expose jank. Surface-backed views can need a fallback. |
| Hybrid Composition (HC) | Android composes the native view and Flutter surfaces in the Android view hierarchy. | Helps when a native SDK needs a `SurfaceView`, accurate platform layering, or native accessibility fidelity. Flutter rendering can compete with platform work because the raster and platform workloads share a thread. Extra frame copies on older Android versions increase the cost. |
| Virtual Display (VD) | The Android view is hosted on an off-screen virtual display, and Flutter presents that output as a texture. | The older texture-backed approach remains available as a fallback. Extra buffers cost memory and can add latency or scrolling jank. Input and accessibility behavior need particular attention when a view moves to a separate display. |

```mermaid
flowchart TD
    AndroidView["AndroidView via initAndroidView"] -->|"When supported"| TLHC["Texture Layer Hybrid Composition"]
    AndroidView -->|"Texture-layer fallback"| VD["Virtual Display"]
    Surface["initSurfaceAndroidView"] -->|"When supported"| TLHC
    Surface -->|"Texture-layer fallback"| HC["Hybrid Composition"]
    Explicit["initExpensiveAndroidView"] -->|"Request HC directly"| HC
```

Flutter 3.50 uses the first path for this project's `AndroidView`. Standard `LinearLayout`, `TextView`, `EditText`, and `Button` controls fit TLHC, and the tested emulator reported native view-hierarchy hosting with the SurfaceProducer backend. Android's `TextureView` is a concrete View that displays content from a surface texture. It is separate from Flutter's composition strategy. A `SurfaceView` presents content on a separate surface, which can bypass ordinary view drawing. If a third-party view uses a surface, verify rendering, clipping, focus, and accessibility on the target devices before choosing the controller. [Flutter Android composition guide](https://docs.flutter.dev/platform-integration/android/platform-views) · [initAndroidView](https://api.flutter.dev/flutter/services/PlatformViewsService/initAndroidView.html) · [initSurfaceAndroidView](https://api.flutter.dev/flutter/services/PlatformViewsService/initSurfaceAndroidView.html) · [Android TextureView](https://developer.android.com/reference/android/view/TextureView) · [Android SurfaceView](https://developer.android.com/reference/android/view/SurfaceView)

Hybrid Composition++ (HCPP) is a newer, optional Android path for compatible API 34+ devices with Impeller on Vulkan. It improves synchronization between native layers and Flutter. The demo uses the default controller and tests on an OpenGLES emulator. Measure scrolling and animation on representative hardware when considering a different mode. For rapidly moving native content that can be frozen temporarily, a snapshot can reduce the cost of an animation. [Flutter Android Platform View performance and HCPP](https://docs.flutter.dev/platform-integration/android/platform-views)

## iOS view embedding

On iOS, `NativePlatformView` selects `UiKitView` with the same registered type string and reuses the same bounded slot below the Flutter controls. The engine resolves the Swift factory asynchronously and integrates the returned root `UIView` into the iOS view hierarchy. Flutter calls this approach hybrid composition on iOS. The native view retains its UIKit controls and layout while Flutter lays out the surrounding screen. [UiKitView widget](https://api.flutter.dev/flutter/widgets/UiKitView-class.html) · [iOS composition guide](https://docs.flutter.dev/platform-integration/ios/platform-views)

`NativeTextView` pins the vertical stack to the top and sides of the root using Auto Layout. The label wraps when space is tight. The `UITextField` uses UIKit's single-line editor. UIKit is ready to receive taps after the view is embedded, and the outer Flutter scroll view can expose controls when the keyboard reduces the available height.

The iOS embedder layers the UIKit view with Flutter-rendered content. Flutter can apply many transforms, clips, and opacity to the slot, while the embedded controls still participate in UIKit focus and accessibility. Views with overlapping Flutter content can add composition work. `ShaderMask` and `ColorFiltered` are unsupported for iOS Platform Views, and `BackdropFilter` has documented limitations. Complex clipping and animation deserve device profiling. [Flutter iOS composition limits](https://docs.flutter.dev/platform-integration/ios/platform-views#composition-limitations)

## Gestures, keyboard, and focus

Flutter resolves competing gestures in its gesture arena. The platform widgets use their default empty gesture recognizer set, so a complete sequence can reach the native view if another recognizer does not claim it. In this screen, a tap can focus either editor while the outer Flutter scroll view can claim a vertical drag. An SDK view with its own pan gestures may need a recognizer configuration that deliberately balances the native interaction and parent scrolling. [Flutter gesture arena](https://docs.flutter.dev/ui/interactivity/gestures) · [AndroidView gestures](https://api.flutter.dev/flutter/widgets/AndroidView-class.html) · [UiKitView gestures](https://api.flutter.dev/flutter/widgets/UiKitView-class.html)

Flutter's field uses `TextEditingController` and the Flutter text input connection. `EditText` uses Android's input method, and `UITextField` becomes UIKit's first responder. The Android activity requests `adjustResize`, and Flutter's `Scaffold` can reduce the body viewport when the keyboard appears. The scroll view lets the user reach both sections while the native slot continues to have finite dimensions. Sending updates the existing editors and leaves focus with the current input.

Each platform input has its own accessibility label or hint, together with the visible instruction and a send control. Native accessibility can change with composition mode, clipping, and overlapping views. Test a real screen with TalkBack and VoiceOver if accessibility behavior matters to its release. In a `ListView`, wrapping each native item in bounded constraints is still required. Keys help preserve identity when elements are retained. Items removed by lazy list lifecycle can recreate their native views, so persist meaningful content outside disposable view instances when needed. Many native views can raise memory, rendering, and input costs.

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

The channel name is `com.dharam.platform_view_demo/native_text_view/<viewId>`. Flutter assigns the ID when it creates a Platform View. The Android and iOS factories receive the ID as a creation argument, and Dart receives it in `onPlatformViewCreated`. A per-view name lets multiple instances use the same method contract without replacing each other's handlers or sending a message to the wrong text field.

On Android, `MainActivity` gets the `BinaryMessenger` from the host engine's `DartExecutor`. On iOS, `AppDelegate` gets the `FlutterBinaryMessenger` from the engine bridge's plugin registrar. The messengers carry binary messages between Dart and the host platform. The default standard method codec encodes each method name and its arguments and decodes the success or error reply. Each app uses the engine already shared by the Flutter screen and its embedded view. [Dart MethodChannel API](https://api.flutter.dev/flutter/services/MethodChannel-class.html) · [Android MethodChannel API](https://api.flutter.dev/javadoc/io/flutter/plugin/common/MethodChannel.html) · [iOS FlutterMethodChannel API](https://api.flutter.dev/ios-embedder/interface_flutter_method_channel.html)

### Method contract

| Method | Direction | Arguments | Success result | Purpose |
| --- | --- | --- | --- | --- |
| `initialize` | Flutter → native | `null` | `null` | Confirm that Dart installed its receiver and enable the native send button. Preserve both fields. |
| `setMessage` | Flutter → native | `String` | `null` | Set the text of the existing native field. |
| `onMessageSubmitted` | Native → Flutter | `String` | `null` | Set the value of the existing Flutter field. |

The two message methods accept empty strings. An incorrect argument type returns `invalid_arguments`. An unknown method receives an unimplemented reply, represented by `MissingPluginException` when Dart calls an unavailable native method. Dart shows a brief error if a call on the active channel fails. Kotlin and Swift log reply failures without recording the submitted text.

### Startup and message flow

```mermaid
sequenceDiagram
    participant D as Flutter message screen
    participant E as Flutter engine
    participant N as Kotlin or Swift NativeTextView
    D->>E: AndroidView or UiKitView requests a native view
    E->>N: Build view through the registered factory
    N->>N: Register native handler during construction
    N-->>E: Factory returns view with handler installed
    E-->>D: Creation callback provides view ID
    D->>D: Register Dart handler for the same ID
    Note over D,N: Runtime calls use the per-view MethodChannel
    D->>N: initialize(null)
    N->>N: Enable Send to Flutter
    N-->>D: Success enables Send to Native
    alt Android
        D->>N: setMessage(text) when Send to Native is tapped
        N->>N: Update the existing EditText
        N-->>D: null
        N->>D: onMessageSubmitted(text) from the click listener
        D->>D: Update the existing TextEditingController
        D-->>N: null
    else iOS
        D->>N: setMessage(text) when Send to Native is tapped
        N->>N: Update the existing UITextField
        N-->>D: null
        N->>D: onMessageSubmitted(text) from the target-action selector
        D->>D: Update the existing TextEditingController
        D-->>N: null
    end
```

The factory installs the native receiver before Flutter reports creation. Dart installs its receiver before calling `initialize`, so an immediate native tap has a Dart handler ready. Dart awaits the acknowledgement before enabling its own send button. Both platforms handle the default channel callbacks on their main thread and update their own native text field there. For the reverse direction, Android's click listener reads `EditText.text`, and the iOS button's target-action selector reads `UITextField.text`. Both call `onMessageSubmitted` on the same channel. Dart updates its controller on the app's isolate.

### Identity and cleanup

The platform widget stays in the same tree position as readiness or the field contents change. Its controller and view therefore survive ordinary Flutter rebuilds. Removing the screen clears the Dart handler before disposing the text controller. Android's `PlatformView.dispose()` clears both its click listener and channel handler. On iOS, the channel closure captures the view weakly, so the messenger cannot keep it alive. Automatic Reference Counting (ARC) calls `deinit` when the final strong reference is released, and the view removes its handler there. The native reply handlers on both platforms can report delivery errors without retaining an instance. Before changing readiness or reporting an error, Dart checks that the screen is mounted and the reply belongs to its current channel.

```mermaid
flowchart TD
    Remove["Remove the demo screen"] --> Engine["Flutter disposes its platform controller"]
    Remove --> Screen["Screen removes Dart handler and disposes text controller"]
    Engine --> Android["Android calls PlatformView.dispose"]
    Engine --> IOS["iOS releases the Platform View"]
    Android --> AHandler["Remove click listener and method handler"]
    IOS --> Deinit["ARC runs deinit on last release"]
    Deinit --> IHandler["Remove method handler"]
```

## Setup

### Verified toolchain and dependencies

| Component | Version or setting |
| --- | --- |
| Flutter and Dart | Flutter 3.50.0 stable and Dart 3.14.0 |
| Dart packages | `material_ui` 1.14.0, `flutter_lints` 6.0.0, and `flutter_test` from the SDK |
| Android build | Gradle 9.5.0, Android Gradle Plugin 9.3.1, Kotlin plugin version 2.4.20 in the template settings, and JDK 17.0.14 |
| Android SDK settings | Minimum API 24, compile and target API 36, and NDK setting 28.2.13676358 from Flutter 3.50.0 |
| iOS build | Xcode 27.3, Apple Swift 6.4.4 in Swift 5 language mode, iOS 27.3 simulator runtime, and iOS 15.0 deployment target |

The Flutter 3.50 template supplies `material_ui` for standard Material widgets. Android uses AndroidX and keeps its template compatibility flags `android.newDsl=false` and `android.builtInKotlin=false`. The wrapper properties pin Gradle. Flutter supplies the SDK settings and app version and restores local wrapper files when needed. Java and Kotlin target JVM 17. Debug signing is sufficient for running locally. Distribution signing requires separate keys. [Flutter's Android Kotlin migration guide](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin)

On iOS, `Info.plist` declares a single scene through `SceneDelegate`, the launch storyboard, and the app identity and version variables supplied by Xcode and Flutter. The two `.xcconfig` files import Flutter's generated build settings for Runner. The app uses UIKit and the Flutter framework supplied by the SDK. CocoaPods 1.16.2 was installed on the verification machine. The simulator build completed with no Podfile.

### Clone and run

Install Flutter and the toolchain for the platform you want to run. Android requires the Android SDK and a device or emulator. iOS requires macOS with Xcode and an iOS device or simulator. A physical iOS device also needs development signing. [Flutter installation guide](https://docs.flutter.dev/install)

```bash
git clone https://github.com/dharambudh1/flutter-platform-view-demo.git
cd flutter-platform-view-demo
flutter doctor -v
flutter pub get
flutter devices
flutter run -d DEVICE_ID
```

Replace `DEVICE_ID` with the Android or iOS ID from `flutter devices`. `flutter doctor -v` reports toolchain and SDK details. `flutter pub get` resolves packages and creates Dart's local package configuration. Use the following commands if you only need build artifacts:

```bash
flutter build apk --debug
flutter build ios --simulator --debug
```

### Reproduce the empty scaffold

Run this command in the parent directory to generate the original starter. The checked-in app files add the message screen and widget test.

```bash
flutter create --template=app --platforms=android,ios --android-language=kotlin \
  --org=com.dharam --empty \
  --description='A Flutter Platform Views demo for Android and iOS.' \
  flutter_platform_view_demo
```

The platform list limits the generated host projects to Android and iOS. The empty template skips the default counter. Kotlin and Swift are the generated native host languages, and the Android template uses Gradle Kotlin DSL. Add `--offline` when the required packages are already available in your pub cache.

### Implementation order

1. Add the native control hierarchies in [NativeTextView.kt](android/app/src/main/kotlin/com/dharam/flutter_platform_view_demo/NativeTextView.kt) and [NativeTextView.swift](ios/Runner/NativeTextView.swift). Include the Swift source in Runner's **Compile Sources**.
2. Add the factories in the matching platform directories. Register the Android factory inside [MainActivity.kt](android/app/src/main/kotlin/com/dharam/flutter_platform_view_demo/MainActivity.kt) and the iOS factory inside [AppDelegate.swift](ios/Runner/AppDelegate.swift). The type string must match across both registrations and Dart.
3. Select the platform widget and give it finite bounds in [native_platform_view.dart](lib/native_platform_view.dart). Pass the initial message using `creationParams` and matching codecs. Consume the decoded message in each native factory.
4. Wire the channel in [main.dart](lib/main.dart) and the native view classes. Derive its name from the instance ID, install both handlers, and use the readiness acknowledgement before enabling sends. Clear handlers on disposal.

The host SDKs, registration, matching identifiers, finite layout constraints, matching codecs, and lifecycle cleanup are required for this demo. Emulator screenshots and additional device profiles are optional verification tools.

## Verification

```bash
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
```

| Check | Result |
| --- | --- |
| Static analysis | Passed with no issues |
| Flutter widget tests | Both platform variants passed for the creation request, encoded initial payload, finite bounds, readiness, two-way Unicode and empty input, error cases, and Dart handler cleanup. |
| Android factory registration | The app built and launched with the startup registration check enabled. |
| Android 17, API 37 emulator | Both sections rendered together. Both fields accepted independent text, and tapping the native field moved focus to it with the soft keyboard shown. Tapping the disabled native button left both fields unchanged. The engine logged view-hierarchy hosting with the SurfaceProducer backend. |
| Android creation parameters | A cold launch showed `Hello from Flutter` in the native field and an empty Flutter field. The native field accepted an edit and kept it when focus moved to Flutter. Missing and malformed payloads were not exercised on the emulator. |
| iPhone 18 Pro simulator, iOS 27.3 | Runner built and launched. A capture showed both sections together. Local XCTest UI checks used a temporary harness under the ignored build directory. |
| iOS creation parameters | A local XCTest UI check verified that a fresh launch showed `Hello from Flutter` in the UIKit field and accepted an edit. Missing and malformed payloads were not exercised on the simulator. |
| Android MethodChannel | Repeated sends passed in both directions on the Android 17 emulator with the soft keyboard open. Cases included the two Hello messages, empty messages clearing the receiving field, and multiline text with punctuation. |
| iOS MethodChannel | The simulator UI test passed repeated sends in both directions, including punctuation and empty messages. It verified keyboard visibility when editing each field, and both buttons were reachable with the keyboard open. |
| Native Unicode and error replies | A temporary diagnostic entry point used the real Android and iOS factories and channels. `café — 日本語 👋` reached the native field and returned through the native send button. Both native handlers rejected invalid arguments and returned an unimplemented reply for an unknown method. |
| Rebuild and disposal | The same diagnostic retained the first instance and its Unicode value through a Flutter rebuild on both platforms. Removing the view stopped replies on the old ID, and the replacement got a new ID, a working channel, and the original creation text. |

### Manual check

1. Start a fresh instance on Android or iOS. Both sections should be visible, the Flutter field should be empty, and the native field should say `Hello from Flutter`.
2. Enter a different message in Flutter and tap **Send to Native**. The native field should display exactly that message. Edit the native field and tap **Send to Flutter** to verify the reverse direction.
3. Keep the keyboard open while switching fields and sending again. Use punctuation and text such as `café — 日本語 👋`. Send an empty field to clear the other side. For native multiline editing, use Android's `EditText`.
4. While running with `flutter run`, press `r` to hot reload without removing the embedding widget. Both editors should preserve their contents. On removal and recreation, expect a new view ID and the original creation message.

The checked-in widget test runs both platform variants against simulated native responses. The temporary device harnesses exercised the production native handlers in the emulator and simulator. The verification table distinguishes device results from Dart-side assertions.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Android or iOS reports an unregistered view type | Verify that the native registration runs for the active engine and the strings match `NativePlatformView.viewType`. On iOS with `UIScene`, use the implicit-engine hook. Stop and relaunch after changing native registration. |
| `MissingPluginException` when sending | Confirm that the channel contains the current view ID, the method name matches, and Dart sends only after `onPlatformViewCreated` and the readiness acknowledgement. An unknown method intentionally produces an unimplemented reply. |
| `invalid_arguments` or blank initial field | Runtime methods expect a raw string, except `initialize`, which expects null. One-time creation expects a map containing a string at `initialMessage`. Check both codec selections and the key spelling. |
| Blank, clipped, or unbounded native section | Check the platform branch and native registration first. Then check the embedding bounds, native layout constraints, and clipping. Give any scrollable parent a finite native slot along the scrolling axis. |
| Taps, drags, or focus reach the wrong control | Verify which Flutter gesture recognizer wins, inspect the native field's focus, and check if the soft keyboard resized the viewport. Try scrolling the outer screen before changing the default gesture configuration. |
| Text or handler appears stale after a view was replaced | Check the view IDs, keep the channel scoped to the active instance, and remove stale handlers on both sides. In Swift, confirm the handler captures the view weakly so ARC can release it. |
| Android build tools disagree | Run `flutter doctor -v` and compare the JDK and installed SDK with the verified table. Use the Gradle wrapper and preserve the template's compatibility settings. |
| Xcode builds Runner but skips a new Swift class | Add the source to Runner's **Compile Sources**. Check `Info.plist` and `SceneDelegate` when the iOS registration hook fails to run. |
| No devices or widget tests report a socket error | Run `adb devices -l` or `xcrun simctl list devices available` in a local terminal. During verification, the sandbox initially blocked ADB and simulator access and prevented the widget test runner from binding to loopback. Running with local service access resolved those failures. |

## Related APIs and use cases

`MethodChannel` fits named requests with replies, such as replacing a field value. `EventChannel` fits a stream of native events with subscription and cancellation. `BasicMessageChannel` exchanges discrete values through a chosen codec without named method dispatch. Pigeon generates typed Dart and host interfaces, which can help when an app grows beyond a small handwritten method contract. This demo implements `MethodChannel` and a creation codec. [Flutter platform channels](https://docs.flutter.dev/platform-integration/platform-channels) · [Pigeon](https://pub.dev/packages/pigeon)

| Use case | Where a Platform View helps |
| --- | --- |
| Google Maps and native WebViews | Embed a native map or web renderer and expose its controls or events through the wrapper. |
| Video players and camera previews | Host a native player or preview when the SDK supplies a view, then choose a composition path that supports its surface. A texture may also suit content that needs only rendering. |
| Payments and advertising | Display a native payment form or ad view from the provider inside Flutter. Treat SDK lifecycle, focus, and view sizing as integration requirements. |
| Documents and existing native UI | Reuse a native PDF or document viewer, custom editor, or legacy UI component that already implements native interaction and accessibility. |
| Third-party view SDKs and gradual migration | Wrap a native SDK view in Flutter while moving the surrounding feature. If an existing native app still hosts Flutter screens, Add-to-App can manage that application-level embedding. |

A reusable plugin can move factory registration into its Android and iOS plugin entry points and expose a Dart widget to client apps. Jetpack Compose content can be hosted in an Android `ComposeView`, and SwiftUI content can be hosted through UIKit with `UIHostingController`. In both cases, the platform adapter owns the extra lifecycle and layout rules. [Flutter plugin development](https://docs.flutter.dev/packages-and-plugins/developing-packages) · [Compose in Views](https://developer.android.com/develop/ui/compose/migrate/interoperability-apis/compose-in-views) · [UIHostingController](https://developer.apple.com/documentation/swiftui/uihostingcontroller)

## Interview preparation

### Embedding and registration

1. **What are Flutter Platform Views?** A way for a Flutter widget to reserve a rectangle for a view rendered by Android or UIKit.
2. **Why are Platform Views needed?** They reuse native UI that Flutter cannot directly draw, including SDK widgets with native rendering or input requirements.
3. **How do they differ from Add-to-App?** Platform Views put native UI inside a Flutter screen. Add-to-App puts Flutter inside an existing native application.
4. **What is `AndroidView`?** A Flutter widget that creates a registered Android view and gives its controller a place in the Flutter layout.
5. **What is `UiKitView`?** A Flutter widget that asynchronously creates a registered UIKit view and embeds it in a bounded Flutter slot.
6. **What is `PlatformView` on Android?** The engine-facing interface that supplies the root Android `View` and a `dispose()` hook.
7. **What is `PlatformViewFactory`?** The object Android's embedding asks to create a view instance using its context, ID, and decoded arguments.
8. **What is `PlatformViewRegistry`?** The Android engine's mapping from a string view type to a factory.
9. **What is `FlutterPlatformView`?** The iOS protocol whose `view()` method exposes the actual `UIView` to the embedder.
10. **What is `FlutterPlatformViewFactory`?** The iOS protocol for constructing instances with a frame and ID. It can supply a codec for creation arguments.
11. **How do you register a view?** Register the Android factory with the engine in `configureFlutterEngine`. On this iOS template, register using the engine bridge's registrar in `didInitializeImplicitFlutterEngine`.
12. **How does Flutter create a native view?** The platform widget requests a registered type with an assigned ID. The engine resolves the factory, builds the instance, and composes the returned root in the Flutter layout.
13. **What is a view type identifier?** The stable string key shared by Dart and the native registration.
14. **What is a Platform View ID?** The numeric identifier Flutter assigns to an individual view at creation.
15. **How do the two identifiers differ?** The type key tells the engine which factory to use. The ID distinguishes instances from that factory.

### Data and communication

16. **What are `creationParams`?** Optional values transmitted with the creation request, such as the native field's initial text.
17. **What is `StandardMessageCodec`?** A binary codec for supported values such as strings, numbers, typed buffers, lists, and maps. The native factory uses its platform counterpart.
18. **How do creation parameters and `MethodChannel` differ?** Creation parameters configure a new view. Method calls operate on an existing view and return a success, error, or unimplemented reply.
19. **How do you communicate with embedded UI?** Pass initialization data into the factory, then install Dart and native message handlers for runtime changes.
20. **Why scope the channel to the view ID?** Each instance can have a separate handler and its own state, even when multiple views use the same factory type.
21. **How do you support multiple embedded instances?** Give each widget a stable identity, use the assigned ID for its channel, and handle each instance's creation and disposal independently.

### Composition, performance, and interaction

22. **What is Hybrid Composition?** Android's view hierarchy composites the native view and Flutter surfaces. Native fidelity can come with a greater cost to the Flutter frame pipeline.
23. **What is Texture Layer Hybrid Composition?** An approach that draws the hosted native view's output into a texture so Flutter can composite it with its scene.
24. **What is Virtual Display composition?** A separate Android virtual display renders the native view off-screen, and Flutter consumes its output as a texture. It remains a fallback for some texture-based integrations.
25. **How do Android composition approaches differ?** They place native rendering in different parts of the pipeline, changing surface compatibility, buffering, synchronization, accessibility, and scrolling behavior. See [Android composition modes](#android-composition-modes).
26. **How are Platform Views rendered on iOS?** The embedder inserts the real `UIView` into the UIKit hierarchy and composites it with Flutter's layers.
27. **What are the performance limitations?** Extra views, textures, buffers, and synchronization can increase memory use and frame costs. Profile the real screen on devices that represent the target audience.
28. **How do they affect Flutter rendering?** The engine must coordinate the native rendering with Flutter's transforms, clips, and layer ordering. The composition strategy affects the cost and effects available.
29. **How do Platform Views receive gestures?** Their recognizers participate in Flutter's gesture arena. With the default empty set, the native view receives a sequence when another Flutter recognizer leaves it unclaimed.
30. **How do you resolve gesture conflicts?** Decide who owns each motion, then configure recognizers or adjust parent scrolling. Prefer targeted recognizers that preserve the surrounding app's expected input.
31. **How do you manage keyboard and focus?** Let each native editor use its own input system, reserve space for keyboard insets, and test switching between Flutter and the native editor.
32. **How do Platform Views behave inside `ListView`?** Each item still needs bounds. Lazy removal can dispose a native view, so put persistent data outside it and profile the cost of many instances.
33. **What happens to accessibility?** Native controls retain platform semantics, but composition, layering, and Flutter semantics can affect reading order and reachability. Verify with TalkBack and VoiceOver.

### Lifecycle and engineering decisions

34. **How do you manage a Platform View's lifecycle?** Maintain stable widget identity, scope resources to the created instance, and remove callbacks when the screen or view is disposed.
35. **What happens on disposal?** Flutter removes its platform controller, Android calls `dispose()`, and iOS releases the view so ARC can run `deinit`. The old instance's channel should stop receiving calls.
36. **How do you prevent leaks?** Remove registered callbacks. Use weak captures where a messenger-owned closure could retain its native view. Keep native acknowledgements independent of the view.
37. **How do you clean up method handlers?** Pass null or nil to the handler setter from Dart's `dispose`, Android's `dispose()`, and Swift's `deinit`. Use mounted and identity checks for late replies.
38. **How do you avoid initialization races?** Install the native receiver before the factory returns, then install Dart's receiver after the creation callback and exchange an explicit readiness acknowledgement.
39. **What happens on a Flutter rebuild?** With the embedding widget in the same tree slot and type, Flutter can retain its platform controller. Removing it and creating a new instance assigns a new ID.
40. **Can you embed Jetpack Compose?** Yes. Return a `ComposeView` from the Android Platform View and handle composition lifecycle and disposal.
41. **Can you embed SwiftUI?** Yes. Host it with a UIKit `UIHostingController` and manage controller containment and lifecycle when required.
42. **How can maps or WebView plugins use native views?** Their plugin entry points can register platform factories, with a Dart widget exposing configuration and callbacks. Surface or texture details vary by plugin.
43. **When should you avoid Platform Views?** Prefer Flutter widgets when they provide the same functionality and the feature benefits from frequent animation, scrolling, or uniform cross-platform behavior.
44. **What are the alternatives?** Flutter widgets, custom painting, or textures for output such as video. Use a method channel without an embedded view for native functionality that has no onscreen controls.
45. **Why were these decisions made here?** The standard hosts demonstrate registration clearly. Bounded platform widgets, a one-time payload, and one per-view channel demonstrate the core mechanics without adding app architecture layers.
46. **How would you diagnose a race or a stale reply?** Log the view ID and method name, trace when each handler is installed or removed, and reproduce with a creation or disposal test that observes acknowledgements.
47. **What would you measure before deploying a list of native content?** Profile frame time, memory, scroll behavior, native focus, and accessibility on both low- and high-end devices. Compare the rendering strategies supported by the content.

## Scope and follow-up ideas

The app demonstrates one Platform View per screen on Android and iOS. Android provides multiline native editing. UIKit uses a single-line `UITextField`. The tests used emulated or simulated devices and covered the message flows in [Verification](#verification). Physical devices, large accessibility text sizes, screen readers, alternative composition paths, and malformed creation payloads remain outside the recorded verification.

Possible extensions include a second instance for comparing channel isolation, device profiling with a surface-backed view, or reusable plugin packaging. Maps, camera, payments, Compose, SwiftUI, and the additional channel APIs appear here as discussion topics.

## References and related project

- [Flutter Platform Views on Android](https://docs.flutter.dev/platform-integration/android/platform-views)
- [Flutter Platform Views on iOS](https://docs.flutter.dev/platform-integration/ios/platform-views)
- [Flutter Add-to-App](https://docs.flutter.dev/add-to-app)
- [Flutter platform channels](https://docs.flutter.dev/platform-integration/platform-channels)
- [Flutter SDK archive](https://docs.flutter.dev/install/archive)
- Dharam's companion project demonstrates embedding Flutter in native apps. [Flutter Add-to-App demo](https://github.com/dharambudh1/flutter-add-to-app-demo)

Author [Dharam](https://github.com/dharambudh1). The repository is published without a license file.
