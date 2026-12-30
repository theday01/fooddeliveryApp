import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'restaurant_detail_screen.dart';

/// Animated GPS Radar Scan screen that detects the user's location and
/// displays the nearest restaurants sorted by distance.
class NearbyRestaurantsScreen extends StatefulWidget {
  const NearbyRestaurantsScreen({super.key});

  @override
  State<NearbyRestaurantsScreen> createState() =>
      _NearbyRestaurantsScreenState();
}

class _NearbyRestaurantsScreenState extends State<NearbyRestaurantsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _radarCtrl;
  bool _scanning = true;
  bool _isRealGps = false;
  String? _statusNote;
  LatLng _userPoint = const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
  List<({Restaurant restaurant, double distanceKm})> _results = [];

  @override
  void initState() {
    super.initState();
    _radarCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _startScan();
  }

  @override
  void dispose() {
    _radarCtrl.dispose();
    super.dispose();
  }

  Future<void> _startScan() async {
    setState(() {
      _scanning = true;
      _statusNote = null;
    });

    final state = context.read<AppState>();
    final gpsFuture = LocationService.detectLocation();
    // Ensure the radar animation feels intentional and smooth
    final delayFuture = Future<void>.delayed(const Duration(milliseconds: 1900));

    final gps = await gpsFuture;
    await delayFuture;
    if (!mounted) return;

    final userPt = gps.isRealGps ? gps.point : state.activeUserLocation;
    final list = state.restaurants
        .map((r) => (
              restaurant: r,
              distanceKm: LocationService.distanceKm(
                userPt,
                LatLng(r.latitude, r.longitude),
              ),
            ))
        .toList()
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

    setState(() {
      _userPoint = userPt;
      _isRealGps = gps.isRealGps;
      _statusNote = gps.errorMessage;
      _results = list;
      _scanning = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isOffline = !context.watch<ConnectivityService>().isOnline;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr('المطاعم القريبة منك')),
        actions: [
          IconButton(
            onPressed: _scanning ? null : _startScan,
            icon: const Icon(Icons.radar_rounded),
            tooltip: AppStrings.tr('إعادة المسح'),
          ),
        ],
      ),
      body: Column(
        children: [
          OfflineBanner(isOffline: isOffline),
          Expanded(
            child: _scanning ? _buildRadarView() : _buildResultsView(),
          ),
        ],
      ),
    );
  }

  Widget _buildRadarView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 240,
              height: 240,
              child: AnimatedBuilder(
                animation: _radarCtrl,
                builder: (_, __) {
                  return CustomPaint(
                    painter: _RadarPainter(progress: _radarCtrl.value),
                    child: Center(
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppTheme.primary, AppTheme.accent],
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withAlpha(100),
                              blurRadius: 18,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.my_location_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            Text(
              AppStrings.tr('جاري البحث عن أقرب المطاعم إليك...'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.tr('نستخدم نظام GPS لمسح المطاعم المفتوحة في محيطك وترتيبها من الأقرب إليك.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: _isRealGps
              ? AppTheme.softSuccess(context)
              : AppTheme.softPrimary(context),
          child: ListTile(
            leading: Icon(
              _isRealGps ? Icons.gps_fixed_rounded : Icons.location_city_rounded,
              color: _isRealGps ? AppTheme.success : AppTheme.primary,
            ),
            title: Text(
              _isRealGps
                  ? AppStrings.tr('تم تحديد موقعك عبر GPS بدقة')
                  : AppStrings.tr('تم المسح حسب موقعك المحفوظ / الافتراضي'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            subtitle: Text(
              _statusNote ??
                  AppStrings.tr('تم العثور على {0} مطاعم قريبة منك مرتبة بالأقرب.', [_results.length]),
              style: const TextStyle(fontSize: 12),
            ),
            trailing: IconButton(
              onPressed: _startScan,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // For OSRM road route between user & nearest restaurant
        TrackingMapWidget(
          height: 190,
          showRoute: true,
          customerPoint: _userPoint,
          restaurantPoint: _results.isNotEmpty
              ? LatLng(_results.first.restaurant.latitude,
                  _results.first.restaurant.longitude)
              : null,
          zoom: 13.2,
        ),
        const SizedBox(height: 16),
        Text(
          AppStrings.tr('أقرب المطاعم إليك الآن'),
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ..._results.map((entry) {
          final r = entry.restaurant;
          final km = entry.distanceKm;
          final eta = LocationService.estimateMinutes(
            _userPoint,
            LatLng(r.latitude, r.longitude),
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RestaurantDetailScreen(restaurant: r),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      NetworkMealImage(
                        imageUrl: r.imageUrl ?? r.coverUrl,
                        width: 84,
                        height: 84,
                        borderRadius: 14,
                        fallbackIcon: Icons.storefront_rounded,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    r.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                RatingPill(rating: r.ratingAvg),
                              ],
                            ),
                            if (!r.isAvailableForOrders) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.softAccent(context),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  AppStrings.tr('غير متاح حالياً'),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.accent,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 4),
                            Text(
                              r.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary(context),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppTheme.softPrimary(context),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.near_me_rounded,
                                          size: 13, color: AppTheme.primary),
                                      const SizedBox(width: 4),
                                      Text(
                                        LocationService.formatDistance(km),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(Icons.timer_outlined,
                                    size: 14,
                                    color: AppTheme.textSecondary(context)),
                                const SizedBox(width: 3),
                                Text(
                                  AppStrings.tr('~{0} د توصيل', [eta]),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  AppConfig.formatPrice(r.deliveryFee),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    for (var i = 0; i < 3; i++) {
      final t = (progress + i / 3) % 1.0;
      final radius = maxRadius * t;
      final opacity = (1.0 - t).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = AppTheme.primary.withAlpha((opacity * 120).round())
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(center, radius, paint);
      final fillPaint = Paint()
        ..color = AppTheme.primary.withAlpha((opacity * 28).round())
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius, fillPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
