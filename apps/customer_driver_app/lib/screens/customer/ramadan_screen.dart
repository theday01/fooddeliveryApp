import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'cart_checkout_screen.dart';
import 'meal_detail_screen.dart';

/// Dedicated seasonal Ramadan Hub (midnight navy + warm gold + lanterns)
/// featuring Iftar/Suhoor countdown, Ramadan categories, pre-order time slots,
/// and special notes for customers, drivers, and restaurant partners.
class RamadanHubScreen extends StatefulWidget {
  const RamadanHubScreen({super.key});

  @override
  State<RamadanHubScreen> createState() => _RamadanHubScreenState();
}

class _RamadanHubScreenState extends State<RamadanHubScreen> {
  static const Color _navy = Color(0xFF0E1B3D);
  static const Color _navyDeep = Color(0xFF081026);
  static const Color _gold = Color(0xFFF5B841);
  static const Color _goldSoft = Color(0xFF33270E);

  Timer? _tick;
  DateTime _now = DateTime.now();
  String _selectedKeyword = 'الكل';

  static const _filters = [
    ('الكل', '✨'),
    ('وجبات رمضان', '🌙'),
    ('فطور', '🍽️'),
    ('حريرة', '🥣'),
    ('شباكية', '🍯'),
    ('بريوات', '🥟'),
    ('سلو', '✨'),
    ('مسمن', '🥞'),
    ('سحور', '🌌'),
  ];

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  ({String label, String countdown}) _iftarCountdown() {
    // Approximate Morocco Maghrib Iftar (18:35) and Suhoor end (05:15)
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
          ? 'متبقي تقريباً على أذان المغرب (الإفطار)'
          : 'متبقي تقريباً على وقت السحور / الإمساك',
      countdown: '$hh:$mm:$ss',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final timerInfo = _iftarCountdown();
    final ramadanMeals = state.meals.where((m) {
      if (!m.isAvailable) return false;
      final rest = state.findRestaurant(m.restaurantId);
      if (_selectedKeyword == 'وجبات رمضان') {
        return m.isRamadanMeal ||
            SmartSearchService.matchesMeal(m, rest, 'رمضان') ||
            SmartSearchService.matchesMeal(m, rest, 'فطور') ||
            SmartSearchService.matchesMeal(m, rest, 'حريرة') ||
            SmartSearchService.matchesMeal(m, rest, 'شباكية');
      }
      if (_selectedKeyword == 'الكل') return true;
      return SmartSearchService.matchesMeal(m, rest, _selectedKeyword);
    }).toList()
      ..sort((a, b) {
        if (a.isRamadanMeal == b.isRamadanMeal) return 0;
        return a.isRamadanMeal ? -1 : 1;
      });

    return Scaffold(
      backgroundColor: AppTheme.isDark(context) ? _navyDeep : AppTheme.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: _navy,
            foregroundColor: Colors.white,
            title: const Text(
              'رمضان كريم 🌙',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_navyDeep, _navy, Color(0xFF1F3268)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 56, 20, 18),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _LanternIcon(gold: _gold),
                            Column(
                              children: [
                                const Text(
                                  'فطورك وسحورك يصلك في وقته',
                                  style: TextStyle(
                                    color: _gold,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  timerInfo.label,
                                  style: TextStyle(
                                    color: Colors.white.withAlpha(220),
                                    fontSize: 11.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _goldSoft,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _gold.withAlpha(150),
                                    ),
                                  ),
                                  child: Text(
                                    timerInfo.countdown,
                                    style: const TextStyle(
                                      color: _gold,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            _LanternIcon(gold: _gold),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Pre-order time slot selector
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _gold.withAlpha(140), width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.schedule_rounded, color: _gold),
                            SizedBox(width: 8),
                            Text(
                              'الطلب المسبق للإفطار والسحور',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'احجز موعد التوصيل الآن ليصلك طلبك ساخناً قبل الزحام:',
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
                              selectedColor: _gold.withAlpha(55),
                              onSelected: (_) {
                                state.setRamadanPreorderSlot(
                                  selected ? null : slot,
                                );
                                if (!selected) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'تم اختيار موعد الطلب المسبق: $slot',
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
                  const SizedBox(height: 14),

                  // Benefits row for Drivers & Restaurants
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _navy.withAlpha(24),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _gold.withAlpha(90)),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.delivery_dining_rounded, color: _gold),
                              SizedBox(height: 4),
                              Text(
                                'أولوية لسائقي الإفطار',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                'طلب مضاعف قبل المغرب',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _navy.withAlpha(24),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _gold.withAlpha(90)),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.storefront_rounded, color: _gold),
                              SizedBox(height: 4),
                              Text(
                                'بوكسات عائلية للمطاعم',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                'تحضير مسبق وتنظيم الوقت',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'أقسام المائدة الرمضانية',
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900),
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
                            selectedColor: _gold.withAlpha(55),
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
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: EmptyStateView(
                  icon: Icons.nights_stay_rounded,
                  title: 'لا توجد وجبات في هذا القسم حالياً',
                  subtitle: 'جرّب اختيار "الكل" أو قسم آخر من المائدة الرمضانية.',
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
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _navy,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _gold.withAlpha(170),
                                ),
                              ),
                              child: const Text(
                                '🌙 رمضان',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: _gold,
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
                              : _navy,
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
                                    ? 'أُضيفت "${meal.name}" لطلب مسبق (${state.selectedRamadanSlot})'
                                    : 'تمت إضافة "${meal.name}" إلى السلة',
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
                              : _gold,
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
              backgroundColor: _navy,
              foregroundColor: _gold,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CartCheckoutScreen()),
              ),
              icon: const Icon(Icons.shopping_bag_rounded),
              label: Text(
                'إتمام الطلب (${state.cartItemCount})',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            )
          : null,
    );
  }
}

class _LanternIcon extends StatelessWidget {
  const _LanternIcon({required this.gold});

  final Color gold;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 62,
      decoration: BoxDecoration(
        color: gold.withAlpha(32),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: gold.withAlpha(140)),
      ),
      child: Icon(Icons.nights_stay_rounded, color: gold, size: 28),
    );
  }
}
