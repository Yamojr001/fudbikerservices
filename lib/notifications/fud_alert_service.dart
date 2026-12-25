import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Plays high-priority audible ringtone alerts (foreground & background) when a rider
/// is selected by a passenger or when the assigned driver arrives near pickup.
class FudAlertService {
  FudAlertService();

  static const _channelId = 'fud_bike_ring_alerts';
  static const _channelName = 'FUD Bike Ride & Arrival Alerts';
  static const _channelDesc =
      'High-priority ringtone alerts when a driver is selected or arrives nearby.';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  int _nextId = 100;

  Future<void> ensureInitialized() async {
    if (_initialized || kIsWeb) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _plugin.initialize(
        const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
      );

      final androidPlugin =
          _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
        ),
      );
      _initialized = true;
    } catch (_) {
      // Gracefully no-op in headless/unit tests where platform channels are absent
    }
  }

  /// Rings audibly even when the app is backgrounded or screen is off.
  Future<void> ringAlert({
    required String title,
    required String body,
  }) async {
    try {
      await HapticFeedback.heavyImpact();
      await SystemSound.play(SystemSoundType.alert);
    } catch (_) {}

    if (kIsWeb) return;
    await ensureInitialized();
    if (!_initialized) return;

    try {
      final id = _nextId++;
      await _plugin.show(
        id,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDesc,
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.call,
            playSound: true,
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
            visibility: NotificationVisibility.public,
            fullScreenIntent: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            interruptionLevel: InterruptionLevel.timeSensitive,
          ),
        ),
      );
    } catch (_) {
      // Non-fatal if OS blocked notifications
    }
  }
}
