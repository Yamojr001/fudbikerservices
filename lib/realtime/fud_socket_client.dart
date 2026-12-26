import 'dart:async';
import 'dart:math';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../api/token_storage.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../motion/motion_sample.dart';

enum SocketConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

typedef SocketTokenRefreshCallback = Future<bool> Function();

/// Manages the authenticated Socket.IO `/realtime` connection with growing
/// exponential backoff reconnect and automatic JWT refresh on expiry.
class FudSocketClient {
  FudSocketClient({
    required this.config,
    required this.tokenStorage,
    this.onRefreshToken,
  });

  final AppConfig config;
  final TokenStorage tokenStorage;
  final SocketTokenRefreshCallback? onRefreshToken;

  io.Socket? _socket;
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;
  bool _manualDisconnect = false;
  DateTime? _lastConnectedAt;

  final _statusController = StreamController<SocketConnectionStatus>.broadcast();
  final _tripEventController = StreamController<Map<String, dynamic>>.broadcast();
  final _bikerLocationController = StreamController<LiveBikerLocation>.broadcast();
  final _tripOfferController = StreamController<IncomingTripOffer>.broadcast();
  final _walletUpdatedController = StreamController<Map<String, dynamic>>.broadcast();
  final _suspendedController = StreamController<String>.broadcast();
  final _catalogUpdatedController = StreamController<Map<String, dynamic>>.broadcast();
  final _realtimeChangedController = StreamController<List<String>>.broadcast();
  final _bikesChangedController = StreamController<void>.broadcast();
  final _bikerReminderController = StreamController<Map<String, dynamic>>.broadcast();

  Stream<SocketConnectionStatus> get statusStream => _statusController.stream;
  Stream<Map<String, dynamic>> get tripEventStream => _tripEventController.stream;
  Stream<LiveBikerLocation> get bikerLocationStream => _bikerLocationController.stream;
  Stream<IncomingTripOffer> get tripOfferStream => _tripOfferController.stream;
  Stream<Map<String, dynamic>> get walletUpdatedStream => _walletUpdatedController.stream;
  Stream<String> get suspendedStream => _suspendedController.stream;

  /// Fires whenever Super Admin adds, edits or removes zones, places or fares.
  Stream<Map<String, dynamic>> get catalogUpdatedStream => _catalogUpdatedController.stream;

  /// Fires whenever backend pushes topic invalidations (`trips`, `bikers`, etc.).
  Stream<List<String>> get realtimeChangedStream => _realtimeChangedController.stream;

  /// Fires when nearby available bikes move or toggle online/offline.
  Stream<void> get bikesChangedStream => _bikesChangedController.stream;

  /// Fires when a passenger taps "Remind Biker" on an assigned/arrived trip.
  Stream<Map<String, dynamic>> get bikerReminderStream => _bikerReminderController.stream;

  bool get isConnected => _socket?.connected == true;

  /// Computes bounded exponential backoff delay (1s, 2s, 4s, 8s, 16s, max 30s).
  static Duration backoffDelayForAttempt(int attempt) {
    final clamped = attempt.clamp(0, 5);
    final seconds = min(30, pow(2, clamped).toInt());
    return Duration(seconds: seconds);
  }

  Future<void> connect({bool forceTokenRefresh = false}) async {
    _manualDisconnect = false;
    _reconnectTimer?.cancel();

    if (forceTokenRefresh && onRefreshToken != null) {
      await onRefreshToken!();
    }

    final tokens = await tokenStorage.readTokens();
    if (tokens == null) {
      _statusController.add(SocketConnectionStatus.disconnected);
      return;
    }

    _statusController.add(
      _reconnectAttempt == 0
          ? SocketConnectionStatus.connecting
          : SocketConnectionStatus.reconnecting,
    );

    _socket?.dispose();
    final socket = io.io(
      '${config.socketUrl}/realtime',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .disableReconnection() // Handled explicitly with fresh token + exponential backoff
          .setAuth({'token': tokens.accessToken})
          .build(),
    );

    socket.onConnect((_) {
      _reconnectAttempt = 0;
      _lastConnectedAt = DateTime.now();
      _statusController.add(SocketConnectionStatus.connected);
      socket.emit('wallet:check');
    });

    socket.onDisconnect((_) {
      _statusController.add(SocketConnectionStatus.disconnected);
      if (!_manualDisconnect) {
        // If server severed right after connect, access JWT likely expired (15m TTL)
        final connectedBriefly = _lastConnectedAt != null &&
            DateTime.now().difference(_lastConnectedAt!) < const Duration(seconds: 3);
        _scheduleReconnect(refreshToken: connectedBriefly || _lastConnectedAt == null);
      }
    });

    socket.onConnectError((_) {
      if (!_manualDisconnect) {
        _scheduleReconnect(refreshToken: true);
      }
    });

    for (final eventName in const [
      'trip:assigned',
      'trip:updated',
      'trip:started',
      'trip:completed',
      'trip:cancelled',
      'trip:no_bikers_available',
    ]) {
      socket.on(eventName, (data) {
        if (data is Map) {
          _tripEventController.add({
            'event': eventName,
            ...Map<String, dynamic>.from(data),
          });
        }
      });
    }

    socket.on('trip:biker_location', (data) {
      if (data is Map) {
        _bikerLocationController.add(
          LiveBikerLocation.fromJson(Map<String, dynamic>.from(data)),
        );
      }
    });

    socket.on('trip:offer', (data) {
      if (data is Map) {
        _tripOfferController.add(
          IncomingTripOffer.fromJson(Map<String, dynamic>.from(data)),
        );
      }
    });

    socket.on('wallet:updated', (data) {
      if (data is Map) {
        _walletUpdatedController.add(Map<String, dynamic>.from(data));
      }
    });

    socket.on('catalog:updated', (data) {
      _catalogUpdatedController.add(data is Map ? Map<String, dynamic>.from(data) : const {});
    });

    socket.on('realtime:changed', (data) {
      if (data is Map && data['topics'] is List) {
        _realtimeChangedController.add(
          (data['topics'] as List).map((e) => e.toString()).toList(),
        );
      } else {
        _realtimeChangedController.add(const ['*']);
      }
    });

    socket.on('bikes:changed', (_) {
      _bikesChangedController.add(null);
    });

    socket.on('trip:biker_reminder', (data) {
      if (data is Map) {
        _bikerReminderController.add(Map<String, dynamic>.from(data));
      }
    });

    socket.on('account:suspended', (data) {
      final reason = (data is Map ? data['reason']?.toString() : null) ??
          'Account suspended by FUD Security';
      _manualDisconnect = true;
      _suspendedController.add(reason);
      disconnect();
    });

    _socket = socket;
    socket.connect();
  }

  bool emitLocationUpdate(MotionSample sample) {
    if (!isConnected) return false;
    _socket?.emit('location:update', sample.toJson());
    return true;
  }

  /// Requests an immediate server-side wallet balance check over Socket.IO.
  bool requestWalletCheck() {
    if (!isConnected) return false;
    _socket?.emit('wallet:check');
    return true;
  }

  void _scheduleReconnect({bool refreshToken = false}) {
    _reconnectTimer?.cancel();
    final delay = backoffDelayForAttempt(_reconnectAttempt);
    _reconnectAttempt += 1;
    _statusController.add(SocketConnectionStatus.reconnecting);
    _reconnectTimer = Timer(delay, () {
      if (!_manualDisconnect) {
        connect(forceTokenRefresh: refreshToken);
      }
    });
  }

  void disconnect() {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _statusController.add(SocketConnectionStatus.disconnected);
  }

  void dispose() {
    disconnect();
    _statusController.close();
    _tripEventController.close();
    _bikerLocationController.close();
    _tripOfferController.close();
    _walletUpdatedController.close();
    _suspendedController.close();
    _catalogUpdatedController.close();
    _realtimeChangedController.close();
    _bikesChangedController.close();
    _bikerReminderController.close();
  }
}
