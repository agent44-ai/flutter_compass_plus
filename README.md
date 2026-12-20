> **A maintained fork of [flutter_compass](https://github.com/hemanthrajv/flutter_compass).** The original package by Hemanth Raj V hasn't had a release since 2024 and has dozens of open issues. We forked it to fix them, and [agent44](https://agent44.ai) will maintain this plugin going forward.

<img src="https://raw.githubusercontent.com/agent44-ai/flutter_compass_plus/main/doc/banner.png" alt="Flutter Compass Plus: a maintained Flutter compass with the old bugs fixed. Swap it in with one line.">

# flutter_compass_plus

[![pub package](https://img.shields.io/pub/v/flutter_compass_plus.svg)](https://pub.dev/packages/flutter_compass_plus)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**A Flutter compass that just works on Android and iOS.** Get the direction the phone is pointing, from 0 to 360 degrees, along with where the camera is facing, how accurate the reading is, and when the compass needs calibrating.

Already using `flutter_compass`? Change one import and your app keeps working, minus the bugs.

## Why flutter_compass_plus?

If you've shipped a compass with `flutter_compass`, you've probably hit one of these. They're all fixed here:

| You saw | Now |
| --- | --- |
| Negative headings on Android, or in landscape on iOS | Always between 0 and 360 |
| `headingForCameraMode` stuck at 0 on Android | The real camera heading |
| A heading of -1 on iPhone 12 and later | Falls back to magnetic north |
| No reading until the phone moves | The last known heading straight away |
| `ArrayIndexOutOfBoundsException` and NaN crashes | Fixed |
| App store privacy rejections for reading sensors at launch | Sensors start only when you listen |
| Thousands of `FlutterJNI was detached` log lines | Sensors stop when you cancel |
| `flutter_compass-Swift.h file not found` | Pure Swift plugin |
| No Swift Package Manager, AGP 8 build failures | SwiftPM and CocoaPods; AGP 8 and 9 |

Plus a few things the original never had: a calibration flag, an availability check, a configurable update rate, and helpers for pointing at a place.

## Quick start

```sh
flutter pub add flutter_compass_plus
```

```dart
import 'package:flutter_compass_plus/flutter_compass_plus.dart';

StreamBuilder<CompassEvent>(
  stream: FlutterCompass.events,
  builder: (context, snapshot) {
    final heading = snapshot.data?.heading;
    if (heading == null) return const Text('No compass on this device');
    return Transform.rotate(
      angle: -heading * math.pi / 180,
      child: Image.asset('assets/compass.png'),
    );
  },
);
```

That's it. No permissions are needed for a magnetic heading on either platform.

## Migrating from flutter_compass

1. In `pubspec.yaml`, replace `flutter_compass` with `flutter_compass_plus: ^1.0.1`.
2. Change the import:

   ```dart
   // Before
   import 'package:flutter_compass/flutter_compass.dart';
   // After
   import 'package:flutter_compass_plus/flutter_compass_plus.dart';
   ```

`FlutterCompass` and `CompassEvent` keep their names, so nothing else changes. If you wrote your own fix for negative headings, you can delete it.

## What's in a `CompassEvent`

| Field | What it tells you |
| --- | --- |
| `heading` | Where the top of the phone points, as if lying flat. Follows the screen orientation. `null` when the device has no compass. |
| `headingForCameraMode` | Where the back camera points, for a phone held upright. Use it for camera and AR views. |
| `accuracy` | Estimated error in degrees, plus or minus. `null` when unknown. On Android without a sensor estimate it's 15, 30 or 45 for high, medium or low accuracy. |
| `needsCalibration` | `true` when the platform says the compass needs calibrating. Readings keep coming, but may be far off. |

## Recipes

### Ask the user to calibrate

```dart
FlutterCompass.events?.listen((event) {
  if (event.needsCalibration) {
    showCalibrationHint(); // "Move your phone in a figure eight"
  }
});
```

### Check for a compass first

```dart
// Doesn't start the sensors.
if (!await FlutterCompass.isAvailable()) {
  // Hide the compass UI.
}
```

### Save battery with fewer updates

```dart
// The default is every 32 ms, which suits smooth animation.
await FlutterCompass.setUpdateInterval(const Duration(milliseconds: 250));
```

### Point at a place, like a Qibla compass

```dart
// Bearing from the user to the Kaaba.
final target = bearingBetween(userLat, userLon, 21.4225, 39.8262);

// Rotate a pointer this many degrees clockwise to aim it at the target.
final pointer = relativeBearing(heading: event.heading!, bearing: target);
```

### True north vs magnetic north

On iOS, `heading` is relative to true north when your app has location permission, and to magnetic north otherwise. On Android it's always relative to magnetic north. To correct it, get the magnetic declination for the user's location and call:

```dart
final trueHeading = magneticToTrueHeading(event.heading!, declination);
```

## Platform setup

| Platform | Setup | Minimum |
| --- | --- | --- |
| iOS | None for magnetic headings. For true north, request location permission (for example with [permission_handler](https://pub.dev/packages/permission_handler)) and add `NSLocationWhenInUseUsageDescription` to `Info.plist`. Works with Swift Package Manager and CocoaPods. | iOS 13 |
| Android | None. No permissions needed. | API 21 |
| Web | `events` is an empty stream and `isAvailable()` returns `false`. | |

## Testing on a device

Simulators and emulators can't test a compass. The iOS simulator has no magnetometer, and the Android emulator only fakes sensor values. Run the [example app](example) on a real phone and turn around slowly; the dial should follow you.

## Contributing

Found a bug or want a feature? [Open an issue](https://github.com/agent44-ai/flutter_compass_plus/issues). Pull requests are welcome.

## Credits

Forked from [flutter_compass](https://github.com/hemanthrajv/flutter_compass) by Hemanth Raj V and its contributors, under the MIT licence. Some fixes build on community pull requests to the original repository, credited in the [changelog](CHANGELOG.md).

## Maintained by agent44

<a href="https://agent44.ai"><img src="https://raw.githubusercontent.com/agent44-ai/flutter_compass_plus/main/doc/maintained-by-agent44.png" alt="Maintained by agent44. Proudly maintained by the team at agent44, AI agents that handle support inside your app."></a>

Proudly maintained by the team at [agent44](https://agent44.ai), AI agents that handle support inside your app.
