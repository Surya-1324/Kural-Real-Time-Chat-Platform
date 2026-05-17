import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    // FCM permission (iOS + Android 13+)
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Android 13+ local notification permission
    await _localNotifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    // Local notification setup
    const androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // App opened via notification
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
  }

  Future<String?> getToken() => _fcm.getToken();
  final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    _localNotifications.show(
      id: id,
     title:  notification.title, // ✅ add title
     body:  notification.body,
     notificationDetails:  NotificationDetails(
        android: AndroidNotificationDetails(
          'kural_messages',
          'Kural Messages',
          channelDescription: 'Incoming chat messages',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: message.data['roomId']?.toString(),
    );
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    // Navigate to the specific room when tapping notification
    final roomId = message.data['roomId'];
    if (roomId != null) {
      // Use a navigator key or event bus to navigate
    }
  }

  void _onNotificationTap(NotificationResponse response) {
    // Handle local notification tap — navigate to room
  }
}
