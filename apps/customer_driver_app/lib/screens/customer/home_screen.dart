import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import '../location_onboarding_screen.dart';
import 'cart_checkout_screen.dart';
import 'meal_detail_screen.dart';
import 'nearby_restaurants_screen.dart';
import 'order_tracking_screen.dart';
import 'ramadan_screen.dart';
import 'restaurant_detail_screen.dart';

class _RamadanBannerPainter extends CustomPainter {
  const _RamadanBannerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Rect.fromLTWH(0, 0, w, h);
    const gold = Color(0xFFF6C453);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFF061127),
            Color(0xFF0B2644),
            Color(0xFF0A3336),
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    // Warm glow around the fanous badge (RTL start = right side)
    _glow(canvas, Offset(w * 0.89, h * 0.5), 78, gold, 0.30);
    _glow(canvas, Offset(w * 0.45, h * 1.08), w * 0.55, const Color(0xFFF6B94A), 0.20);

    // Stars & tiny sparkles
    final rng = math.Random(73);
    for (int i = 0; i < 26; i++) {
      final sx = rng.nextDouble() * w;
      final sy = rng.nextDouble() * h * 0.62;
      final alpha = 90 + rng.nextInt(140);
      canvas.drawCircle(
        Offset(sx, sy),
        0.6 + rng.nextDouble() * 1.0,
        Paint()..color = const Color(0xFFFFEDB8).withAlpha(alpha),
      );
    }
    _sparkle(canvas, Offset(w * 0.36, h * 0.20), 3.6, const Color(0xFFFFE08A));
    _sparkle(canvas, Offset(w * 0.63, h * 0.14), 2.8, const Color(0xFFFFE8A6));

    // Small golden crescent near the top edge
    final moonCenter = Offset(w * 0.50, h * 0.17);
    final moon = Path()..addOval(Rect.fromCircle(center: moonCenter, radius: 8.5));
    final cut = Path()
      ..addOval(Rect.fromCircle(center: moonCenter + const Offset(3.4, -2.4), radius: 7.4));
    canvas.drawPath(
      Path.combine(PathOperation.difference, moon, cut),
      Paint()..color = const Color(0xFFFFE08A),
    );

    // Subtle mosque & minaret silhouettes at the bottom edge
    final city = Paint()..color = const Color(0xFF030C17).withAlpha(230);
    canvas.drawRect(Rect.fromLTWH(0, h - 16, w, 16), city);
    canvas.drawCircle(Offset(w * 0.08, h - 15), 14, city);
    canvas.drawCircle(Offset(w * 0.92, h - 15), 14, city);
    for (final fx in [0.19, 0.81]) {
      final mx = w * fx;
      canvas.drawRect(Rect.fromLTWH(mx - 2.2, h - 36, 4.4, 36), city);
      final cap = Path()
        ..moveTo(mx - 3.6, h - 36)
        ..quadraticBezierTo(mx, h - 48, mx + 3.6, h - 36)
        ..close();
      canvas.drawPath(cap, city);
    }
    for (final fx in [0.13, 0.23, 0.39, 0.57, 0.73, 0.87]) {
      canvas.drawCircle(
        Offset(w * fx, h - 8),
        1.2,
        Paint()..color = gold.withAlpha(170),
      );
    }

    // Inner gold hairline frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.7), const Radius.circular(21.3)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = gold.withAlpha(135),
    );
  }

  void _glow(Canvas canvas, Offset center, double radius, Color color, double opacity) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withAlpha((opacity * 255).round()),
            color.withAlpha((opacity * 0.35 * 255).round()),
            Colors.transparent,
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  void _sparkle(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + r * 0.2, c.dy - r * 0.2, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + r * 0.2, c.dy + r * 0.2, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - r * 0.2, c.dy + r * 0.2, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - r * 0.2, c.dy - r * 0.2, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FanousGlyphPainter extends CustomPainter {
  const _FanousGlyphPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    const gold = Color(0xFFF6C453);
    const darkBrass = Color(0xFF7A4E12);
    final bodyW = w * 0.56;
    final top = h * 0.16;
    final bodyH = h * 0.58;
    final bodyTop = top + 6;

    // Cord
    canvas.drawLine(
      Offset(cx, 0),
      Offset(cx, top - 2),
      Paint()
        ..color = const Color(0xFFFFE08A)
        ..strokeWidth = 1.3,
    );
    // Warm halo
    canvas.drawCircle(
      Offset(cx, bodyTop + bodyH * 0.5),
      bodyW * 1.25,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFC85A).withAlpha(130),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(cx, bodyTop + bodyH * 0.5),
            radius: bodyW * 1.25,
          ),
        ),
    );
    // Finial diamond
    final finial = Path()
      ..moveTo(cx, top - 1)
      ..lineTo(cx + bodyW * 0.14, top + 4)
      ..lineTo(cx, top + 9)
      ..lineTo(cx - bodyW * 0.14, top + 4)
      ..close();
    canvas.drawPath(finial, Paint()..color = const Color(0xFFFFEDB5));

    // Crown cap
    final cap = Path()
      ..moveTo(cx - bodyW * 0.56, top + 10)
      ..quadraticBezierTo(cx, top + 1, cx + bodyW * 0.56, top + 10)
      ..lineTo(cx + bodyW * 0.40, top + 16)
      ..lineTo(cx - bodyW * 0.40, top + 16)
      ..close();
    canvas.drawPath(cap, Paint()..color = gold);
    canvas.drawPath(
      cap,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = darkBrass,
    );

    // Glass body
    final body = Path()
      ..moveTo(cx - bodyW * 0.50, bodyTop)
      ..lineTo(cx + bodyW * 0.50, bodyTop)
      ..quadraticBezierTo(cx + bodyW * 0.60, bodyTop + bodyH * 0.36,
          cx + bodyW * 0.40, bodyTop + bodyH * 0.66)
      ..quadraticBezierTo(cx + bodyW * 0.22, bodyTop + bodyH * 0.94, cx,
          bodyTop + bodyH)
      ..quadraticBezierTo(cx - bodyW * 0.22, bodyTop + bodyH * 0.94,
          cx - bodyW * 0.40, bodyTop + bodyH * 0.66)
      ..quadraticBezierTo(cx - bodyW * 0.60, bodyTop + bodyH * 0.36,
          cx - bodyW * 0.50, bodyTop)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFFBE8),
            Color(0xFFFFDF8A),
            Color(0xFFEDA53A),
            Color(0xFFC8741A),
          ],
          stops: [0.0, 0.36, 0.76, 1.0],
        ).createShader(Rect.fromLTWH(cx - bodyW * 0.55, bodyTop, bodyW * 1.1, bodyH)),
    );
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = darkBrass,
    );

    // Inner ribs & star motif
    final ribPaint = Paint()
      ..color = darkBrass.withAlpha(175)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(cx, bodyTop + 3),
      Offset(cx, bodyTop + bodyH * 0.9),
      ribPaint,
    );
    canvas.drawLine(
      Offset(cx - bodyW * 0.38, bodyTop + bodyH * 0.44),
      Offset(cx + bodyW * 0.38, bodyTop + bodyH * 0.44),
      ribPaint,
    );
    final star = Path()
      ..moveTo(cx, bodyTop + bodyH * 0.30)
      ..lineTo(cx + bodyW * 0.13, bodyTop + bodyH * 0.44)
      ..lineTo(cx, bodyTop + bodyH * 0.58)
      ..lineTo(cx - bodyW * 0.13, bodyTop + bodyH * 0.44)
      ..close();
    canvas.drawPath(star, Paint()..color = const Color(0xFF8A5B17).withAlpha(190));

    // Bottom cap & tassel
    final bottomCap = Path()
      ..moveTo(cx - bodyW * 0.30, bodyTop + bodyH * 0.95)
      ..lineTo(cx + bodyW * 0.30, bodyTop + bodyH * 0.95)
      ..lineTo(cx + bodyW * 0.15, bodyTop + bodyH * 1.07)
      ..lineTo(cx - bodyW * 0.15, bodyTop + bodyH * 1.07)
      ..close();
    canvas.drawPath(bottomCap, Paint()..color = gold);
    canvas.drawLine(
      Offset(cx, bodyTop + bodyH * 1.07),
      Offset(cx, bodyTop + bodyH * 1.20),
      Paint()
        ..color = gold
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      Offset(cx, bodyTop + bodyH * 1.24),
      bodyW * 0.08,
      Paint()..color = gold,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  final _searchCtrl = TextEditingController();
  String? _selectedCategoryId;
  bool _onlyOffers = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _handleAddToCart(BuildContext context, AppState state, Meal meal) {
    final restaurant = state.findRestaurant(meal.restaurantId);
    if (restaurant == null) return;
    if (!restaurant.isAvailableForOrders) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('unavailable_store_msg'))),
      );
      return;
    }
    if (!restaurant.isOpen) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.tr('عذراً، هذا المطعم مغلق حالياً ولا يستقبل الطلبات.')),
        ),
      );
      return;
    }
    if (state.isDifferentRestaurant(meal)) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(AppStrings.tr('بدء سلة جديدة؟')),
          content: Text(
            AppStrings.tr('سلتك الحالية تحتوي على وجبات من "{0}". هل تريد إفراغها وإضافة وجبة من "{1}"؟', [state.cartRestaurant?.name, restaurant.name]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppStrings.tr('إلغاء')),
            ),
            ElevatedButton(
              onPressed: () {
                state.addToCart(meal, restaurant);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(AppStrings.tr('تمت إضافة "{0}" إلى السلة', [meal.name]))),
                );
              },
              child: Text(AppStrings.tr('نعم، أضف')),
            ),
          ],
        ),
      );
      return;
    }
    state.addToCart(meal, restaurant);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.tr('تمت إضافة "{0}" إلى السلة', [meal.name]))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isOffline = !context.watch<ConnectivityService>().isOnline;
    final query = _searchCtrl.text.trim();

    // Multi-language & multi-dialect smart search
    final filteredMeals = state.meals.where((m) {
      if (!m.isAvailable) return false;
      if (_selectedCategoryId != null && m.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_onlyOffers && !m.hasDiscount) return false;
      if (query.isNotEmpty) {
        final rest = state.findRestaurant(m.restaurantId);
        return SmartSearchService.matchesMeal(m, rest, query);
      }
      return true;
    }).toList();

    final filteredRestaurants = query.isEmpty
        ? state.restaurants
        : state.restaurants
            .where((r) => SmartSearchService.matchesRestaurant(r, query))
            .toList();

    OrderModel? activeOrder;
    for (final o in state.customerOrders) {
      if (o.status.isActive) {
        activeOrder = o;
        break;
      }
    }

    return SafeArea(
      top: !(state.isDemoMode || isOffline),
      child: RefreshIndicator(
        onRefresh: () async {
          if (!context.read<ConnectivityService>().ensureOnline(context)) return;
          await state.loadCatalog();
          await state.refreshUserData();
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const BrandLogo(size: 38),
                        Row(
                          children: [
                            InkWell(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const LocationOnboardingScreen(
                                            isFromSettings: true),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                constraints:
                                    const BoxConstraints(maxWidth: 145),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppTheme.cardColor(context),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: AppTheme.borderColor(context)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.location_on_rounded,
                                        size: 16, color: AppTheme.primary),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        state.activeUserAddress,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const CartCheckoutScreen(),
                                  ),
                                );
                              },
                              icon: Badge(
                                isLabelVisible: state.cartItemCount > 0,
                                label: Text('${state.cartItemCount}'),
                                child: const Icon(Icons.shopping_bag_outlined),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: AppStrings.t('search_meals_hint'),
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close_rounded),
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // PRO Appetite-Driven Hero Banner
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFC82D04),
                        AppTheme.primary,
                        Color(0xFFFF8A3D),
                      ],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withAlpha(75),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(48),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                AppStrings.t('hero_badge'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppStrings.t('hero_title'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                height: 1.25,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppStrings.t('hero_sub'),
                              style: TextStyle(
                                color: Colors.white.withAlpha(235),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(42),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.local_fire_department_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Subtle Winter Season Banner (Dec–Feb)
            if (WinterSnowOverlay.isWinterSeason)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0F2942), Color(0xFF1E4E79)],
                        begin: Alignment.centerRight,
                        end: Alignment.centerLeft,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF7DD3FC).withAlpha(110),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.ac_unit_rounded,
                          color: Color(0xFFBAE6FD),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AppStrings.t('winter_season_badge'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Seasonal Ramadan Banner (active now & 1 week after Ramadan)
            if (state.isRamadanActive)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const RamadanHubScreen(),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: SizedBox(
                        height: 124,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const CustomPaint(
                              painter: _RamadanBannerPainter(),
                            ),
                            Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                14,
                                14,
                                14,
                                14,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 58,
                                    height: 58,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: const RadialGradient(
                                        colors: [
                                          Color(0xFF16405A),
                                          Color(0xFF071C2E),
                                        ],
                                        stops: [0.0, 1.0],
                                      ),
                                      border: Border.all(
                                        color: const Color(0xFFF6C453)
                                            .withAlpha(195),
                                        width: 1.4,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFF6C453)
                                              .withAlpha(75),
                                          blurRadius: 18,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(7),
                                      child: CustomPaint(
                                        painter: const _FanousGlyphPainter(),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          AppStrings.t(
                                            'ramadan_banner_title',
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFFFFE08A),
                                            fontWeight: FontWeight.w900,
                                            fontSize: 14.5,
                                            shadows: [
                                              Shadow(
                                                color: Color(0xAA000000),
                                                blurRadius: 6,
                                                offset: Offset(0, 1),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          AppStrings.t(
                                            'ramadan_banner_sub',
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white
                                                .withAlpha(232),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF6C453)
                                          .withAlpha(45),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFF6C453)
                                            .withAlpha(145),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      color: Color(0xFFFFE08A),
                                      size: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Nearby Restaurants GPS Scan Hero Card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const NearbyRestaurantsScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1F1C1A), Color(0xFF3E3530)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withAlpha(65),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.radar_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.t('gps_scan_title'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                AppStrings.t('gps_scan_sub'),
                                style: TextStyle(
                                  color: Colors.white.withAlpha(210),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            AppStrings.t('gps_btn'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Active order live tracking shortcut card
            if (activeOrder != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              OrderTrackingScreen(orderId: activeOrder!.id),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.primary, AppTheme.primaryDark],
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(45),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.delivery_dining_rounded,
                                color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.tr('طلبك النشط {0}', [activeOrder.orderNumber]),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  AppStrings.tr('{0} • اضغط للتتبع المباشر', [activeOrder.status.arabicLabel]),
                                  style: TextStyle(
                                    color: Colors.white.withAlpha(230),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded,
                              color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Categories
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppStrings.tr('التصنيفات'),
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    FilterChip(
                      selected: _onlyOffers,
                      onSelected: (v) => setState(() => _onlyOffers = v),
                      avatar: Icon(
                        Icons.percent_rounded,
                        size: 16,
                        color: _onlyOffers
                            ? AppTheme.primary
                            : AppTheme.textSecondary(context),
                      ),
                      label: Text(AppStrings.tr('عليها خصومات')),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 46,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: state.categories.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, index) {
                    if (index == 0) {
                      final selected = _selectedCategoryId == null;
                      return ChoiceChip(
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _selectedCategoryId = null),
                        avatar: Icon(
                          Icons.apps_rounded,
                          size: 17,
                          color: selected
                              ? AppTheme.primary
                              : AppTheme.textSecondary(context),
                        ),
                        label: Text(AppStrings.tr('الكل')),
                      );
                    }
                    final cat = state.categories[index - 1];
                    final selected = _selectedCategoryId == cat.id;
                    return ChoiceChip(
                      selected: selected,
                      onSelected: (_) => setState(
                          () => _selectedCategoryId = selected ? null : cat.id),
                      avatar: CategoryIcon(
                        iconName: cat.iconName,
                        categoryName: cat.name,
                        size: 17,
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.textSecondary(context),
                      ),
                      label: Text(AppStrings.tr(cat.name)),
                    );
                  },
                ),
              ),
            ),

            // Restaurants row
            if (filteredRestaurants.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 18, 16, 10),
                  child: Text(
                    AppStrings.tr('أشهر المطاعم'),
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 196,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: filteredRestaurants.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, idx) {
                      final r = filteredRestaurants[idx];
                      return SizedBox(
                        width: 230,
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      RestaurantDetailScreen(restaurant: r),
                                ),
                              );
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Stack(
                                  children: [
                                    NetworkMealImage(
                                      imageUrl: r.coverUrl ?? r.imageUrl,
                                      width: double.infinity,
                                      height: 112,
                                      borderRadius: 0,
                                      fallbackIcon: Icons.storefront_rounded,
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: !r.isAvailableForOrders
                                              ? AppTheme.accent
                                              : (r.isOpen
                                                  ? AppTheme.success
                                                  : AppTheme.mutedSurface(
                                                      context)),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          !r.isAvailableForOrders
                                              ? AppStrings.tr('غير متاح')
                                              : (r.isOpen ? AppStrings.tr('مفتوح') : AppStrings.tr('مغلق')),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                          RatingPill(rating: r.ratingAvg),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Row(
                                        children: [
                                          Icon(Icons.timer_outlined,
                                              size: 14,
                                              color: AppTheme.textSecondary(
                                                  context)),
                                          const SizedBox(width: 4),
                                          Text(
                                            AppStrings.tr('{0} د', [r.avgPrepMinutes]),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.textSecondary(
                                                  context),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Icon(Icons.delivery_dining_outlined,
                                              size: 14,
                                              color: AppTheme.textSecondary(
                                                  context)),
                                          const SizedBox(width: 4),
                                          Text(
                                            AppConfig.formatPrice(
                                                r.deliveryFee),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.textSecondary(
                                                  context),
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
                      );
                    },
                  ),
                ),
              ),
            ],

            // Meals list
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 10),
                child: Text(
                  AppStrings.tr('الوجبات الجاهزة للطلب'),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            if (filteredMeals.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: AppStrings.tr('لا توجد وجبات مطابقة'),
                    subtitle: AppStrings.tr('جرب البحث بلهجة أخرى أو كلمة أقرب.'),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                sliver: SliverList.separated(
                  itemCount: filteredMeals.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, idx) {
                    final meal = filteredMeals[idx];
                    final rest = state.findRestaurant(meal.restaurantId);
                    final isFavMeal = state.isFavoriteMeal(meal.id);
                    final isUnavailable =
                        rest != null && !rest.isAvailableForOrders;
                    final imageCount = meal.allImages.length;
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => MealDetailScreen(meal: meal),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              Stack(
                                children: [
                                  NetworkMealImage(
                                    imageUrl: meal.primaryImage,
                                    width: 96,
                                    height: 96,
                                    borderRadius: 14,
                                  ),
                                  Positioned(
                                    top: 5,
                                    left: 5,
                                    child: InkWell(
                                      onTap: () async {
                                        try {
                                          final added = await state
                                              .toggleFavoriteMeal(meal.id);
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                added
                                                    ? AppStrings.tr('تمت إضافة "{0}" إلى المفضلة', [meal.name])
                                                    : AppStrings.tr('تمت إزالة "{0}" من المفضلة', [meal.name]),
                                              ),
                                            ),
                                          );
                                        } catch (e) {
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  ErrorTranslator.toArabic(e)),
                                            ),
                                          );
                                        }
                                      },
                                      borderRadius: BorderRadius.circular(20),
                                      child: Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withAlpha(115),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          isFavMeal
                                              ? Icons.favorite_rounded
                                              : Icons.favorite_border_rounded,
                                          color: isFavMeal
                                              ? Colors.redAccent
                                              : Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (meal.hasDiscount)
                                    Positioned(
                                      top: 6,
                                      right: 6,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppTheme.accent,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '-${meal.discountPercent}%',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (imageCount > 1)
                                    Positioned(
                                      bottom: 5,
                                      left: 5,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 5, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withAlpha(155),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                                Icons.photo_library_rounded,
                                                size: 10,
                                                color: Colors.white),
                                            const SizedBox(width: 2),
                                            Text(
                                              '$imageCount',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      meal.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    if (rest != null)
                                      Text(
                                        rest.name,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    const SizedBox(height: 3),
                                    Text(
                                      meal.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary(context),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Text(
                                          AppConfig.formatPrice(
                                              meal.finalPrice),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        if (meal.hasDiscount) ...[
                                          const SizedBox(width: 6),
                                          Text(
                                            AppConfig.formatPrice(meal.price),
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                              color: AppTheme.textSecondary(
                                                  context),
                                            ),
                                          ),
                                        ],
                                        const Spacer(),
                                        RatingPill(rating: meal.ratingAvg),
                                        const SizedBox(width: 6),
                                        InkWell(
                                          onTap: () => _handleAddToCart(
                                              context, state, meal),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: Container(
                                            padding: const EdgeInsets.all(7),
                                            decoration: BoxDecoration(
                                              color: isUnavailable
                                                  ? AppTheme.mutedSurface(
                                                      context)
                                                  : AppTheme.primary,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Icon(
                                              isUnavailable
                                                  ? Icons.block_rounded
                                                  : Icons.add_rounded,
                                              color: isUnavailable
                                                  ? AppTheme.textSecondary(
                                                      context)
                                                  : Colors.white,
                                              size: 18,
                                            ),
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
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
