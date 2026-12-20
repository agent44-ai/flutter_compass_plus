# flutter_compass_plus

[![pub package](https://img.shields.io/pub/v/flutter_compass_plus.svg)](https://pub.dev/packages/flutter_compass_plus)

A Flutter compass for Android and iOS. The heading varies from 0 to 360, 0 being north.

This is a maintained fork of [flutter_compass](https://github.com/hemanthrajv/flutter_compass) by Hemanth Raj V, with the long-standing bugs fixed and Swift Package Manager support. It keeps the same `FlutterCompass` and `CompassEvent` API, so moving over takes one line.

## What's different from flutter_compass

- Headings are always between 0 and 360. No more negative values on Android or in landscape on iOS.
- `headingForCameraMode` now works on Android (it was always 0).
- iOS no longer sends a heading of -1 when true north isn't available (seen on iPhone 12 and later). It falls back to magnetic north.
- iOS sends the last known heading as soon as you listen, so a phone lying still gets a first reading.
- Android crash fixes: `ArrayIndexOutOfBoundsException` on devices that send extra sensor values, and NaN headings.
- No sensor reads at app launch. Sensors start only when you listen, which avoids privacy review rejections, and stop when you cancel or the app detaches (no more `FlutterJNI was detached` log floods).
- Android accuracy uses the sensor's own estimate when it has one, instead of `null`.
- New: `CompassEvent.needsCalibration`, `FlutterCompass.isAvailable()`, `FlutterCompass.setUpdateInterval()`, and bearing helpers for pointing at a place.
- Swift Package Manager and CocoaPods on iOS, a pure Swift plugin (fixes `flutter_compass-Swift.h not found`), and an Android build that works with AGP 8 and 9.

## Migrating from flutter_compass

1. In `pubspec.yaml`, replace `flutter_compass` with `flutter_compass_plus: ^1.0.0`.
2. Change the import:

   ```dart
   // Before
   import 'package:flutter_compass/flutter_compass.dart';
   // After
   import 'package:flutter_compass_plus/flutter_compass_plus.dart';
   ```

Everything else keeps working. If you added your own fix for negative headings, you can remove it.

## Usage

```dart
import 'package:flutter_compass_plus/flutter_compass_plus.dart';

final subscription = FlutterCompass.events?.listen((CompassEvent event) {
  final heading = event.heading; // null if the device has no compass
  if (event.needsCalibration) {
    // Ask the user to move the phone in a figure eight.
  }
});
```

### What's in a `CompassEvent`

| Field | Meaning |
| --- | --- |
| `heading` | Direction the top of the phone points, as if lying flat. Follows the screen orientation. `null` when the device has no compass. |
| `headingForCameraMode` | Direction the back camera points, for a phone held upright. Use it for camera or AR views. |
| `accuracy` | Estimated error in degrees, plus or minus. `null` when unknown. On Android without a sensor estimate it is 15, 30 or 45 for high, medium or low accuracy. |
| `needsCalibration` | `true` when the platform reports the compass needs calibrating. Readings still arrive, but may be far off. |

### Other calls

```dart
// Check for a compass without starting the sensors.
final hasCompass = await FlutterCompass.isAvailable();

// Fewer updates when you don't need smooth animation. The default is 32 ms.
await FlutterCompass.setUpdateInterval(const Duration(milliseconds: 250));
```

### Pointing at a place

```dart
// Bearing from the user to the Kaaba, for a Qibla compass.
final target = bearingBetween(userLat, userLon, 21.4225, 39.8262);
// Rotate a pointer by this many degrees, clockwise.
final pointer = relativeBearing(heading: event.heading!, bearing: target);
```

### True north and magnetic north

On iOS `heading` is relative to true north when the app has location permission, and to magnetic north otherwise. On Android it is relative to magnetic north. To correct an Android heading, get the magnetic declination for the user's location and call `magneticToTrueHeading(heading, declination)`.

## Setup

### iOS

No setup is needed for magnetic headings. For true north, request location permission (for example with [permission_handler](https://pub.dev/packages/permission_handler)) and add `NSLocationWhenInUseUsageDescription` to `Info.plist`.

The plugin supports both Swift Package Manager and CocoaPods, and needs iOS 13 or later.

### Android

No permissions are needed. The plugin needs Android 5.0 (API 21) or later.

### Web

`events` is an empty stream and `isAvailable()` returns `false`.

## Testing on a device

Simulators and emulators can't test a compass: the iOS simulator has no magnetometer, and the Android emulator only fakes sensor values. Run the example app on a real phone and turn around slowly; the dial should follow.

## Credits

Forked from [flutter_compass](https://github.com/hemanthrajv/flutter_compass) by Hemanth Raj V and its contributors, under the MIT licence. Some fixes build on community pull requests to the original repository, credited in the [changelog](CHANGELOG.md).
