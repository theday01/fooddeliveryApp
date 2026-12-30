import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'cart_checkout_screen.dart';
import 'restaurant_detail_screen.dart';

class MealDetailScreen extends StatefulWidget {
  const MealDetailScreen({super.key, required this.meal});

  final Meal meal;

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final meal = widget.meal;
    final rest = state.findRestaurant(meal.restaurantId);
    final isFavMeal = state.isFavoriteMeal(meal.id);
    final isUnavailable = rest != null && !rest.isAvailableForOrders;
    final total = meal.finalPrice * _qty;

    final otherMeals = state.meals
        .where((m) => m.id != meal.id && m.isAvailable)
        .toList();

    final discountedMeals =
        otherMeals.where((m) => m.hasDiscount).take(8).toList();

    final newestMeals = List<Meal>.from(otherMeals)
      ..sort((a, b) => (b.createdAt ?? DateTime(2020))
          .compareTo(a.createdAt ?? DateTime(2020)));

    final sameRestMeals = otherMeals
        .where((m) => m.restaurantId == meal.restaurantId)
        .take(8)
        .toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 290,
            pinned: true,
            actions: [
              Padding(
                padding: const EdgeInsets.only(left: 12, right: 12),
                child: Material(
                  color: Colors.black.withAlpha(115),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () async {
                      try {
                        final isFav = await state.toggleFavoriteMeal(meal.id);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isFav
                                  ? AppStrings.tr('تمت إضافة "{0}" إلى المفضلة', [meal.name])
                                  : AppStrings.tr('تمت إزالة "{0}" من المفضلة', [meal.name]),
                            ),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(ErrorTranslator.toArabic(e))),
                        );
                      }
                    },
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        isFavMeal
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFavMeal ? Colors.redAccent : Colors.white,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: MealGalleryCarousel(
                imageUrls: meal.allImages,
                discountPercent: meal.discountPercent,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (rest != null)
                    Material(
                      color: AppTheme.softPrimary(context),
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  RestaurantDetailScreen(restaurant: rest),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.storefront_rounded,
                                  size: 16, color: AppTheme.primary),
                              const SizedBox(width: 6),
                              Text(
                                rest.name,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.arrow_forward_ios_rounded,
                                  size: 12, color: AppTheme.primary),
                            ],
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    meal.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      RatingPill(rating: meal.ratingAvg, count: meal.ratingCount),
                      const SizedBox(width: 12),
                      Icon(Icons.timer_outlined,
                          size: 17, color: AppTheme.textSecondary(context)),
                      const SizedBox(width: 4),
                      Text(
                        AppStrings.tr('{0} دقيقة للتحضير', [meal.prepMinutes]),
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        AppConfig.formatPrice(meal.finalPrice),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.primary,
                        ),
                      ),
                      if (meal.hasDiscount) ...[
                        const SizedBox(width: 10),
                        Text(
                          AppConfig.formatPrice(meal.price),
                          style: TextStyle(
                            fontSize: 16,
                            decoration: TextDecoration.lineThrough,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.tr('وصف الوجبة'),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    meal.description,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Text(
                            AppStrings.tr('الكمية'),
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          IconButton.filledTonal(
                            onPressed: _qty > 1
                                ? () => setState(() => _qty--)
                                : null,
                            icon: const Icon(Icons.remove_rounded),
                          ),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              '$_qty',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: AppTheme.primary,
                            ),
                            onPressed: () => setState(() => _qty++),
                            icon: const Icon(Icons.add_rounded,
                                color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Related / Newest / Discounted sections
                  if (sameRestMeals.isNotEmpty) ...[
                    const SizedBox(height: 26),
                    _RelatedMealsRow(
                      title: AppStrings.tr('منتجات أخرى من نفس المطعم'),
                      icon: Icons.storefront_rounded,
                      meals: sameRestMeals,
                    ),
                  ],
                  if (discountedMeals.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    _RelatedMealsRow(
                      title: AppStrings.tr('وجبات عليها خصومات'),
                      icon: Icons.local_offer_rounded,
                      iconColor: AppTheme.accent,
                      meals: discountedMeals,
                    ),
                  ],
                  if (newestMeals.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    _RelatedMealsRow(
                      title: AppStrings.tr('المضافة حديثاً'),
                      icon: Icons.new_releases_rounded,
                      iconColor: AppTheme.info,
                      meals: newestMeals.take(8).toList(),
                    ),
                  ],
                  const SizedBox(height: 90),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: rest == null
                ? null
                : () {
                    if (isUnavailable) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(AppStrings.t('unavailable_store_msg')),
                        ),
                      );
                      return;
                    }
                    if (!rest.isOpen) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content:
                                Text(AppStrings.tr('هذا المطعم مغلق حالياً ولا يستقبل الطلبات.'))),
                      );
                      return;
                    }
                    if (state.isDifferentRestaurant(meal)) {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(AppStrings.tr('بدء سلة جديدة؟')),
                          content: Text(
                            AppStrings.tr('سلتك الحالية تحتوي على وجبات من "{0}". هل تريد إفراغها وإضافة "{1}" من "{2}"؟', [state.cartRestaurant?.name, meal.name, rest.name]),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(AppStrings.tr('إلغاء')),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                state.addToCart(meal, rest, quantity: _qty);
                                Navigator.pop(ctx);
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => const CartCheckoutScreen(),
                                  ),
                                );
                              },
                              child: Text(AppStrings.tr('نعم، أضف')),
                            ),
                          ],
                        ),
                      );
                      return;
                    }
                    state.addToCart(meal, rest, quantity: _qty);
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => const CartCheckoutScreen(),
                      ),
                    );
                  },
            icon: Icon(
              isUnavailable
                  ? Icons.block_rounded
                  : Icons.shopping_bag_rounded,
            ),
            label: Text(
              isUnavailable
                  ? AppStrings.tr('هذا المتجر غير متاح حالياً')
                  : (rest != null && !rest.isOpen
                      ? AppStrings.tr('المطعم مغلق حالياً')
                      : AppStrings.tr('أضف إلى السلة • {0}', [AppConfig.formatPrice(total)])),
            ),
          ),
        ),
      ),
    );
  }
}

class _RelatedMealsRow extends StatelessWidget {
  const _RelatedMealsRow({
    required this.title,
    required this.icon,
    required this.meals,
    this.iconColor = AppTheme.primary,
  });

  final String title;
  final IconData icon;
  final Color iconColor;
  final List<Meal> meals;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 19, color: iconColor),
            const SizedBox(width: 6),
            Text(
              title,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 186,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: meals.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, idx) {
              final m = meals[idx];
              return SizedBox(
                width: 148,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MealDetailScreen(meal: m),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            NetworkMealImage(
                              imageUrl: m.primaryImage,
                              width: double.infinity,
                              height: 102,
                              borderRadius: 0,
                            ),
                            if (m.hasDiscount)
                              Positioned(
                                top: 6,
                                right: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 5, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.accent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '-${m.discountPercent}%',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    AppConfig.formatPrice(m.finalPrice),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.primary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const Spacer(),
                                  const Icon(Icons.star_rounded,
                                      size: 13, color: AppTheme.amber),
                                  Text(
                                    m.ratingAvg.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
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
    );
  }
}
