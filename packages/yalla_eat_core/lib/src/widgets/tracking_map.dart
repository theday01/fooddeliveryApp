import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';

/// Interactive OpenStreetMap live tracking widget (no API key required).
/// Supports showing restaurant, driver, and customer pins + route polyline,
/// or acting as a tap-to-pick address map when [onTapLocation] is supplied.
class TrackingMapWidget extends StatelessWidget {
  const TrackingMapWidget({
    super.key,
    this.restaurantPoint,
    this.customerPoint,
    this.driverPoint,
    this.pickedPoint,
    this.onTapLocation,
    this.height = 280,
    this.borderRadius = 18,
    this.mapController,
    this.zoom = 13.8,
  });

  final LatLng? restaurantPoint;
  final LatLng? customerPoint;
  final LatLng? driverPoint;
  final LatLng? pickedPoint;
  final ValueChanged<LatLng>? onTapLocation;
  final double height;
  final double borderRadius;
  final MapController? mapController;
  final double zoom;

  LatLng _computeCenter() {
    if (pickedPoint != null) return pickedPoint!;
    if (driverPoint != null) return driverPoint!;
    if (restaurantPoint != null && customerPoint != null) {
      return LatLng(
        (restaurantPoint!.latitude + customerPoint!.latitude) / 2,
        (restaurantPoint!.longitude + customerPoint!.longitude) / 2,
      );
    }
    return restaurantPoint ??
        customerPoint ??
        const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
  }

  List<LatLng> _buildRoutePoints() {
    final pts = <LatLng>[];
    if (restaurantPoint != null) pts.add(restaurantPoint!);
    if (driverPoint != null) pts.add(driverPoint!);
    if (customerPoint != null) pts.add(customerPoint!);
    return pts;
  }

  @override
  Widget build(BuildContext context) {
    final routePoints = _buildRoutePoints();
    final markers = <Marker>[];

    if (restaurantPoint != null) {
      markers.add(
        Marker(
          point: restaurantPoint!,
          width: 48,
          height: 54,
          alignment: Alignment.topCenter,
          child: const _MapPin(
            icon: Icons.storefront_rounded,
            color: AppTheme.primary,
            label: 'المطعم',
          ),
        ),
      );
    }

    if (customerPoint != null) {
      markers.add(
        Marker(
          point: customerPoint!,
          width: 48,
          height: 54,
          alignment: Alignment.topCenter,
          child: const _MapPin(
            icon: Icons.home_rounded,
            color: AppTheme.success,
            label: 'الزبون',
          ),
        ),
      );
    }

    if (driverPoint != null) {
      markers.add(
        Marker(
          point: driverPoint!,
          width: 54,
          height: 60,
          alignment: Alignment.center,
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.info,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.info.withAlpha(110),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(
              Icons.delivery_dining_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
        ),
      );
    }

    if (pickedPoint != null) {
      markers.add(
        Marker(
          point: pickedPoint!,
          width: 48,
          height: 54,
          alignment: Alignment.topCenter,
          child: const _MapPin(
            icon: Icons.location_on_rounded,
            color: AppTheme.accent,
            label: 'الموقع',
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          border: Border.all(color: AppTheme.border),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: Stack(
          children: [
            FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: _computeCenter(),
                initialZoom: zoom,
                onTap: onTapLocation != null
                    ? (_, latLng) => onTapLocation!(latLng)
                    : null,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.yallaeat.delivery',
                  maxZoom: 19,
                ),
                if (routePoints.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: routePoints,
                        strokeWidth: 4.5,
                        color: AppTheme.primary,
                      ),
                    ],
                  ),
                MarkerLayer(markers: markers),
              ],
            ),
            Positioned(
              left: 10,
              bottom: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(220),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'OpenStreetMap',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(55),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 17),
        ),
        Container(
          margin: const EdgeInsets.only(top: 2),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(30),
                blurRadius: 3,
              ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
