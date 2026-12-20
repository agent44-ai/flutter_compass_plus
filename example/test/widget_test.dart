import 'package:flutter_compass_plus/flutter_compass_plus.dart';
import 'package:flutter_compass_plus_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows a message when the device has no compass', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      FlutterCompass.methodChannel,
      (call) async => call.method == 'isAvailable' ? false : null,
    );
    await tester.pumpWidget(const CompassExampleApp());
    await tester.pumpAndSettle();
    expect(find.text('This device has no compass.'), findsOneWidget);
  });
}
