import 'dart:math' as math;

import 'compass_event.dart';

/// The initial bearing, in degrees from 0 to 360 clockwise from true north,
/// on the great-circle path from one point to another.
///
/// Use it to point at a place, such as the Qibla or a saved location:
///
/// ```dart
/// final target = bearingBetween(myLat, myLon, 21.4225, 39.8262);
/// final needle = relativeBearing(heading: event.heading!, bearing: target);
/// ```
double bearingBetween(
  double fromLatitude,
  double fromLongitude,
  double toLatitude,
  double toLongitude,
) {
  final phi1 = _radians(fromLatitude);
  final phi2 = _radians(toLatitude);
  final deltaLambda = _radians(toLongitude - fromLongitude);
  final y = math.sin(deltaLambda) * math.cos(phi2);
  final x = math.cos(phi1) * math.sin(phi2) -
      math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);
  return normalizeHeading(_degrees(math.atan2(y, x)))!;
}

/// How far, in degrees from 0 to 360 clockwise, a [bearing] lies from the
/// direction the device is facing ([heading]).
///
/// Rotate a pointer by this angle to make it point at the target.
double relativeBearing({required double heading, required double bearing}) {
  return normalizeHeading(bearing - heading)!;
}

/// Converts a heading relative to magnetic north into one relative to true
/// north, given the magnetic [declination] in degrees (east positive) at the
/// user's location.
///
/// Android reports magnetic headings. Get the declination from a geomagnetic
/// model, or from Android's `GeomagneticField`, to correct them.
double magneticToTrueHeading(double magneticHeading, double declination) {
  return normalizeHeading(magneticHeading + declination)!;
}

double _radians(double degrees) => degrees * math.pi / 180.0;
double _degrees(double radians) => radians * 180.0 / math.pi;
