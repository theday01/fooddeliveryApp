import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../services/location_service.dart';
import '../services/route_service.dart';
import '../services/locale_controller.dart';

/// Interactive OpenStreetMap live tracking widget with REAL street-by-street
/// driving route rendering via OSRM (no straight crow-flies line when online!).
class TrackingMapWidget extends StatefulWidget {
  const TrackingMapWidget({
    super.key,
    this.restaurantPoint,
    this.customerPoint,
    this.driverPoint,
    this.pickedPoint,
    this.radiusCenter,
    this.radiusKm,
    this.onTapLocation,
    this.onRouteComputed,
    this.showRoute = true,
    this.height = 280,
    this.borderRadius = 18,
    this.mapController,
    this.zoom = 13.8,
  });

  final LatLng? restaurantPoint;
  final LatLng? customerPoint;
  final LatLng? driverPoint;
  final LatLng? pickedPoint;
  final LatLng? radiusCenter;
  final double? radiusKm;
  final ValueChanged<LatLng>? onTapLocation;
  final ValueChanged<RoadRouteResult>? onRouteComputed;
  final bool showRoute;
  final double height;
  final double borderRadius;
  final MapController? mapController;
  final double zoom;

  @override
  State<TrackingMapWidget> createState() => _TrackingMapWidgetState();
}

class _TrackingMapWidgetState extends State<TrackingMapWidget> {
  RoadRouteResult? _route;
  String _lastRouteKey = '';

  @override
  void initState() {
    super.initState();
    _maybeFetchRoute();
  }

  @override
  void didUpdateWidget(covariant TrackingMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybeFetchRoute();
  }

  List<LatLng> _buildWaypoints() {
    final pts = <LatLng>[];
    if (widget.restaurantPoint != null) pts.add(widget.restaurantPoint!);
    if (widget.driverPoint != null) pts.add(widget.driverPoint!);
    if (widget.customerPoint != null) pts.add(widget.customerPoint!);
    return pts;
  }

  Future<void> _maybeFetchRoute() async {
    if (!widget.showRoute) return;
    final waypoints = _buildWaypoints();
    if (waypoints.length < 2) {
      if (_route != null && mounted) setState(() => _route = null);
      return;
    }

    final key = waypoints
        .map((p) =>
            '${p.latitude.toStringAsFixed(3)},${p.longitude.toStringAsFixed(3)}')
        .join(';');
    if (key == _lastRouteKey) return;
    _lastRouteKey = key;

    final res = await RouteService.getDrivingRoute(waypoints);
    if (!mounted) return;
    setState(() => _route = res);
    widget.onRouteComputed?.call(res);
  }

  LatLng _computeCenter() {
    if (widget.pickedPoint != null) return widget.pickedPoint!;
    if (widget.radiusCenter != null) return widget.radiusCenter!;
    if (widget.driverPoint != null) return widget.driverPoint!;
    if (widget.restaurantPoint != null && widget.customerPoint != null) {
      return LatLng(
        (widget.restaurantPoint!.latitude + widget.customerPoint!.latitude) / 2,
        (widget.restaurantPoint!.longitude + widget.customerPoint!.longitude) /
            2,
      );
    }
    return widget.restaurantPoint ??
        widget.customerPoint ??
        const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
  }

  @override
  Widget build(BuildContext context) {
    final routePoints =
        _route != null && _route!.points.length >= 2 ? _route!.points : _buildWaypoints();
    final markers = <Marker>[];

    if (widget.restaurantPoint != null) {
      markers.add(
        Marker(
          point: widget.restaurantPoint!,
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

    if (widget.customerPoint != null) {
      markers.add(
        Marker(
          point: widget.customerPoint!,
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

    if (widget.driverPoint != null) {
      markers.add(
        Marker(
          point: widget.driverPoint!,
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

    if (widget.pickedPoint != null) {
      markers.add(
        Marker(
          point: widget.pickedPoint!,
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
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          border: Border.all(color: AppTheme.borderColor(context)),
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
        child: Stack(
          children: [
            FlutterMap(
              mapController: widget.mapController,
              options: MapOptions(
                initialCenter: _computeCenter(),
                initialZoom: widget.zoom,
                onTap: widget.onTapLocation != null
                    ? (_, latLng) => widget.onTapLocation!(latLng)
                    : null,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.yallaeat.delivery',
                  maxZoom: 19,
                ),
                if (widget.radiusCenter != null &&
                    widget.radiusKm != null &&
                    widget.radiusKm! > 0)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: widget.radiusCenter!,
                        radius: widget.radiusKm! * 1000,
                        useRadiusInMeter: true,
                        color: AppTheme.primary.withAlpha(28),
                        borderColor: AppTheme.primary,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                if (widget.showRoute && routePoints.length >= 2)
                  PolylineLayer(
                    polylines: [
                      // Crisp outer casing for high road visibility
                      Polyline(
                        points: routePoints,
                        strokeWidth: 7.5,
                        color: Colors.white.withAlpha(220),
                        strokeCap: StrokeCap.round,
                        strokeJoin: StrokeJoin.round,
                      ),
                      Polyline(
                        points: routePoints,
                        strokeWidth: 4.5,
                        color: AppTheme.primary,
                        strokeCap: StrokeCap.round,
                        strokeJoin: StrokeJoin.round,
                        pattern: (_route?.isRealRoadRoute ?? false)
                            ? const StrokePattern.solid()
                            : StrokePattern.dashed(segments: const [8, 6]),
                      ),
                    ],
                  ),
                MarkerLayer(markers: markers),
              ],
            ),

            // Real road distance & ETA pill
            if (_route != null && _route!.distanceKm > 0 && widget.showRoute)
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor(context).withAlpha(235),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(28),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _route!.isRealRoadRoute
                            ? Icons.alt_route_rounded
                            : Icons.route_rounded,
                        size: 15,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        AppStrings.tr('{0} • ~{1} د', [LocationService.formatDistance(_route!.distanceKm), _route!.durationMinutes]),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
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
