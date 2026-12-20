import 'package:flutter/services.dart';
import 'package:flutter_compass_plus/flutter_compass_plus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('normalizeHeading', () {
    test('wraps negative and large values into [0, 360)', () {
      expect(normalizeHeading(-90), 270);
      expect(normalizeHeading(-0.0), 0);
      expect(normalizeHeading(360), 0);
      expect(normalizeHeading(725), 5);
      expect(normalizeHeading(180), 180);
      expect(normalizeHeading(-1e-15), 0);
    });

    test('drops null, NaN and infinite values', () {
      expect(normalizeHeading(null), isNull);
      expect(normalizeHeading(double.nan), isNull);
      expect(normalizeHeading(double.infinity), isNull);
    });
  });

  group('CompassEvent.fromList', () {
    test('reads all four values', () {
      final e = CompassEvent.fromList([10, 20, 15, 0]);
      expect(e.heading, 10);
      expect(e.headingForCameraMode, 20);
      expect(e.accuracy, 15);
      expect(e.needsCalibration, isFalse);
    });

    test('normalises negative headings from older platform code', () {
      final e = CompassEvent.fromList([-45, -90, 30]);
      expect(e.heading, 315);
      expect(e.headingForCameraMode, 270);
    });

    test('treats a negative accuracy as unknown', () {
      expect(CompassEvent.fromList([1, 2, -1]).accuracy, isNull);
    });

    test('reads the calibration flag', () {
      expect(CompassEvent.fromList([1, 2, -1, 1]).needsCalibration, isTrue);
    });

    test('accepts a short list', () {
      final e = CompassEvent.fromList([42]);
      expect(e.heading, 42);
      expect(e.headingForCameraMode, isNull);
      expect(e.accuracy, isNull);
      expect(e.needsCalibration, isFalse);
    });

    test('null data means no sensor', () {
      expect(CompassEvent.fromList(null).heading, isNull);
      expect(CompassEvent.fromList(const []).heading, isNull);
    });

    test('has value equality', () {
      expect(CompassEvent.fromList([1, 2, 3, 0]),
          CompassEvent.fromList([1, 2, 3, 0]));
    });
  });

  group('bearing helpers', () {
    test('bearingBetween gives the compass direction to a point', () {
      expect(bearingBetween(0, 0, 1, 0), closeTo(0, 1e-9));
      expect(bearingBetween(0, 0, 0, 1), closeTo(90, 1e-9));
      expect(bearingBetween(0, 0, -1, 0), closeTo(180, 1e-9));
      expect(bearingBetween(0, 0, 0, -1), closeTo(270, 1e-9));
      // London to the Kaaba in Mecca is about 119 degrees.
      expect(bearingBetween(51.5074, -0.1278, 21.4225, 39.8262),
          closeTo(118.99, 0.1));
    });

    test('relativeBearing is measured clockwise from the heading', () {
      expect(relativeBearing(heading: 350, bearing: 10), 20);
      expect(relativeBearing(heading: 10, bearing: 350), 340);
    });

    test('magneticToTrueHeading adds the declination', () {
      expect(magneticToTrueHeading(355, 10), 5);
      expect(magneticToTrueHeading(5, -10), 355);
    });
  });

  group('FlutterCompass', () {
    tearDown(() {
      messenger.setMockMethodCallHandler(FlutterCompass.methodChannel, null);
      messenger.setMockStreamHandler(FlutterCompass.eventChannel, null);
      FlutterCompass.resetForTesting();
    });

    test('isAvailable asks the platform', () async {
      messenger.setMockMethodCallHandler(FlutterCompass.methodChannel,
          (call) async {
        expect(call.method, 'isAvailable');
        return true;
      });
      expect(await FlutterCompass.isAvailable(), isTrue);
    });

    test('setUpdateInterval sends milliseconds', () async {
      MethodCall? sent;
      messenger.setMockMethodCallHandler(FlutterCompass.methodChannel,
          (call) async {
        sent = call;
        return null;
      });
      await FlutterCompass.setUpdateInterval(const Duration(milliseconds: 250));
      expect(sent?.method, 'setUpdateInterval');
      expect(sent?.arguments, 250);
    });

    test('setUpdateInterval rejects a negative duration', () {
      expect(
        () =>
            FlutterCompass.setUpdateInterval(const Duration(milliseconds: -1)),
        throwsArgumentError,
      );
    });

    test('events maps platform lists to CompassEvents', () async {
      messenger.setMockStreamHandler(
        FlutterCompass.eventChannel,
        MockStreamHandler.inline(onListen: (args, sink) {
          sink.success(<double>[-10, 370, 12, 0]);
          sink.success(null);
          sink.endOfStream();
        }),
      );
      final events = await FlutterCompass.events!.toList();
      expect(events, hasLength(2));
      expect(events[0].heading, 350);
      expect(events[0].headingForCameraMode, 10);
      expect(events[0].accuracy, 12);
      expect(events[1].heading, isNull);
    });

    test('events is the same stream every time', () {
      expect(identical(FlutterCompass.events, FlutterCompass.events), isTrue);
    });
  });
}
