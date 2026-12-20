import 'package:flutter/foundation.dart';

/// A single reading from the device compass.
@immutable
class CompassEvent {
  /// Creates a compass reading. Headings are normalised to `[0, 360)`.
  CompassEvent({
    double? heading,
    double? headingForCameraMode,
    this.accuracy,
    this.needsCalibration = false,
  })  : heading = normalizeHeading(heading),
        headingForCameraMode = normalizeHeading(headingForCameraMode);

  /// Builds an event from the list sent by the platform side:
  /// `[heading, headingForCameraMode, accuracy, needsCalibration]`.
  ///
  /// A `null` list means the device has no compass sensor, and gives an event
  /// whose [heading] is `null`.
  factory CompassEvent.fromList(List<double?>? data) {
    if (data == null || data.isEmpty) {
      return CompassEvent();
    }
    double? at(int i) => i < data.length ? data[i] : null;
    final accuracy = at(2);
    return CompassEvent(
      heading: at(0),
      headingForCameraMode: at(1),
      accuracy: accuracy == null || accuracy < 0 ? null : accuracy,
      needsCalibration: (at(3) ?? 0) > 0,
    );
  }

  /// The heading, in degrees from 0 to 360, of the top of the device, as if
  /// the device were lying flat with its screen facing up.
  ///
  /// Use this for a classic compass needle or a map that rotates under the
  /// user. It takes the current screen orientation into account, so the value
  /// is still right in landscape.
  ///
  /// `null` when the device has no compass sensor.
  ///
  /// On iOS this is relative to true north when the app has location
  /// permission, and to magnetic north otherwise. On Android it is relative to
  /// magnetic north; see [magneticToTrueHeading] to correct it.
  final double? heading;

  /// The heading, in degrees from 0 to 360, of the back of the device, where
  /// the camera points.
  ///
  /// Use this when the user holds the phone upright in front of them, as in an
  /// augmented reality or camera view.
  final double? headingForCameraMode;

  /// The estimated error of [heading], in degrees, plus or minus.
  ///
  /// On iOS this comes straight from Core Location. On Android it is the
  /// sensor's own estimate when it gives one, and otherwise a rough value from
  /// the sensor's accuracy status: 15 (high), 30 (medium) or 45 (low).
  /// `null` when the accuracy is unknown.
  final double? accuracy;

  /// Whether the platform reports that the compass needs calibrating.
  ///
  /// When this is `true`, ask the user to move the phone in a figure-eight
  /// motion. Headings are still delivered while it is `true`, but they may be
  /// far off.
  final bool needsCalibration;

  @override
  bool operator ==(Object other) =>
      other is CompassEvent &&
      other.heading == heading &&
      other.headingForCameraMode == headingForCameraMode &&
      other.accuracy == accuracy &&
      other.needsCalibration == needsCalibration;

  @override
  int get hashCode =>
      Object.hash(heading, headingForCameraMode, accuracy, needsCalibration);

  @override
  String toString() {
    return 'heading: $heading\nheadingForCameraMode: $headingForCameraMode'
        '\naccuracy: $accuracy\nneedsCalibration: $needsCalibration';
  }
}

/// Returns [degrees] wrapped into `[0, 360)`, or `null` when it is `null`,
/// NaN or infinite.
double? normalizeHeading(double? degrees) {
  if (degrees == null || !degrees.isFinite) return null;
  final wrapped = degrees % 360.0;
  // `%` on a tiny negative number can round up to exactly 360.
  return wrapped >= 360.0 ? 0.0 : wrapped;
}
