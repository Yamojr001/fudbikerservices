import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

/// Fetches road-following turn-by-turn polylines (OSRM GeoJSON) with local caching
/// and instant direct-line fallback when offline or in headless tests.
class FudRouteService {
  FudRouteService._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 4),
      receiveTimeout: const Duration(seconds: 4),
    ),
  );

  static final Map<String, List<LatLng>> _cache = {};

  static String _cacheKey(LatLng a, LatLng b) {
    // ~40m grid rounding so small GPS jitter hits cache cleanly
    String q(double v) => (v * 2500).round().toString();
    return '${q(a.latitude)},${q(a.longitude)}->${q(b.latitude)},${q(b.longitude)}';
  }

  static Future<List<LatLng>> fetchRoadRoute(
    LatLng from,
    LatLng to, {
    bool allowNetwork = true,
  }) async {
    if (!allowNetwork) {
      return [from, to];
    }

    final key = _cacheKey(from, to);
    final cached = _cache[key];
    if (cached != null) return cached;

    try {
      final url =
          'https://router.project-osrm.org/route/v1/driving/${from.longitude},${from.latitude};${to.longitude},${to.latitude}?overview=full&geometries=geojson';
      final res = await _dio.get<Map<String, dynamic>>(url);
      final routes = res.data?['routes'] as List<dynamic>?;
      if (routes != null && routes.isNotEmpty) {
        final geometry = (routes.first as Map<String, dynamic>)['geometry'] as Map<String, dynamic>?;
        final coords = geometry?['coordinates'] as List<dynamic>?;
        if (coords != null && coords.length >= 2) {
          final pts = coords
              .whereType<List<dynamic>>()
              .where((c) => c.length >= 2)
              .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
              .toList();
          if (pts.length >= 2) {
            if (_cache.length > 60) _cache.clear();
            _cache[key] = pts;
            return pts;
          }
        }
      }
    } catch (_) {
      // Fallback to clean direct route if OSRM is unreachable
    }
    return [from, to];
  }
}
