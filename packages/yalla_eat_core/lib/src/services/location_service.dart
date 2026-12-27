import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';

class GpsLocationResult {
  const GpsLocationResult({
    required this.point,
    required this.isRealGps,
    this.errorMessage,
  });

  final LatLng point;
  final bool isRealGps;
  final String? errorMessage;
}

class LocationService {
  LocationService._();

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
            errorMessage: 'تم رفض صلاحية الموقع. اسمح بالوصول للبحث عن المطاعم القريبة.',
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

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return GpsLocationResult(
        point: LatLng(position.latitude, position.longitude),
        isRealGps: true,
      );
    } catch (_) {
      return const GpsLocationResult(
        point: LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
        isRealGps: false,
        errorMessage: 'تعذر الحصول على الموقع حالياً. تأكد من تفعيل GPS.',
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
