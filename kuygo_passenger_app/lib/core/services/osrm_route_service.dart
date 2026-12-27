import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class OsrmRouteResult {
  final List<LatLng> points;
  final double distanceKm;
  final int durationMinutes;

  const OsrmRouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
  });
}

/// Mengambil rute jalan asli (polyline, jarak, durasi) dari OSRM.
/// Gratis dan tanpa API key. Mengembalikan null jika offline/timeout.
class OsrmRouteService {
  OsrmRouteService._();

  static Future<OsrmRouteResult?> fetchRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${origin.longitude},${origin.latitude};'
      '${destination.longitude},${destination.latitude}'
      '?overview=full&geometries=geojson',
    );
    try {
      final res = await http.get(url).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final routes = body['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) return null;

      final first = routes.first as Map<String, dynamic>;
      final geom = first['geometry'] as Map<String, dynamic>?;
      final coords = geom?['coordinates'] as List<dynamic>?;
      if (coords == null || coords.isEmpty) return null;

      final pts = coords
          .whereType<List<dynamic>>()
          .where((c) => c.length >= 2)
          .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
          .toList();
      if (pts.isEmpty) return null;

      final distM = (first['distance'] as num?)?.toDouble() ?? 0;
      final durS = (first['duration'] as num?)?.toDouble() ?? 0;
      return OsrmRouteResult(
        points: pts,
        distanceKm: double.parse((distM / 1000).toStringAsFixed(1)),
        durationMinutes: (durS / 60).ceil().clamp(1, 999),
      );
    } catch (_) {
      return null;
    }
  }
}
