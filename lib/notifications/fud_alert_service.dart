import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

/// Plays real audible native ringtones + high-priority local notifications
/// (both foreground AND background) when:
/// - A passenger selects a biker / an incoming trip offer arrives (looping ringtone until accepted/declined)
/// - A driver accepts or arrives near the student's pickup point (clear audible alert)
class FudAlertService {
  FudAlertService();

  static const _channelId = 'fud_bike_ring_alerts_v2';
  static const _channelName = 'FUD Bike Ride & Arrival Ringtone';
  static const _channelDesc =
      'Audible ringtone alerts when a driver is selected or arrives nearby.';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final FlutterRingtonePlayer _ringtonePlayer = FlutterRingtonePlayer();
  bool _initialized = false;
  int _nextId = 100;
  Timer? _autoStopTimer;

  Future<void> ensureInitialized() async {
    if (_initialized || kIsWeb) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        defaultPresentAlert: true,
        defaultPresentBadge: true,
        defaultPresentSound: true,
        defaultPresentBanner: true,
        defaultPresentList: true,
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
        AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 450, 250, 450, 250, 450]),
          sound: const UriAndroidNotificationSound('content://settings/system/ringtone'),
          audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
        ),
      );
      _initialized = true;
    } catch (_) {
      // Gracefully no-op in headless/unit tests where platform channels are absent
    }
  }

  /// Plays a real audible native ringtone + high-priority notification (foreground & background).
  /// When [looping] is true (e.g. incoming biker ride offer), rings continuously until [stopRing]
  /// is called or [autoStopAfter] elapses.
  Future<void> ringAlert({
    required String title,
    required String body,
    bool looping = false,
    Duration autoStopAfter = const Duration(seconds: 6),
  }) async {
    _autoStopTimer?.cancel();

    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {}

    if (!kIsWeb) {
      // 1. Play real native ringtone / notification sound (works in foreground & background on Android & iOS)
      try {
        if (looping) {
          await _ringtonePlayer.playRingtone(
            looping: true,
            volume: 1.0,
            asAlarm: true,
          );
        } else {
          await _ringtonePlayer.play(
            android: AndroidSounds.ringtone,
            ios: IosSounds.triTone,
            looping: false,
            volume: 1.0,
            asAlarm: false,
          );
        }
        _autoStopTimer = Timer(autoStopAfter, () {
          stopRing();
        });
      } catch (_) {
        // Ignore in headless unit tests where platform channels are absent
      }

      // 2. Also fire a high-priority OS notification so it wakes & rings when app is backgrounded
      await ensureInitialized();
      if (_initialized) {
        try {
          final id = _nextId++;
          await _plugin.show(
            id,
            title,
            body,
            NotificationDetails(
              android: AndroidNotificationDetails(
                _channelId,
                _channelName,
                channelDescription: _channelDesc,
                importance: Importance.max,
                priority: Priority.max,
                category: AndroidNotificationCategory.call,
                playSound: true,
                enableVibration: true,
                vibrationPattern: Int64List.fromList([0, 450, 250, 450, 250, 450]),
                sound: const UriAndroidNotificationSound('content://settings/system/ringtone'),
                audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
                visibility: NotificationVisibility.public,
                fullScreenIntent: true,
              ),
              iOS: const DarwinNotificationDetails(
                presentAlert: true,
                presentBanner: true,
                presentList: true,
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
  }

  /// Stops any currently looping ringtone (e.g. when biker accepts or declines a ride).
  Future<void> stopRing() async {
    _autoStopTimer?.cancel();
    _autoStopTimer = null;
    if (kIsWeb) return;
    try {
      await _ringtonePlayer.stop();
    } catch (_) {}
  }
}
