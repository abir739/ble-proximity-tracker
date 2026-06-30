import 'package:flutter_test/flutter_test.dart';
import 'package:ble_tracker/main.dart';

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const BleTrackerApp());
    expect(find.byType(BleTrackerApp), findsOneWidget);
  });
}
