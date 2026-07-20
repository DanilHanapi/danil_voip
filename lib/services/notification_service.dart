import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  NotificationService._();

  static NotificationService get instance => _instance;

  /// Initialize notification plugin
  Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings();

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(initSettings);
  }

  /// Tampilkan notifikasi pesan masuk
  Future<void> showIncomingMessageNotification({
    required String fromExtension,
    required String messageText,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'message_channel',
      'Messages',
      channelDescription: 'Notifikasi pesan masuk',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'Pesan dari Ext $fromExtension',
      messageText,
      notificationDetails,
    );
  }

  static int buildIncomingCallNotificationId(String key) {
    var hash = 0xcbf29ce484222325;
    for (final codeUnit in key.codeUnits) {
      hash ^= codeUnit;
      hash *= 0x100000001b3;
    }
    return hash.toUnsigned(32).abs();
  }

  /// Tampilkan notifikasi panggilan masuk
  Future<void> showIncomingCallNotification({
    required String fromExtension,
    int? notificationId,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'call_channel',
      'Calls',
      channelDescription: 'Notifikasi panggilan masuk',
      importance: Importance.max,
      priority: Priority.max,
      enableVibration: true,
      playSound: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      notificationId ?? DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'Panggilan masuk',
      fromExtension.isEmpty
          ? 'Ada panggilan yang masuk'
          : 'Dari Ext $fromExtension',
      notificationDetails,
    );
  }

  /// Tutup notifikasi
  Future<void> cancel(int id) async {
    await _notificationsPlugin.cancel(id);
  }

  /// Tutup semua notifikasi
  Future<void> cancelAll() async {
    await _notificationsPlugin.cancelAll();
  }
}
