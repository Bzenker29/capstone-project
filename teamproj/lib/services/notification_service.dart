import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  // Singleton instance of FlutterLocalNotificationsPlugin
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Initializes notification settings for the app
  static Future<void> initNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
    );

    await _notificationsPlugin.initialize(settings);
  }

  // Displays a notification with the given title and body
  static Future<void> showNotification(String title, String body) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'channel_1',
      'Tasks Channel',
      channelDescription: 'Tasks Reminder Channel',
      importance: Importance.max,
      priority: Priority.high,
    );

    const NotificationDetails platformDetails =
        NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(0, title, body, platformDetails);
  }

  // Returns the instance of FlutterLocalNotificationsPlugin
  FlutterLocalNotificationsPlugin noti() {
    return _notificationsPlugin;
  }

  // NotificationsEnabledOptions options() {
  //   return NotificationsEnabledOptions(
  //       isEnabled: false,
  //       isAlertEnabled: false,
  //       isBadgeEnabled: false,
  //       isSoundEnabled: false,
  //       isProvisionalEnabled: false,
  //       isCriticalEnabled: false);
  // }
}
