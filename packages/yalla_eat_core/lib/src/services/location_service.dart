import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';

class LocationService {
  LocationService._();

  static Future<LatLng> getCurrentOrDefault() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 6),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      return const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
    }
  }

  static double distanceKm(LatLng from, LatLng to) {
    const distance = Distance();
    return distance.as(LengthUnit.Kilometer, from, to);
  }

  static int estimateMinutes(LatLng from, LatLng to) {
    final km = distanceKm(from, to);
    final minutes = (km * 3.5 + 3).round();
    return minutes.clamp(2, 90);
  }
}
