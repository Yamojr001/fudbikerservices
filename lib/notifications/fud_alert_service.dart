import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Plays a real embedded ringtone WAV asset via `audioplayers` + high-priority OS notifications
/// (both foreground AND background) with a user-controllable Sound On/Off setting.
class FudAlertService {
  FudAlertService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _channelId = 'fud_bike_ring_alerts_v2';
  static const _channelName = 'FUD Bike Ride & Arrival Ringtone';
  static const _channelDesc =
      'Audible ringtone alerts when a driver is selected or arrives nearby.';
  static const _soundPrefKey = 'fud_ringtone_sound_enabled_v1';

  final FlutterSecureStorage _storage;
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  AudioPlayer? _player;
  String? _cachedRingtonePath;
  bool _initialized = false;
  bool _soundEnabled = true;
  bool _soundPrefLoaded = false;
  int _nextId = 100;
  Timer? _autoStopTimer;

  bool get soundEnabled => _soundEnabled;

  Future<bool> loadSoundEnabled() async {
    if (_soundPrefLoaded) return _soundEnabled;
    try {
      final raw = await _storage.read(key: _soundPrefKey);
      if (raw != null) {
        _soundEnabled = raw != 'false';
      }
    } catch (_) {
      // Default to enabled in headless tests
    }
    _soundPrefLoaded = true;
    return _soundEnabled;
  }

  Future<void> setSoundEnabled(bool enabled) async {
    _soundEnabled = enabled;
    _soundPrefLoaded = true;
    if (!enabled) {
      await stopRing();
    }
    try {
      await _storage.write(key: _soundPrefKey, value: enabled ? 'true' : 'false');
    } catch (_) {}
  }

  Future<AudioPlayer> _ensurePlayer() async {
    if (_player != null) return _player!;
    final p = AudioPlayer();
    await p.setAudioContext(
      AudioContext(
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: const {AVAudioSessionOptions.mixWithOthers},
        ),
        android: const AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: true,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.notificationRingtone,
          audioFocus: AndroidAudioFocus.none,
        ),
      ),
    );
    _player = p;
    return p;
  }

  Future<Source> _loadRingtoneSource() async {
    if (!kIsWeb && _cachedRingtonePath != null && await File(_cachedRingtonePath!).exists()) {
      return DeviceFileSource(_cachedRingtonePath!, mimeType: 'audio/wav');
    }
    try {
      final data = await rootBundle.load('packages/fud_core/assets/sounds/fud_ringtone.wav');
      final bytes = data.buffer.asUint8List();
      if (!kIsWeb) {
        try {
          final dir = await getTemporaryDirectory();
          final file = File('${dir.path}/fud_bike_ringtone_v1.wav');
          await file.writeAsBytes(bytes, flush: true);
          _cachedRingtonePath = file.path;
          return DeviceFileSource(file.path, mimeType: 'audio/wav');
        } catch (_) {
          // Fall back to in-memory BytesSource if temp dir is unavailable
        }
      }
      return BytesSource(bytes, mimeType: 'audio/wav');
    } catch (_) {
      return AssetSource('sounds/fud_ringtone.wav');
    }
  }

  Future<void> ensureInitialized() async {
    await loadSoundEnabled();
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

  /// Plays the embedded ringtone audio (foreground & background) + high-priority notification.
  /// Respects the user's [soundEnabled] setting from Profile/Settings.
  Future<void> ringAlert({
    required String title,
    required String body,
    bool looping = false,
    Duration autoStopAfter = const Duration(seconds: 5),
  }) async {
    await loadSoundEnabled();
    _autoStopTimer?.cancel();

    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {}

    if (_soundEnabled) {
      try {
        final player = await _ensurePlayer();
        final source = await _loadRingtoneSource();
        await player.stop();
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(1.0);
        await player.play(source);
        _autoStopTimer = Timer(
          looping ? autoStopAfter : const Duration(milliseconds: 4200),
          () {
            stopRing();
          },
        );
      } catch (e) {
        debugPrint('[FudAlertService] Audio playback skipped: $e');
      }
    }

    if (kIsWeb) return;
    await ensureInitialized();
    if (!_initialized) return;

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
            playSound: _soundEnabled,
            enableVibration: true,
            vibrationPattern: Int64List.fromList([0, 450, 250, 450, 250, 450]),
            sound: _soundEnabled
                ? const UriAndroidNotificationSound('content://settings/system/ringtone')
                : null,
            audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
            visibility: NotificationVisibility.public,
            fullScreenIntent: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
            presentBadge: true,
            presentSound: _soundEnabled,
            interruptionLevel: InterruptionLevel.timeSensitive,
          ),
        ),
      );
    } catch (e) {
      debugPrint('[FudAlertService] Local notification skipped: $e');
    }
  }

  /// Plays a short 2.2s ringtone preview from the Settings screen.
  Future<void> testRingtone() async {
    await loadSoundEnabled();
    if (!_soundEnabled) return;
    _autoStopTimer?.cancel();
    try {
      final player = await _ensurePlayer();
      final source = await _loadRingtoneSource();
      await player.stop();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(1.0);
      await player.play(source);
    } catch (e) {
      debugPrint('[FudAlertService] Test ringtone skipped: $e');
    }
  }

  /// Stops any currently looping ringtone (e.g. when biker accepts or declines a ride).
  Future<void> stopRing() async {
    _autoStopTimer?.cancel();
    _autoStopTimer = null;
    try {
      await _player?.stop();
    } catch (_) {}
  }
}
