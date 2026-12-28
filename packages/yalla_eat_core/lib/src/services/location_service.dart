import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';

class GpsLocationResult {
  const GpsLocationResult({
    required this.point,
    required this.isRealGps,
    this.accuracyMeters,
    this.errorMessage,
  });

  final LatLng point;
  final bool isRealGps;
  final double? accuracyMeters;
  final String? errorMessage;
}

class LocationService {
  LocationService._();

  /// Requests highest possible GPS accuracy (never returns stale coarse
  /// coordinates silently as "exact").
  static Future<GpsLocationResult> detectLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const GpsLocationResult(
          point: LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
          isRealGps: false,
          errorMessage: 'يرجى تفعيل خدمة تحديد الموقع (GPS) على هاتفك.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const GpsLocationResult(
            point: LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
            isRealGps: false,
            errorMessage:
                'تم رفض صلاحية الموقع. اسمح بالوصول لتحديد الموقع بدقة.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const GpsLocationResult(
          point: LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
          isRealGps: false,
          errorMessage: 'صلاحية الموقع مرفوضة دائماً. فعّلها من إعدادات الهاتف.',
        );
      }

      Position position;
      try {
        // First request best-precision fix (GPS satellite)
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            timeLimit: Duration(seconds: 12),
          ),
        );
      } catch (_) {
        // Fallback to high-accuracy fix if navigation lock times out indoors
        try {
          position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 8),
            ),
          );
        } catch (_) {
          final last = await Geolocator.getLastKnownPosition();
          if (last != null) {
            return GpsLocationResult(
              point: LatLng(last.latitude, last.longitude),
              isRealGps: true,
              accuracyMeters: last.accuracy,
              errorMessage:
                  'تم استخدام آخر موقع محفوظ (دقة تقريبية ±${last.accuracy.round()} م). حرّك الدبوس إن لزم.',
            );
          }
          rethrow;
        }
      }

      return GpsLocationResult(
        point: LatLng(position.latitude, position.longitude),
        isRealGps: true,
        accuracyMeters: position.accuracy,
      );
    } catch (_) {
      return const GpsLocationResult(
        point: LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
        isRealGps: false,
        errorMessage:
            'تعذر الحصول على إشارة GPS حالياً. تأكد من تفعيل الموقع أو حرّك الخريطة يدوياً.',
      );
    }
  }

  static Future<LatLng> getCurrentOrDefault() async {
    final res = await detectLocation();
    return res.point;
  }

  static double distanceKm(LatLng from, LatLng to) {
    const distance = Distance();
    return distance.as(LengthUnit.Kilometer, from, to);
  }

  static String formatDistance(double km) {
    if (km < 1) {
      return '${(km * 1000).round()} م';
    }
    return '${km.toStringAsFixed(1)} كم';
  }

  static int estimateMinutes(LatLng from, LatLng to) {
    final km = distanceKm(from, to);
    final minutes = (km * 3.5 + 3).round();
    return minutes.clamp(2, 90);
  }
}
