import 'dart:collection';
import 'dart:math';
import 'motion_sample.dart';

typedef MotionBatchUploader = Future<void> Function(List<MotionSample> batch);
typedef RealtimeMotionEmitter = bool Function(MotionSample sample);

/// High-accuracy movement recorder for FUD Campus Bike.
/// - Computes exact Haversine distance delta between consecutive samples
/// - Filters poor-accuracy indoor GPS spikes (> 25m)
/// - Records every physical movement (>= 2.5m or >= 0.7 m/s) and throttles when stationary
/// - Buffers samples in an offline-safe FIFO queue when campus 3G drops
class MotionRecorder {
  MotionRecorder({
    required this.uploader,
    this.realtimeEmitter,
    this.maxAccuracyMeters = 25.0,
    this.minMovementMeters = 2.5,
    this.movingInterval = const Duration(seconds: 5),
    this.stationaryInterval = const Duration(seconds: 15),
    this.maxQueueSize = 500,
  });

  final MotionBatchUploader uploader;
  final RealtimeMotionEmitter? realtimeEmitter;
  final double maxAccuracyMeters;
  final double minMovementMeters;
  final Duration movingInterval;
  final Duration stationaryInterval;
  final int maxQueueSize;

  final Queue<MotionSample> _pendingQueue = Queue<MotionSample>();
  final List<MotionSample> _trail = <MotionSample>[];
  MotionSample? _lastRecorded;
  bool _isFlushing = false;

  int get pendingCount => _pendingQueue.length;
  List<MotionSample> get recordedTrail => List.unmodifiable(_trail);
  MotionSample? get lastRecorded => _lastRecorded;

  static double haversineMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusMeters = 6371000.0;
    double toRad(double deg) => deg * pi / 180.0;
    final dLat = toRad(lat2 - lat1);
    final dLng = toRad(lng2 - lng1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(toRad(lat1)) * cos(toRad(lat2)) * sin(dLng / 2) * sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  /// Processes a raw GPS reading and returns the enriched [MotionSample] if accepted,
  /// or `null` if rejected as GPS noise or throttled while stationary.
  MotionSample? ingestRawReading({
    required double latitude,
    required double longitude,
    required double accuracyMeters,
    required double speedMps,
    required double headingDeg,
    required DateTime recordedAt,
    double? altitudeMeters,
    int? batteryPct,
    String? tripId,
  }) {
    // Reject invalid / noisy readings above accuracy threshold
    if (accuracyMeters <= 0 || accuracyMeters > maxAccuracyMeters) {
      return null;
    }

    final prev = _lastRecorded;
    final distanceDelta = prev == null
        ? 0.0
        : haversineMeters(prev.latitude, prev.longitude, latitude, longitude);

    final isMoving = speedMps >= 0.7 || distanceDelta >= minMovementMeters;
    final motionState = isMoving ? MotionState.moving : MotionState.stationary;

    if (prev != null) {
      final elapsed = recordedAt.difference(prev.recordedAt);
      // Record every meaningful displacement immediately (or on moving interval);
      // throttle stationary heartbeats to save battery on budget Android phones.
      if (!isMoving && elapsed < stationaryInterval) {
        return null;
      }
      if (isMoving && distanceDelta < minMovementMeters && elapsed < movingInterval) {
        return null;
      }
    }

    final enriched = MotionSample(
      latitude: latitude,
      longitude: longitude,
      accuracyMeters: accuracyMeters,
      speedMps: speedMps,
      headingDeg: headingDeg,
      altitudeMeters: altitudeMeters,
      distanceDeltaMeters: distanceDelta,
      motionState: motionState,
      batteryPct: batteryPct,
      tripId: tripId,
      recordedAt: recordedAt,
    );

    _lastRecorded = enriched;
    _trail.add(enriched);

    // Emit live over Socket.IO when connected; only buffer for REST batch catch-up when offline
    // to prevent duplicate telemetry inserts into motion_telemetry_logs.
    final emittedLive = realtimeEmitter?.call(enriched) ?? false;
    if (!emittedLive) {
      if (_pendingQueue.length >= maxQueueSize) {
        _pendingQueue.removeFirst();
      }
      _pendingQueue.addLast(enriched);
    }

    return enriched;
  }

  /// Uploads buffered motion samples in chronological order; preserves queue on failure.
  Future<int> flush() async {
    if (_isFlushing || _pendingQueue.isEmpty) return 0;
    _isFlushing = true;
    final batch = _pendingQueue.toList(growable: false);
    try {
      await uploader(batch);
      for (var i = 0; i < batch.length && _pendingQueue.isNotEmpty; i++) {
        _pendingQueue.removeFirst();
      }
      return batch.length;
    } catch (_) {
      // Retain batch in queue for retry once campus 3G returns
      return 0;
    } finally {
      _isFlushing = false;
    }
  }

  void resetTrail() {
    _trail.clear();
    _lastRecorded = null;
  }
}
