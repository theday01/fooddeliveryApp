import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'cart_checkout_screen.dart';
import 'meal_detail_screen.dart';

/// Seasonal Islamic Ramadan Hub featuring custom-painted mosque skyline,
/// swaying Moroccan brass lanterns (فوانيس), golden crescent & twinkling stars,
/// Moroccan geometric borders, interactive Misbaha / Tasbih (سبحة), Iftar/Suhoor
/// countdown, pre-order slots, and partner-flagged Ramadan meals.
class RamadanHubScreen extends StatefulWidget {
  const RamadanHubScreen({super.key});

  @override
  State<RamadanHubScreen> createState() => _RamadanHubScreenState();
}

class _RamadanHubScreenState extends State<RamadanHubScreen>
    with SingleTickerProviderStateMixin {
  static const Color _nightDeep = Color(0xFF060E21);
  static const Color _nightMid = Color(0xFF0F2046);
  static const Color _emeraldDeep = Color(0xFF0B3B34);
  static const Color _gold = Color(0xFFF6C453);
  static const Color _goldBright = Color(0xFFFFE08A);
  static const Color _goldSoft = Color(0xFF2B220B);

  Timer? _tick;
  late final AnimationController _ambientCtrl;
  DateTime _now = DateTime.now();
  String _selectedKeyword = AppStrings.tr('الكل');

  // Interactive Tasbih / Misbaha (سبحة) state
  int _tasbihCount = 0;
  int _dhikrIndex = 0;
  static List<String> get _adhkar => [
    AppStrings.tr('سبحان الله'),
    AppStrings.tr('الحمد لله'),
    AppStrings.tr('الله أكبر'),
    AppStrings.tr('لا إله إلا الله'),
    AppStrings.tr('أستغفر الله'),
  ];

  static List<(String, String)> get _filters => [
    (AppStrings.tr('الكل'), '✨'),
    (AppStrings.tr('وجبات رمضان'), '🌙'),
    (AppStrings.tr('فطور'), '🍽️'),
    (AppStrings.tr('حريرة'), '🥣'),
    (AppStrings.tr('شباكية'), '🍯'),
    (AppStrings.tr('بريوات'), '🥟'),
    (AppStrings.tr('سلو'), '⭐'),
    (AppStrings.tr('مسمن'), '🥞'),
    (AppStrings.tr('سحور'), '🌌'),
  ];

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _tick?.cancel();
    _ambientCtrl.dispose();
    super.dispose();
  }

  ({String label, String countdown}) _iftarCountdown() {
    final todayIftar = DateTime(_now.year, _now.month, _now.day, 18, 35);
    final tomorrowSuhoor = _now.hour >= 19
        ? DateTime(_now.year, _now.month, _now.day + 1, 5, 15)
        : DateTime(_now.year, _now.month, _now.day, 5, 15);

    final bool waitingForIftar = _now.isBefore(todayIftar) && _now.hour >= 5;
    final target = waitingForIftar ? todayIftar : tomorrowSuhoor;
    final diff = target.difference(_now);
    final hh = diff.inHours.toString().padLeft(2, '0');
    final mm = (diff.inMinutes % 60).toString().padLeft(2, '0');
    final ss = (diff.inSeconds % 60).toString().padLeft(2, '0');

    return (
      label: waitingForIftar
          ? AppStrings.pick(
              ar: 'متبقي تقريباً على أذان المغرب (الإفطار)',
              darija: 'باقي تقريباً على أذان المغرب (الفطور)',
              fr: 'Avant l’appel du Maghrib (Ftour)',
            )
          : AppStrings.pick(
              ar: 'متبقي تقريباً على وقت السحور / الإمساك',
              darija: 'باقي تقريباً على وقت السحور / الإمساك',
              fr: 'Avant le S’hour / Imsak',
            ),
      countdown: '$hh:$mm:$ss',
    );
  }

  void _tapTasbih() {
    HapticFeedback.lightImpact();
    setState(() {
      _tasbihCount++;
      if (_tasbihCount % 33 == 0) {
        HapticFeedback.mediumImpact();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final timerInfo = _iftarCountdown();
    final ramadanMeals = state.meals.where((m) {
      if (!m.isAvailable) return false;
      final rest = state.findRestaurant(m.restaurantId);
      if (_selectedKeyword == AppStrings.tr('وجبات رمضان')) {
        return m.isRamadanMeal ||
            SmartSearchService.matchesMeal(m, rest, AppStrings.tr('رمضان')) ||
            SmartSearchService.matchesMeal(m, rest, AppStrings.tr('فطور')) ||
            SmartSearchService.matchesMeal(m, rest, AppStrings.tr('حريرة')) ||
            SmartSearchService.matchesMeal(m, rest, AppStrings.tr('شباكية'));
      }
      if (_selectedKeyword == AppStrings.tr('الكل')) return true;
      return SmartSearchService.matchesMeal(m, rest, _selectedKeyword);
    }).toList()
      ..sort((a, b) {
        if (a.isRamadanMeal == b.isRamadanMeal) return 0;
        return a.isRamadanMeal ? -1 : 1;
      });

    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: isDark ? _nightDeep : const Color(0xFFF6F2E8),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 330,
            pinned: true,
            backgroundColor: _nightMid,
            foregroundColor: _goldBright,
            title: Text(
              AppStrings.pick(
                ar: 'رمضان مبارك 🌙',
                darija: 'رمضان مبارك كريم 🌙',
                fr: 'Ramadan Moubarak 🌙',
              ),
              style: const TextStyle(
                color: _goldBright,
                fontWeight: FontWeight.w900,
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: AnimatedBuilder(
                animation: _ambientCtrl,
                builder: (_, __) => Stack(
                  fit: StackFit.expand,
                  children: [
                    // Rich Night Sky + Mosque Silhouette + Crescent + Stars + Lanterns
                    CustomPaint(
                      painter: _RamadanHeaderPainter(
                        t: _ambientCtrl.value,
                      ),
                    ),
                    // Foreground greeting & countdown
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 52, 20, 54),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _emeraldDeep.withAlpha(190),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: _gold.withAlpha(140),
                                ),
                              ),
                              child: Text(
                                AppStrings.tr('بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ'),
                                style: TextStyle(
                                  color: _goldBright,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              AppStrings.pick(
                                ar: 'تقبّل الله صيامكم وقيامكم',
                                darija: 'الله يتقبّل صيامكم وقيامكم',
                                fr: 'Qu’Allah accepte votre jeûne et vos prières',
                              ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _gold,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              timerInfo.label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withAlpha(225),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: _goldSoft.withAlpha(220),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: _gold.withAlpha(185),
                                  width: 1.4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _gold.withAlpha(55),
                                    blurRadius: 16,
                                  ),
                                ],
                              ),
                              child: Text(
                                timerInfo.countdown,
                                style: const TextStyle(
                                  color: _goldBright,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Moroccan Zellige Accent Strip
                  SizedBox(
                    height: 14,
                    width: double.infinity,
                    child: CustomPaint(painter: _GeometricDividerPainter()),
                  ),
                  const SizedBox(height: 12),

                  // Interactive Tasbih / Misbaha (سبحة) Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0A2E29), Color(0xFF0F2046)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: _gold.withAlpha(160), width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: _nightDeep.withAlpha(55),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              color: _gold,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                AppStrings.pick(
                                  ar: 'السبحة الإلكترونية الرمضانية',
                                  darija: 'السبحة ديال الذكر',
                                  fr: 'Chapelet numérique (Tasbih)',
                                ),
                                style: const TextStyle(
                                  color: _goldBright,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _tasbihCount = 0),
                              child: Text(
                                AppStrings.pick(
                                  ar: 'تصفير',
                                  darija: 'عاود من الزيرو',
                                  fr: 'Réinit.',
                                ),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Bead arc (Misbaha visual)
                        SizedBox(
                          height: 44,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _MisbahaPainter(
                              activeBeads: _tasbihCount % 33,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: List.generate(_adhkar.length, (i) {
                            final sel = _dhikrIndex == i;
                            return ChoiceChip(
                              selected: sel,
                              backgroundColor: Colors.white.withAlpha(18),
                              selectedColor: _gold,
                              side: BorderSide(
                                color: sel ? _gold : _gold.withAlpha(80),
                              ),
                              onSelected: (_) => setState(() {
                                _dhikrIndex = i;
                                _tasbihCount = 0;
                              }),
                              label: Text(
                                _adhkar[i],
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: sel ? _nightDeep : Colors.white,
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: _tapTasbih,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  _goldBright.withAlpha(235),
                                  _gold,
                                  const Color(0xFFB7791F),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _gold.withAlpha(90),
                                  blurRadius: 18,
                                ),
                              ],
                              border: Border.all(
                                color: Colors.white.withAlpha(170),
                                width: 2,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$_tasbihCount',
                                  style: const TextStyle(
                                    color: _nightDeep,
                                    fontSize: 30,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  '${_tasbihCount % 33} / 33',
                                  style: const TextStyle(
                                    color: _nightMid,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _adhkar[_dhikrIndex],
                          style: const TextStyle(
                            color: _goldBright,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Pre-order time slot selector
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? _nightMid : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _gold.withAlpha(160), width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.schedule_rounded, color: _gold),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                AppStrings.pick(
                                  ar: 'الطلب المسبق للإفطار والسحور',
                                  darija: 'ريزيرفي الفطور ولا السحور قبل الوقت',
                                  fr: 'Précommande Ftour & S’hour',
                                ),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.pick(
                            ar: 'احجز موعد التوصيل الآن ليصلك طلبك ساخناً قبل الأذان:',
                            darija: 'ختار الوقت باش توصلك الماكلة سخونة قبل المغرب:',
                            fr: 'Choisissez votre créneau de livraison avant l’appel :',
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: GlobalMealCatalog.ramadanSlots.map((slot) {
                            final selected = state.selectedRamadanSlot == slot;
                            return ChoiceChip(
                              selected: selected,
                              selectedColor: _gold.withAlpha(70),
                              onSelected: (_) {
                                state.setRamadanPreorderSlot(
                                  selected ? null : slot,
                                );
                                if (!selected) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        AppStrings.pick(
                                          ar: 'تم اختيار موعد الطلب المسبق: $slot',
                                          darija: 'تختار الوقت ديال الكوموند: $slot',
                                          fr: 'Créneau sélectionné : $slot',
                                        ),
                                      ),
                                    ),
                                  );
                                }
                              },
                              label: Text(
                                slot,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    AppStrings.pick(
                      ar: 'أقسام المائدة الرمضانية',
                      darija: 'شهيوات الطبلة ديال رمضان',
                      fr: 'Spécialités du Ramadan',
                    ),
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filters.map((f) {
                        final selected = _selectedKeyword == f.$1;
                        return Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: ChoiceChip(
                            selected: selected,
                            selectedColor: _gold.withAlpha(70),
                            onSelected: (_) =>
                                setState(() => _selectedKeyword = f.$1),
                            label: Text('${f.$2} ${f.$1}'),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          if (ramadanMeals.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: EmptyStateView(
                  icon: Icons.nights_stay_rounded,
                  title: AppStrings.tr('لا توجد وجبات في هذا القسم حالياً'),
                  subtitle: AppStrings.tr('جرّب اختيار "الكل" أو قسم آخر من المائدة الرمضانية.'),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
              sliver: SliverList.separated(
                itemCount: ramadanMeals.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  final meal = ramadanMeals[idx];
                  final rest = state.findRestaurant(meal.restaurantId);
                  final isUnavailable =
                      rest != null && !rest.isAvailableForOrders;
                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: meal.isRamadanMeal
                            ? _gold.withAlpha(155)
                            : AppTheme.borderColor(context),
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(10),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MealDetailScreen(meal: meal),
                        ),
                      ),
                      leading: NetworkMealImage(
                        imageUrl: meal.primaryImage,
                        width: 68,
                        height: 68,
                        borderRadius: 12,
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              meal.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (meal.isRamadanMeal) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _nightMid,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _gold.withAlpha(180),
                                ),
                              ),
                              child: Text(
                                AppStrings.tr('🌙 رمضان'),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: _goldBright,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (rest != null)
                            Text(
                              rest.name,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          Text(
                            AppConfig.formatPrice(meal.finalPrice),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      trailing: IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: isUnavailable
                              ? AppTheme.mutedSurface(context)
                              : _nightMid,
                        ),
                        onPressed: () {
                          if (rest == null) return;
                          if (isUnavailable) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppStrings.t('unavailable_store_msg'),
                                ),
                              ),
                            );
                            return;
                          }
                          state.addToCart(meal, rest);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                state.selectedRamadanSlot != null
                                    ? AppStrings.tr('أُضيفت "{0}" لطلب مسبق ({1})', [meal.name, state.selectedRamadanSlot])
                                    : AppStrings.tr('تمت إضافة "{0}" إلى السلة', [meal.name]),
                              ),
                            ),
                          );
                        },
                        icon: Icon(
                          isUnavailable
                              ? Icons.block_rounded
                              : Icons.add_rounded,
                          color: isUnavailable
                              ? AppTheme.textSecondary(context)
                              : _goldBright,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
      floatingActionButton: state.cartItemCount > 0
          ? FloatingActionButton.extended(
              backgroundColor: _nightMid,
              foregroundColor: _goldBright,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CartCheckoutScreen()),
              ),
              icon: const Icon(Icons.shopping_bag_rounded),
              label: Text(
                '${AppStrings.t('cart')} (${state.cartItemCount})',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            )
          : null,
    );
  }
}

/// Custom painter drawing a starry Ramadan night sky, golden crescent moon,
/// swaying Moroccan lanterns (فوانيس), and a detailed mosque skyline with domes
/// and minarets.
class _RamadanHeaderPainter extends CustomPainter {
  _RamadanHeaderPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Layered night sky with deep navy + emerald horizon
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF020712),
          Color(0xFF071A38),
          Color(0xFF0B2C45),
          Color(0xFF0B3A38),
        ],
        stops: [0.0, 0.36, 0.7, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bg);

    // Warm moon halo + golden horizon glow behind the mosque
    final moonCenter = Offset(w * 0.18, h * 0.24);
    _drawGlow(canvas, moonCenter, 98, const Color(0xFFF6C453), 0.28);
    _drawGlow(canvas, Offset(w * 0.5, h * 0.92), w * 0.62,
        const Color(0xFFF6B94A), 0.18);

    // 2. Twinkling stars + soft four-point sparkles
    final rng = math.Random(1448);
    for (int i = 0; i < 60; i++) {
      final sx = rng.nextDouble() * w;
      final sy = rng.nextDouble() * h * 0.7;
      final sr = 0.7 + rng.nextDouble() * 1.5;
      final twinkle =
          0.32 + 0.68 * (0.5 + 0.5 * math.sin((t * math.pi * 2) + i));
      final p = Paint()
        ..color = const Color(0xFFFFEDB8).withAlpha((twinkle * 215).round());
      canvas.drawCircle(Offset(sx, sy), sr, p);
      if (i % 9 == 0) {
        _drawSparkle(
          canvas,
          Offset(sx, sy),
          3.2 + (i % 4),
          const Color(0xFFFFE08A).withAlpha((twinkle * 165).round()),
        );
      }
    }

    // 3. Glowing golden crescent moon + companion star
    final moonPath = Path()
      ..addOval(Rect.fromCircle(center: moonCenter, radius: 21));
    final cutPath = Path()
      ..addOval(Rect.fromCircle(
        center: moonCenter + const Offset(8.5, -5.5),
        radius: 18.5,
      ));
    final crescent = Path.combine(PathOperation.difference, moonPath, cutPath);
    canvas.drawPath(
      crescent,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF6D5),
            Color(0xFFF6D27A),
            Color(0xFFE0A93C),
          ],
        ).createShader(Rect.fromCircle(center: moonCenter, radius: 22)),
    );
    _drawSparkle(
      canvas,
      Offset(w * 0.30, h * 0.16),
      4.0,
      const Color(0xFFFFE9A8),
    );

    // 4. Ornate Moroccan brass lanterns (fanous) hanging at both edges
    final sway = (t - 0.5) * 0.09;
    _drawLantern(canvas, Offset(w * 0.075, 0), 40, 32, sway);
    _drawLantern(canvas, Offset(w * 0.925, 0), 76, 28, -sway);

    // 5. Glowing layered mosque skyline
    _drawMosqueSkyline(canvas, w, h);
  }

  void _drawGlow(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double opacity,
  ) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withAlpha((opacity * 255).round()),
          color.withAlpha((opacity * 0.38 * 255).round()),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + r * 0.18, c.dy - r * 0.18, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + r * 0.18, c.dy + r * 0.18, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - r * 0.18, c.dy + r * 0.18, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - r * 0.18, c.dy - r * 0.18, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  void _drawMosqueSkyline(Canvas canvas, double w, double h) {
    final baseY = h;
    const groundH = 30.0;
    final gold = const Color(0xFFF6C453);
    final frontPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0E303B),
          Color(0xFF071C26),
          Color(0xFF020910),
        ],
      ).createShader(Rect.fromLTWH(0, baseY - 150, w, 150));
    final backPaint = Paint()..color = const Color(0xFF0A2530).withAlpha(200);

    // Distant skyline buildings & minarets
    canvas.drawRect(Rect.fromLTWH(0, baseY - 28, w, 28), backPaint);
    for (final mx in [w * 0.045, w * 0.955]) {
      canvas.drawRect(Rect.fromLTWH(mx - 5, baseY - 86, 10, 86), backPaint);
      final cap = Path()
        ..moveTo(mx - 6, baseY - 86)
        ..quadraticBezierTo(mx, baseY - 106, mx + 6, baseY - 86)
        ..close();
      canvas.drawPath(cap, backPaint);
    }
    for (final dx in [-0.30, 0.30]) {
      final cx = w * 0.5 + w * dx;
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(cx, baseY - 28),
          width: 54,
          height: 40,
        ),
        math.pi,
        math.pi,
        true,
        backPaint,
      );
    }

    // Ground plaza
    canvas.drawRect(Rect.fromLTWH(0, baseY - groundH, w, groundH), frontPaint);

    final cX = w * 0.5;
    // Main mosque building
    final bodyRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(cX - w * 0.21, baseY - 74, w * 0.42, 50),
      topLeft: const Radius.circular(8),
      topRight: const Radius.circular(8),
    );
    canvas.drawRRect(bodyRect, frontPaint);
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = gold.withAlpha(70),
    );

    // Central onion dome with gold rim & crescent finial
    final dome = Path()
      ..moveTo(cX - 56, baseY - 70)
      ..cubicTo(cX - 56, baseY - 94, cX - 28, baseY - 104, cX, baseY - 124)
      ..cubicTo(cX + 28, baseY - 104, cX + 56, baseY - 94, cX + 56, baseY - 70)
      ..close();
    canvas.drawPath(dome, frontPaint);
    canvas.drawPath(
      dome,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = gold.withAlpha(115),
    );
    canvas.drawLine(
      Offset(cX, baseY - 124),
      Offset(cX, baseY - 140),
      Paint()
        ..color = gold
        ..strokeWidth = 2,
    );
    canvas.drawCircle(Offset(cX, baseY - 142), 3.0, Paint()..color = gold);

    // Side domes
    for (final dx in [-w * 0.18, w * 0.18]) {
      final sc = Offset(cX + dx, baseY - 66);
      final sDome = Path()
        ..moveTo(sc.dx - 25, sc.dy)
        ..cubicTo(
            sc.dx - 25, sc.dy - 17, sc.dx - 12, sc.dy - 25, sc.dx, sc.dy - 33)
        ..cubicTo(
            sc.dx + 12, sc.dy - 25, sc.dx + 25, sc.dy - 17, sc.dx + 25, sc.dy)
        ..close();
      canvas.drawPath(sDome, frontPaint);
      canvas.drawPath(
        sDome,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = gold.withAlpha(85),
      );
      canvas.drawCircle(
          Offset(sc.dx, sc.dy - 35), 2.1, Paint()..color = gold);
    }

    // Twin front minarets
    for (final mx in [w * 0.15, w * 0.85]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(mx, baseY - 52), width: 13, height: 104),
          const Radius.circular(2),
        ),
        frontPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(mx, baseY - 78), width: 21, height: 5),
          const Radius.circular(2),
        ),
        frontPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(mx, baseY - 36), width: 18, height: 4),
          const Radius.circular(2),
        ),
        frontPaint,
      );
      final cap = Path()
        ..moveTo(mx - 8, baseY - 104)
        ..quadraticBezierTo(mx, baseY - 128, mx + 8, baseY - 104)
        ..close();
      canvas.drawPath(cap, frontPaint);
      canvas.drawLine(
        Offset(mx, baseY - 124),
        Offset(mx, baseY - 136),
        Paint()
          ..color = gold
          ..strokeWidth = 1.8,
      );
      canvas.drawCircle(Offset(mx, baseY - 138), 2.6, Paint()..color = gold);
      final winCenter = Offset(mx, baseY - 58);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: winCenter, width: 4, height: 10),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFFFD47A).withAlpha(215),
      );
      _drawGlow(canvas, winCenter, 10, const Color(0xFFFFC85A), 0.24);
    }

    // Warm arched windows on main building
    for (final wx in [-38.0, -19.0, 0.0, 19.0, 38.0]) {
      final center = Offset(cX + wx, baseY - 48);
      final arch = Path()
        ..moveTo(center.dx - 4.4, center.dy + 11)
        ..lineTo(center.dx - 4.4, center.dy - 2)
        ..quadraticBezierTo(
            center.dx - 4.4, center.dy - 9, center.dx, center.dy - 11)
        ..quadraticBezierTo(
            center.dx + 4.4, center.dy - 9, center.dx + 4.4, center.dy - 2)
        ..lineTo(center.dx + 4.4, center.dy + 11)
        ..close();
      canvas.drawPath(
          arch, Paint()..color = const Color(0xFFFFD47A).withAlpha(205));
      _drawGlow(canvas, center, 12, const Color(0xFFFFC85A), 0.22);
    }

    // Side wing arches & gold base trim
    for (final wx in [-w * 0.29, -w * 0.24, w * 0.24, w * 0.29]) {
      final c = Offset(cX + wx, baseY - 45);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: 9, height: 16),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFFF6B94A).withAlpha(165),
      );
    }
    canvas.drawLine(
      Offset(w * 0.08, baseY - groundH + 3),
      Offset(w * 0.92, baseY - groundH + 3),
      Paint()
        ..color = gold.withAlpha(55)
        ..strokeWidth = 1,
    );
  }

  void _drawLantern(
    Canvas canvas,
    Offset anchor,
    double cordLen,
    double bodyW,
    double angle,
  ) {
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(angle);
    final gold = const Color(0xFFF6C453);
    final darkBrass = const Color(0xFF8A5B17);
    final brassShader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFFFEDB5),
        Color(0xFFD9A848),
        Color(0xFF8A5B17),
      ],
    ).createShader(Rect.fromLTWH(-bodyW, cordLen, bodyW * 2, bodyW * 2.4));

    // Hanging cord with small chain links
    canvas.drawLine(
      Offset.zero,
      Offset(0, cordLen),
      Paint()
        ..color = gold.withAlpha(205)
        ..strokeWidth = 1.4,
    );
    for (double y = 6; y < cordLen; y += 8) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, y), width: 3.2, height: 4.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xFFFFE08A).withAlpha(180),
      );
    }

    final bodyTop = cordLen;
    final bodyH = bodyW * 1.45;
    final top = bodyTop + 37;
    final center = Offset(0, top + bodyH * 0.5);

    // Warm radial lantern glow
    _drawGlow(canvas, center, bodyW * 2.5, const Color(0xFFFFC85A), 0.52);

    // Hanging ring & diamond finial
    canvas.drawCircle(
      Offset(0, bodyTop + 2),
      bodyW * 0.11,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFFFFE08A),
    );
    final finial = Path()
      ..moveTo(0, bodyTop)
      ..lineTo(bodyW * 0.12, bodyTop + 8)
      ..lineTo(0, bodyTop + 16)
      ..lineTo(-bodyW * 0.12, bodyTop + 8)
      ..close();
    canvas.drawPath(finial, Paint()..color = const Color(0xFFFFE6A3));

    // Ornate crown cap
    final cap = Path()
      ..moveTo(-bodyW * 0.48, bodyTop + 23)
      ..quadraticBezierTo(0, bodyTop + 7, bodyW * 0.48, bodyTop + 23)
      ..lineTo(bodyW * 0.38, bodyTop + 31)
      ..lineTo(-bodyW * 0.38, bodyTop + 31)
      ..close();
    canvas.drawPath(cap, Paint()..shader = brassShader);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(0, bodyTop + 34), width: bodyW * 0.92, height: bodyW * 0.12),
        const Radius.circular(2),
      ),
      Paint()..color = darkBrass,
    );

    // Glass body with pointed Moroccan arch shape
    final body = Path()
      ..moveTo(-bodyW * 0.48, top + 2)
      ..lineTo(bodyW * 0.48, top + 2)
      ..quadraticBezierTo(bodyW * 0.56, top + bodyH * 0.32,
          bodyW * 0.42, top + bodyH * 0.62)
      ..quadraticBezierTo(bodyW * 0.24, top + bodyH * 0.92, 0, top + bodyH)
      ..quadraticBezierTo(-bodyW * 0.24, top + bodyH * 0.92,
          -bodyW * 0.42, top + bodyH * 0.62)
      ..quadraticBezierTo(-bodyW * 0.56, top + bodyH * 0.32,
          -bodyW * 0.48, top + 2)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFF8DE),
            Color(0xFFFFD873),
            Color(0xFFE89A2B),
            Color(0xFFC76A16),
          ],
          stops: [0.0, 0.35, 0.75, 1.0],
        ).createShader(Rect.fromLTWH(-bodyW * 0.55, top, bodyW * 1.1, bodyH)),
    );
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = bodyW * 0.11
        ..shader = brassShader,
    );

    // Inner arch panel, ribs & star motif
    final inner = Path()
      ..moveTo(-bodyW * 0.28, top + bodyH * 0.18)
      ..quadraticBezierTo(0, top + bodyH * 0.06, bodyW * 0.28, top + bodyH * 0.18)
      ..lineTo(bodyW * 0.28, top + bodyH * 0.58)
      ..quadraticBezierTo(
          bodyW * 0.16, top + bodyH * 0.82, 0, top + bodyH * 0.9)
      ..quadraticBezierTo(
          -bodyW * 0.16, top + bodyH * 0.82, -bodyW * 0.28, top + bodyH * 0.58)
      ..close();
    canvas.drawPath(inner, Paint()..color = Colors.white.withAlpha(38));
    canvas.drawPath(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF9A641A),
    );
    final ribPaint = Paint()
      ..color = const Color(0xFF9A641A).withAlpha(170)
      ..strokeWidth = 1.1;
    canvas.drawLine(
      Offset(0, top + bodyH * 0.14),
      Offset(0, top + bodyH * 0.9),
      ribPaint,
    );
    canvas.drawLine(
      Offset(-bodyW * 0.36, top + bodyH * 0.42),
      Offset(bodyW * 0.36, top + bodyH * 0.42),
      ribPaint,
    );
    canvas.drawLine(
      Offset(-bodyW * 0.32, top + bodyH * 0.62),
      Offset(bodyW * 0.32, top + bodyH * 0.62),
      ribPaint,
    );
    _drawSparkle(
      canvas,
      Offset(0, top + bodyH * 0.42),
      bodyW * 0.17,
      const Color(0xFF8A5B17).withAlpha(190),
    );

    // Bottom cap, finial & tassel
    final bottomCap = Path()
      ..moveTo(-bodyW * 0.30, top + bodyH * 0.96)
      ..lineTo(bodyW * 0.30, top + bodyH * 0.96)
      ..lineTo(bodyW * 0.16, top + bodyH * 1.08)
      ..lineTo(-bodyW * 0.16, top + bodyH * 1.08)
      ..close();
    canvas.drawPath(bottomCap, Paint()..shader = brassShader);
    final tasselTop = top + bodyH * 1.08;
    canvas.drawLine(
      Offset(0, tasselTop),
      Offset(0, tasselTop + bodyH * 0.1),
      Paint()
        ..color = const Color(0xFFD9A848)
        ..strokeWidth = 1.8,
    );
    canvas.drawCircle(
      Offset(0, tasselTop + bodyH * 0.13),
      bodyW * 0.07,
      Paint()..color = const Color(0xFFD9A848),
    );
    for (final dx in [-0.08, 0.0, 0.08]) {
      canvas.drawLine(
        Offset(bodyW * dx, tasselTop + bodyH * 0.17),
        Offset(bodyW * dx * 1.15, tasselTop + bodyH * 0.29),
        Paint()
          ..color = const Color(0xFFD9A848).withAlpha(210)
          ..strokeWidth = 1.2,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RamadanHeaderPainter oldDelegate) =>
      oldDelegate.t != t;
}

/// Moroccan geometric diamond border accent
class _GeometricDividerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()
      ..color = const Color(0xFFD49A2A).withAlpha(180)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final fill = Paint()
      ..color = const Color(0xFFF6C453).withAlpha(120)
      ..style = PaintingStyle.fill;

    final step = 18.0;
    final midY = size.height / 2;
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), gold);

    for (double x = 10; x < size.width - 8; x += step) {
      final path = Path()
        ..moveTo(x, midY - 5)
        ..lineTo(x + 5, midY)
        ..lineTo(x, midY + 5)
        ..lineTo(x - 5, midY)
        ..close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, gold);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Misbaha (سبحة) bead arc visual reflecting tasbih progress (0..33)
class _MisbahaPainter extends CustomPainter {
  _MisbahaPainter({required this.activeBeads});

  final int activeBeads;

  @override
  void paint(Canvas canvas, Size size) {
    const total = 17;
    final lit = ((activeBeads / 33.0) * total).round();
    final cord = Paint()
      ..color = const Color(0xFFF6C453).withAlpha(100)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final path = Path();
    final points = <Offset>[];
    for (int i = 0; i < total; i++) {
      final p = i / (total - 1);
      final x = 14 + p * (size.width - 28);
      final y = size.height * 0.35 + math.sin(p * math.pi) * size.height * 0.45;
      points.add(Offset(x, y));
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, cord);

    for (int i = 0; i < points.length; i++) {
      final isLit = i < lit;
      canvas.drawCircle(
        points[i],
        isLit ? 5.2 : 4.2,
        Paint()
          ..color = isLit
              ? const Color(0xFFFFDE7D)
              : const Color(0xFF1F4D47),
      );
      canvas.drawCircle(
        points[i],
        isLit ? 5.2 : 4.2,
        Paint()
          ..color = const Color(0xFFF6C453).withAlpha(isLit ? 230 : 110)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MisbahaPainter oldDelegate) =>
      oldDelegate.activeBeads != activeBeads;
}
