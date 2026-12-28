import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'location_service.dart';

class RoadRouteResult {
  const RoadRouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
    required this.isRealRoadRoute,
  });

  final List<LatLng> points;
  final double distanceKm;
  final int durationMinutes;
  final bool isRealRoadRoute;
}

/// Real street-by-street driving route service powered by the free OSRM API.
/// Returns actual road geometry, driving distance in km, and realistic ETA.
class RouteService {
  RouteService._();

  static final Map<String, RoadRouteResult> _cache = {};

  static String _cacheKey(List<LatLng> waypoints) {
    return waypoints
        .map((p) =>
            '${p.latitude.toStringAsFixed(4)},${p.longitude.toStringAsFixed(4)}')
        .join(';');
  }

  /// Fetches the actual driving route passing through [waypoints] (2+ points).
  static Future<RoadRouteResult> getDrivingRoute(
      List<LatLng> waypoints) async {
    if (waypoints.length < 2) {
      return RoadRouteResult(
        points: waypoints,
        distanceKm: 0,
        durationMinutes: 0,
        isRealRoadRoute: false,
      );
    }

    final key = _cacheKey(waypoints);
    final cached = _cache[key];
    if (cached != null) return cached;

    try {
      final coords = waypoints
          .map((p) => '${p.longitude.toStringAsFixed(6)},${p.latitude.toStringAsFixed(6)}')
          .join(';');
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/$coords'
        '?overview=full&geometries=geojson',
      );
      final resp = await http.get(
        uri,
        headers: {'User-Agent': 'YallaEatDeliveryApp/2.3'},
      ).timeout(const Duration(seconds: 7));

      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map && decoded['code'] == 'Ok') {
          final routes = decoded['routes'];
          if (routes is List && routes.isNotEmpty) {
            final first = routes.first as Map;
            final geom = first['geometry'] as Map?;
            final rawCoords = geom?['coordinates'];
            if (rawCoords is List && rawCoords.length >= 2) {
              final pts = <LatLng>[];
              for (final c in rawCoords) {
                if (c is List && c.length >= 2) {
                  final lon = (c[0] as num).toDouble();
                  final lat = (c[1] as num).toDouble();
                  pts.add(LatLng(lat, lon));
                }
              }
              final distanceMeters =
                  ((first['distance'] as num?) ?? 0).toDouble();
              final durationSeconds =
                  ((first['duration'] as num?) ?? 0).toDouble();
              final km = distanceMeters / 1000.0;
              final mins = (durationSeconds / 60.0).ceil().clamp(1, 240);
              final res = RoadRouteResult(
                points: pts,
                distanceKm: km,
                durationMinutes: mins,
                isRealRoadRoute: true,
              );
              // Keep cache small
              if (_cache.length > 40) _cache.clear();
              _cache[key] = res;
              return res;
            }
          }
        }
      }
    } catch (_) {
      // Fallback below when offline or OSRM times out.
    }

    double totalKm = 0;
    for (var i = 0; i < waypoints.length - 1; i++) {
      totalKm += LocationService.distanceKm(waypoints[i], waypoints[i + 1]);
    }
    return RoadRouteResult(
      points: waypoints,
      distanceKm: totalKm,
      durationMinutes: (totalKm * 3.5 + 3).round().clamp(2, 180),
      isRealRoadRoute: false,
    );
  }

  /// Opens turn-by-turn navigation in Google Maps for drivers.
  static Future<bool> openExternalNavigation({
    required LatLng destination,
    LatLng? origin,
  }) async {
    final dest = '${destination.latitude},${destination.longitude}';
    final url = origin != null
        ? 'https://www.google.com/maps/dir/?api=1&origin=${origin.latitude},${origin.longitude}&destination=$dest&travelmode=driving'
        : 'https://www.google.com/maps/dir/?api=1&destination=$dest&travelmode=driving';
    final uri = Uri.parse(url);
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
