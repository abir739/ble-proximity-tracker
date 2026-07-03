import 'package:ble_tracker/data/services/notification_service.dart';
import 'package:ble_tracker/main.dart';
import 'package:ble_tracker/presentation/providers/ble_providers.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _NoopNotificationService extends NotificationService {
  _NoopNotificationService() : super(FlutterLocalNotificationsPlugin());

  @override
  Future<void> init() async {}
}

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationServiceProvider.overrideWith(
            (ref) => _NoopNotificationService(),
          ),
        ],
        child: const BleTrackerApp(),
      ),
    );
    await tester.pump();
    expect(find.byType(BleTrackerApp), findsOneWidget);
  });
}
