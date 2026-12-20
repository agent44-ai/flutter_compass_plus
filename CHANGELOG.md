## 1.0.3

* README: the banner and footer images now show on pub.dev.

## 1.0.2

* README: images load from the repository, and the opening fork note and Credits section are removed.

## 1.0.1

First release as `flutter_compass_plus`, a maintained fork of `flutter_compass` 0.8.1.
Issue numbers refer to the original repository, hemanthrajv/flutter_compass.

Breaking for people moving from flutter_compass:
* The package is now `flutter_compass_plus`. Change the import to
  `package:flutter_compass_plus/flutter_compass_plus.dart`. The `FlutterCompass` and
  `CompassEvent` classes keep their names.
* Requires Dart 3, Flutter 3.10, iOS 13 and Android API 21.

Fixes:
* Headings are always in the range 0 to 360 on both platforms (#75, #91).
* Android: `headingForCameraMode` is calculated instead of always 0 (#69, #120, #48).
* iOS: falls back to the magnetic heading when the true heading is unavailable, instead of
  sending -1 (#111).
* iOS: sends the last known heading on listen, so a still phone gets a first reading (#78).
* Android: no more `ArrayIndexOutOfBoundsException` on devices that report extra sensor
  values (#121), and NaN headings are dropped (#109).
* Android: sensors are looked up and registered only while the stream has a listener, so
  nothing is read at app launch (#124), and they are released on cancel and on engine detach
  (#79, #24, #57). Builds on community PR #84.
* Android: accuracy uses the rotation vector's own estimate when present, and no longer starts
  out as "unreliable" (#46, #106).
* iOS: the plugin is pure Swift, which fixes `flutter_compass-Swift.h file not found`
  (#51, #100). Builds on community PR #122.
* iOS: device motion runs only while listening, and the heading follows the window scene's
  orientation instead of the deprecated status bar orientation.
* Android build: namespace always set, compileSdk 36, minSdk 21, no bundled Gradle wrapper;
  works with AGP 8 and 9 (#104, #117, #112, #72).

New:
* Swift Package Manager support, alongside CocoaPods (#126). Builds on community PRs #127
  and #128.
* `CompassEvent.needsCalibration` (#97, #81, #106).
* `FlutterCompass.isAvailable()` checks for a compass without starting sensors (#17).
* `FlutterCompass.setUpdateInterval()` (#96, #89). Builds on community PR #93.
* `bearingBetween`, `relativeBearing` and `magneticToTrueHeading` helpers for pointing at a
  place and correcting to true north (#16, #47, #40).
* Documentation for every `CompassEvent` field (#52).
* A new example app for current Flutter (#98, #82).
* An iOS privacy manifest.

## 0.8.1
* Bump the compileSdkVersion to 34 to support Android 14
* Support the AGP >= 8

## 0.8.0
* Add guard on web (Web always returns an empty stream)
* Heading accounts for orientation on iOS
* Unregister listeners when detaching engine on Android

## 0.7.0
* Updates Android Embedding
* Resolves deprecations warnings
* New Android Implementation supporting Sensor.TYPE_ROTATION_VECTOR and Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR.
* Fixes multiple listeners on stream
* Fixes for null safety

## 0.6.1
* Flutter Compass no more depends on RxDart

## 0.6.0
* Migrate to null safety

## 0.5.1

Android: 
* Remove roll from heading calculations
* Uses matrix reorientation to do a better job calculating heading "out the back of the phone"
iOS: 
* Use the device motion orientation matrix to compute heading out the back of the device. This is much like what is done on Android, and yields a more
stable and precise heading.
Dart:
* Add documentation to flutter_compass.dart.

## 0.5.0

**Breaking Change:** The `events` stream now gives you `CompassEvent` that consists of `heading`, `headingForCamera` and `accuracy`.

Android: Remove roll from heading calculations 

## 0.4.3

Use geomagnetic rotation sensor as fallback on Android

## 0.4.2+1

Minor fix

## 0.4.2

Updated rxDart to 0.24.0

## 0.4.1

Updated README.md

## 0.4.0

**Breaking change:** Uses magnetic heading by default for iOS.

Older versions used True heading and which caused deviations.

## 0.3.7

* Sensor check added on android. `null` is returned as direction when no sensor available.

## 0.3.6

* Upgrade `rxdart` version to `0.23.1` 

## 0.3.5

* Improve `README.md` 

## 0.3.4

* Add `dispose` method 

## 0.3.3

* Update `permission_handler` to 3.2.2
* Update `rxdart` to 0.22.3

## 0.3.2

* Android: The plugin will now remember the last read azimuth. This will be done
  across Isolates using a static variable. Additionally, the value is cached 
  _within_ the isolate with the introduction of a RxDart `BehaviorSubject`.
  Reading the current azimuth using `await FlutterCompass.events.first` will 
  therefore not hang anymore when th user has not moved the handset at all.
* Sample updated to cover the functional updates in Android.
* Added missing locatio permissions to the Android example which prevented the
  permission dialog from being shown.

## 0.3.1

* iOS: Remove permission request when Plugin is instantiated. Library users are
  responsible to request location permission by themselves.
* Request permission in the example directly.

## 0.3.0

* Replace kotlin code with simple java to reduce integration complexity

## 0.2.0

* Upgrade Android build components (Kotlin version)
  **Breaking change**. Migrate from the deprecated original Android Support
  Library to AndroidX. This shouldn't result in any functional changes, but it
  requires any Android apps using this plugin to [also
  migrate](https://developer.android.com/jetpack/androidx/migrate) if they're
  using the original support library.
* Upgrade iOS component to Swift 4.2

## 0.1.0

* Added example
* Added public api docs

## 0.0.3

* bug fixes

## 0.0.2

* Android emulator fix

## 0.0.1

* flutter compass plugin
