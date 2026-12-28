import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';

/// Interactive OpenStreetMap live tracking widget (no API key required).
/// Marker tip points precisely to the exact LatLng coordinate.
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
    this.zoom = 14.5,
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
          width: 44,
          height: 44,
          alignment: Alignment.center,
          child: const _MapPinDot(
            icon: Icons.storefront_rounded,
            color: AppTheme.primary,
          ),
        ),
      );
    }

    if (customerPoint != null) {
      markers.add(
        Marker(
          point: customerPoint!,
          width: 44,
          height: 44,
          alignment: Alignment.center,
          child: const _MapPinDot(
            icon: Icons.home_rounded,
            color: AppTheme.success,
          ),
        ),
      );
    }

    if (driverPoint != null) {
      markers.add(
        Marker(
          point: driverPoint!,
          width: 48,
          height: 48,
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
              size: 24,
            ),
          ),
        ),
      );
    }

    if (pickedPoint != null) {
      markers.add(
        Marker(
          point: pickedPoint!,
          width: 42,
          height: 42,
          alignment: Alignment.topCenter,
          child: const Icon(
            Icons.location_on_rounded,
            color: AppTheme.accent,
            size: 42,
            shadows: [Shadow(color: Colors.black38, blurRadius: 6)],
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          border: Border.all(color: AppTheme.borderColor(context)),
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
                  color: AppTheme.cardColor(context).withAlpha(230),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'OpenStreetMap',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary(context),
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

class _MapPinDot extends StatelessWidget {
  const _MapPinDot({
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(65),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 18),
    );
  }
}
