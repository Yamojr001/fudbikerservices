enum MotionState {
  stationary,
  moving,
  stopped,
}

/// High-precision GPS & motion sample captured for accurate campus map tracking
/// and forensic trip movement recording.
class MotionSample {
  const MotionSample({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.speedMps,
    required this.headingDeg,
    required this.motionState,
    required this.recordedAt,
    this.altitudeMeters,
    this.distanceDeltaMeters = 0,
    this.batteryPct,
    this.tripId,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final double speedMps;
  final double headingDeg;
  final double? altitudeMeters;
  final double distanceDeltaMeters;
  final MotionState motionState;
  final int? batteryPct;
  final String? tripId;
  final DateTime recordedAt;

  /// Filters noisy GPS readings above the campus precision threshold (25m).
  bool get isHighAccuracy => accuracyMeters > 0 && accuracyMeters <= 25.0;

  Map<String, dynamic> toJson() => {
        'lat': double.parse(latitude.toStringAsFixed(7)),
        'lng': double.parse(longitude.toStringAsFixed(7)),
        'accuracyMeters': accuracyMeters,
        'speedMps': speedMps,
        'headingDeg': headingDeg,
        if (altitudeMeters != null) 'altitudeMeters': altitudeMeters,
        'distanceDeltaMeters': distanceDeltaMeters,
        'motionState': motionState.name.toUpperCase(),
        if (batteryPct != null) 'batteryPct': batteryPct,
        if (tripId != null) 'tripId': tripId,
        'recordedAt': recordedAt.toUtc().toIso8601String(),
      };
}
