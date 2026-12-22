import 'package:flutter_test/flutter_test.dart';
import 'package:fud_core/fud_core.dart';

void main() {
  group('NairaFormatter', () {
    test('formats integer kobo without floating-point errors', () {
      expect(NairaFormatter.formatKobo(1000), '₦10');
      expect(NairaFormatter.formatKobo(15000), '₦150');
      expect(NairaFormatter.formatKobo(345000), '₦3,450');
      expect(NairaFormatter.formatKobo(10941000), '₦109,410');
      expect(NairaFormatter.formatKobo(350), '₦3.50');
      expect(NairaFormatter.formatKobo(-15000), '-₦150');
      expect(NairaFormatter.formatKobo(200000, showSign: true), '+₦2,000');
    });
  });

  group('MotionSample', () {
    test('serializes coordinates to 7 decimal places and checks accuracy', () {
      final sample = MotionSample(
        latitude: 11.710234567,
        longitude: 9.383412345,
        accuracyMeters: 6.4,
        speedMps: 5.2,
        headingDeg: 184.0,
        motionState: MotionState.moving,
        recordedAt: DateTime.utc(2026, 12, 22, 10, 0, 0),
        tripId: 'trip_123',
      );

      expect(sample.isHighAccuracy, isTrue);
      final json = sample.toJson();
      expect(json['lat'], 11.7102346);
      expect(json['lng'], 9.3834123);
      expect(json['motionState'], 'MOVING');
      expect(json['tripId'], 'trip_123');
    });

    test('flags poor accuracy readings above 25m', () {
      final noisy = MotionSample(
        latitude: 11.7102,
        longitude: 9.3834,
        accuracyMeters: 48.0,
        speedMps: 0.0,
        headingDeg: 0.0,
        motionState: MotionState.stationary,
        recordedAt: DateTime.utc(2026, 12, 22, 10, 0, 0),
      );
      expect(noisy.isHighAccuracy, isFalse);
    });
  });

  group('AppConfig', () {
    test('resolves distinct flavor configurations without hardcoded prod defaults in dev', () {
      final dev = AppConfig.forEnvironment(
        FudEnvironment.dev,
        baseAppName: 'FUD Bike Student',
      );
      final prod = AppConfig.forEnvironment(
        FudEnvironment.prod,
        baseAppName: 'FUD Bike Student',
      );

      expect(dev.environment, FudEnvironment.dev);
      expect(dev.apiBaseUrl, contains('4000'));
      expect(prod.apiBaseUrl, startsWith('https://'));
    });
  });
}
