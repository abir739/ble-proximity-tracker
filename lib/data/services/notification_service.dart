import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static const _channelId = 'out_of_range_alerts';
  static const _channelName = 'Out of Range Alerts';

  Future<void> init() async {
    const androidSettings = AndroidInitializationSettings('ic_launcher');
    await _plugin.initialize(
      settings: const InitializationSettings(android: androidSettings),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> showOutOfRangeAlert(String deviceName) {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Alerts when a tracked device goes out of range',
      importance: Importance.high,
      priority: Priority.high,
    );
    return _plugin.show(
      id: deviceName.hashCode,
      title: 'Device out of range',
      body: '$deviceName has moved out of range.',
      notificationDetails: const NotificationDetails(android: androidDetails),
    );
  }
}
