import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows real Android system notifications (sound + vibration) for order
/// updates and new nearby delivery orders while the app is running.
class LocalNotificationsService {
  LocalNotificationsService._();

  static final LocalNotificationsService instance =
      LocalNotificationsService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  int _nextId = 1000;

  Future<void> init() async {
    if (_initialized) return;
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: android);
      await _plugin.initialize(settings);
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  Future<void> _show({
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required String channelDescription,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    if (!_initialized) await init();
    if (!_initialized) return;
    try {
      final details = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
        styleInformation: BigTextStyleInformation(body),
      );
      await _plugin.show(
        _nextId++,
        title,
        body,
        NotificationDetails(android: details),
      );
    } catch (_) {}
  }

  /// Normal order status / notification update.
  Future<void> showOrderUpdate({
    required String title,
    required String body,
  }) {
    return _show(
      title: title,
      body: body,
      channelId: 'order_updates',
      channelName: 'تحديثات الطلبات',
      channelDescription: 'إشعارات تغيّر حالة الطلبات',
    );
  }

  /// Strong alert (max importance + vibration) for a new nearby delivery order.
  Future<void> showNewOrderAlert({
    required String title,
    required String body,
  }) {
    return _show(
      title: title,
      body: body,
      channelId: 'driver_new_orders',
      channelName: 'طلبات توصيل جديدة',
      channelDescription: 'تنبيه قوي عند توفر طلب جديد قريب منك',
    );
  }
}
