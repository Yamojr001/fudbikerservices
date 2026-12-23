import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fud_core/fud_core.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('MotionRecorder', () {
    test('records every movement, rejects noisy spikes, and retries offline queue on flush', () async {
      final uploaded = <MotionSample>[];
      var failNextUpload = true;

      final recorder = MotionRecorder(
        uploader: (batch) async {
          if (failNextUpload) {
            throw Exception('Campus 3G offline');
          }
          uploaded.addAll(batch);
        },
      );

      final t0 = DateTime.utc(2026, 12, 22, 6, 0, 0);

      // Noisy reading (> 25m accuracy) must be rejected
      final noisy = recorder.ingestRawReading(
        latitude: 11.7104,
        longitude: 9.3826,
        accuracyMeters: 45.0,
        speedMps: 5.0,
        headingDeg: 45.0,
        recordedAt: t0,
      );
      expect(noisy, isNull);
      expect(recorder.pendingCount, 0);

      // 1st valid sample accepted
      final p1 = recorder.ingestRawReading(
        latitude: 11.7104,
        longitude: 9.3826,
        accuracyMeters: 5.0,
        speedMps: 0.0,
        headingDeg: 0.0,
        recordedAt: t0,
      );
      expect(p1, isNotNull);

      // Stationary reading 3s later (< 15s throttle) skipped to save battery
      final stationaryTooSoon = recorder.ingestRawReading(
        latitude: 11.7104005,
        longitude: 9.3826005,
        accuracyMeters: 5.0,
        speedMps: 0.1,
        headingDeg: 0.0,
        recordedAt: t0.add(const Duration(seconds: 3)),
      );
      expect(stationaryTooSoon, isNull);

      // Significant movement (~111m north) recorded immediately with Haversine delta
      final p2 = recorder.ingestRawReading(
        latitude: 11.7114,
        longitude: 9.3826,
        accuracyMeters: 4.5,
        speedMps: 6.5,
        headingDeg: 0.0,
        recordedAt: t0.add(const Duration(seconds: 6)),
        tripId: 'trip_42',
      );
      expect(p2, isNotNull);
      expect(p2!.motionState, MotionState.moving);
      expect(p2.distanceDeltaMeters, greaterThan(105));
      expect(recorder.pendingCount, 2);

      // Offline flush keeps samples safely in queue
      final failedCount = await recorder.flush();
      expect(failedCount, 0);
      expect(recorder.pendingCount, 2);

      // Retry flush succeeds when network recovers
      failNextUpload = false;
      final sentCount = await recorder.flush();
      expect(sentCount, 2);
      expect(recorder.pendingCount, 0);
      expect(uploaded.length, 2);
      expect(recorder.recordedTrail.length, 2);
    });

    test('skips REST queue when Socket.IO emits live, preventing duplicate telemetry rows', () {
      var socketOnline = true;
      final liveEmitted = <MotionSample>[];

      final recorder = MotionRecorder(
        uploader: (_) async {},
        realtimeEmitter: (sample) {
          if (!socketOnline) return false;
          liveEmitted.add(sample);
          return true;
        },
      );

      final t0 = DateTime.utc(2026, 12, 22, 6, 0, 0);
      recorder.ingestRawReading(
        latitude: 11.7070,
        longitude: 9.3670,
        accuracyMeters: 5.0,
        speedMps: 4.0,
        headingDeg: 90.0,
        recordedAt: t0,
      );
      expect(liveEmitted.length, 1);
      expect(recorder.pendingCount, 0);

      socketOnline = false;
      recorder.ingestRawReading(
        latitude: 11.7080,
        longitude: 9.3670,
        accuracyMeters: 5.0,
        speedMps: 5.0,
        headingDeg: 0.0,
        recordedAt: t0.add(const Duration(seconds: 6)),
      );
      expect(liveEmitted.length, 1);
      expect(recorder.pendingCount, 1);
    });
  });

  group('FudCampusMap widget', () {
    testWidgets('renders campus place pins and switches between Street and Satellite layers', (tester) async {
      CampusPlace? tapped;
      await tester.pumpWidget(
        MaterialApp(
          theme: FudTheme.light(),
          home: Scaffold(
            body: FudCampusMap(
              useNetworkTiles: false,
              places: const [
                CampusPlace(
                  id: 'p_comp',
                  zoneId: 'z_comp',
                  name: 'Faculty of Computing',
                  category: 'FACULTY',
                  lat: 11.7070,
                  lng: 9.3670,
                ),
              ],
              motionTrail: const [LatLng(11.7070, 9.3670), LatLng(11.7096, 9.3694)],
              onPlaceSelected: (place) => tapped = place,
            ),
          ),
        ),
      );

      expect(find.text('Faculty of Computing'), findsOneWidget);
      await tester.tap(find.text('Faculty of Computing'));
      expect(tapped?.id, 'p_comp');

      // Switch from Street to Satellite
      expect(find.byIcon(Icons.satellite_alt), findsOneWidget);
      await tester.tap(find.byIcon(Icons.satellite_alt));
      await tester.pump();
      expect(find.byIcon(Icons.map), findsOneWidget);
    });

    testWidgets('renders both admin-drawn circle and off-campus polygon zones', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: FudTheme.light(),
          home: const Scaffold(
            body: FudCampusMap(
              useNetworkTiles: false,
              zones: [
                CampusZone(
                  id: 'z_gate3',
                  code: 'GATE_3',
                  name: 'Gate 3',
                  centerLat: 11.7042,
                  centerLng: 9.3646,
                  radiusMeters: 200,
                ),
                CampusZone(
                  id: 'z_off',
                  code: 'YALWAWA_LODGES',
                  name: 'Yalwawa Off-Campus',
                  centerLat: 11.735,
                  centerLng: 9.345,
                  radiusMeters: 800,
                  polygon: [
                    LatLngPoint(lat: 11.730, lng: 9.340),
                    LatLngPoint(lat: 11.730, lng: 9.350),
                    LatLngPoint(lat: 11.740, lng: 9.350),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(FudCampusMap), findsOneWidget);
    });
  });
}
