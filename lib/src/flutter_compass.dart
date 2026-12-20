import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'compass_event.dart';

/// Gives access to the device compass.
///
/// The heading varies from 0 to 360, 0 being north.
class FlutterCompass {
  static final FlutterCompass _instance = FlutterCompass._();

  /// Returns the shared instance. All members are static, so this exists only
  /// for compatibility with `flutter_compass`.
  factory FlutterCompass() => _instance;

  FlutterCompass._();

  /// The channel that streams compass readings from the platform.
  @visibleForTesting
  static const EventChannel eventChannel =
      EventChannel('agent44.ai/flutter_compass_plus/events');

  /// The channel for one-off calls to the platform.
  @visibleForTesting
  static const MethodChannel methodChannel =
      MethodChannel('agent44.ai/flutter_compass_plus/methods');

  static Stream<CompassEvent>? _stream;

  /// A broadcast stream of compass readings.
  ///
  /// The sensors start when the first listener subscribes and stop when the
  /// last one cancels, so the plugin reads no sensors until you listen.
  ///
  /// On devices without a compass, the stream emits one event whose
  /// [CompassEvent.heading] is `null`. On the web it is empty.
  static Stream<CompassEvent>? get events {
    if (kIsWeb) {
      return const Stream<CompassEvent>.empty();
    }
    return _stream ??= eventChannel.receiveBroadcastStream().map(
          (dynamic data) => CompassEvent.fromList(
            data == null ? null : (data as List).cast<double?>(),
          ),
        );
  }

  /// Whether the device has the sensors the compass needs.
  ///
  /// Checking does not start the sensors. Always `false` on the web.
  static Future<bool> isAvailable() async {
    if (kIsWeb) return false;
    final available = await methodChannel.invokeMethod<bool>('isAvailable');
    return available ?? false;
  }

  /// Sets the shortest time between two readings. The default is 32 ms.
  ///
  /// A longer interval saves battery and work when you don't need smooth
  /// animation. The platform may deliver readings less often than this, for
  /// example when the phone is still.
  static Future<void> setUpdateInterval(Duration interval) async {
    if (kIsWeb) return;
    if (interval.isNegative) {
      throw ArgumentError.value(interval, 'interval', 'must not be negative');
    }
    await methodChannel.invokeMethod<void>(
      'setUpdateInterval',
      interval.inMilliseconds,
    );
  }

  /// Clears the cached stream. For tests only.
  @visibleForTesting
  static void resetForTesting() => _stream = null;
}
