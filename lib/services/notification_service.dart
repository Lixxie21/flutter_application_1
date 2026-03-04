import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  // Inicializar notificaciones
  static Future<void> initialize() async {
    // Solicitar permisos
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus != AuthorizationStatus.authorized) {
      print('Permisos de notificación denegados');
      return;
    }

    // Configurar notificaciones locales
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings();
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(initSettings);

    // Manejar mensajes en foreground
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Manejar cuando la app está en background y se abre
    FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);

    // Obtener token FCM
    String? token = await _fcm.getToken();
    print('FCM Token: $token');
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    _showLocalNotification(message);
  }

  static void _handleBackgroundMessage(RemoteMessage message) {
    print('Mensaje abierto desde background: ${message.messageId}');
  }

  static Future<void> _showLocalNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'notes_channel',
      'Notificaciones de Notas',
      channelDescription: 'Canal para notificaciones de recordatorios',
      importance: Importance.high,
      priority: Priority.high,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _localNotifications.show(
      message.hashCode,
      message.notification?.title ?? 'Recordatorio',
      message.notification?.body ?? 'Tienes un recordatorio pendiente',
      platformDetails,
    );
  }

  // Programar recordatorio local
  static Future<void> scheduleReminder({
    required String id,
    required String title,
    required DateTime scheduledTime,
  }) async {
    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'reminder_channel',
      'Recordatorios',
      channelDescription: 'Notificaciones de recordatorios de notas',
      importance: Importance.high,
      priority: Priority.high,
    );

    final NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(),
    );

    await _localNotifications.schedule(
      id.hashCode,
      'Recordatorio: $title',
      'Es hora de revisar tu nota',
      scheduledTime,
      platformDetails,
    );
  }
}