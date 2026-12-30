import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'meal_detail_screen.dart';
import 'restaurant_detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  Future<void> _toggleRestaurant(
    BuildContext context,
    AppState state,
    Restaurant r,
  ) async {
    try {
      final isFav = await state.toggleFavoriteRestaurant(r.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isFav
                ? AppStrings.tr('تمت إضافة "{0}" إلى المفضلة', [r.name])
                : AppStrings.tr('تمت إزالة "{0}" من المفضلة', [r.name]),
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
    }
  }

  Future<void> _toggleMeal(
    BuildContext context,
    AppState state,
    Meal m,
  ) async {
    try {
      final isFav = await state.toggleFavoriteMeal(m.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isFav
                ? AppStrings.tr('تمت إضافة "{0}" إلى المفضلة', [m.name])
                : AppStrings.tr('تمت إزالة "{0}" من المفضلة', [m.name]),
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
    }
  }

  void _handleAddMeal(BuildContext context, AppState state, Meal meal) {
    final rest = state.findRestaurant(meal.restaurantId);
    if (rest == null) return;
    if (!rest.isAvailableForOrders) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('unavailable_store_msg'))),
      );
      return;
    }
    if (!rest.isOpen) {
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
            AppStrings.tr('سلتك الحالية تحتوي على وجبات من "{0}". هل تريد إفراغها وإضافة "{1}" من "{2}"؟', [state.cartRestaurant?.name, meal.name, rest.name]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppStrings.tr('إلغاء')),
            ),
            ElevatedButton(
              onPressed: () {
                state.addToCart(meal, rest);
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
    state.addToCart(meal, rest);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.tr('تمت إضافة "{0}" إلى السلة', [meal.name]))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final favRestaurants = state.favoriteRestaurants;
    final favMeals = state.favoriteMeals;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppStrings.t('nav_favorites')),
          bottom: TabBar(
            indicatorColor: AppTheme.primary,
            indicatorWeight: 3,
            labelColor: AppTheme.primary,
            unselectedLabelColor: AppTheme.textSecondary(context),
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
            tabs: [
              Tab(
                icon: const Icon(Icons.storefront_rounded, size: 20),
                text: '${AppStrings.t('fav_stores')} (${favRestaurants.length})',
              ),
              Tab(
                icon: const Icon(Icons.fastfood_rounded, size: 20),
                text: '${AppStrings.t('fav_meals')} (${favMeals.length})',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Favorite Stores Tab
            RefreshIndicator(
              onRefresh: () async {
                await state.loadCatalog();
                await state.refreshUserData();
              },
              child: favRestaurants.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        SizedBox(height: 60),
                        EmptyStateView(
                          icon: Icons.favorite_border_rounded,
                          title: AppStrings.tr('لا توجد متاجر في المفضلة بعد'),
                          subtitle:
                              AppStrings.tr('اضغط على زر القلب في أعلى صفحة أي متجر لحفظه هنا والوصول إليه بسرعة.'),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: favRestaurants.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, idx) {
                        final r = favRestaurants[idx];
                        final isUnavailable = !r.isAvailableForOrders;
                        final statusLabel = isUnavailable
                            ? AppStrings.tr('غير متاح حالياً')
                            : (r.isOpen ? AppStrings.tr('مفتوح الآن') : AppStrings.tr('مغلق'));
                        final statusBg = isUnavailable
                            ? AppTheme.softAccent(context)
                            : (r.isOpen
                                ? AppTheme.softSuccess(context)
                                : AppTheme.mutedSurface(context));
                        final statusFg = isUnavailable
                            ? AppTheme.accent
                            : (r.isOpen
                                ? AppTheme.success
                                : AppTheme.textSecondary(context));

                        return Card(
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
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  NetworkMealImage(
                                    imageUrl: r.imageUrl ?? r.coverUrl,
                                    width: 78,
                                    height: 78,
                                    borderRadius: 14,
                                    fallbackIcon: Icons.storefront_rounded,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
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
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ),
                                            RatingPill(rating: r.ratingAvg),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          r.address,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary(
                                                context),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3),
                                              decoration: BoxDecoration(
                                                color: statusBg,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                statusLabel,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: statusFg,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              AppStrings.tr('{0} د • {1}', [r.avgPrepMinutes, AppConfig.formatPrice(r.deliveryFee)]),
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: AppTheme.textSecondary(
                                                    context),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        _toggleRestaurant(context, state, r),
                                    tooltip: AppStrings.tr('إزالة من المفضلة'),
                                    icon: const Icon(
                                      Icons.favorite_rounded,
                                      color: Colors.redAccent,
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

            // Favorite Meals Tab
            RefreshIndicator(
              onRefresh: () async {
                await state.loadCatalog();
                await state.refreshUserData();
              },
              child: favMeals.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        SizedBox(height: 60),
                        EmptyStateView(
                          icon: Icons.favorite_border_rounded,
                          title: AppStrings.tr('لا توجد وجبات في المفضلة بعد'),
                          subtitle:
                              AppStrings.tr('اضغط على أيقونة القلب بجانب أي وجبة لتجدها هنا في أي وقت.'),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: favMeals.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, idx) {
                        final meal = favMeals[idx];
                        final rest = state.findRestaurant(meal.restaurantId);
                        final isUnavailable =
                            rest != null && !rest.isAvailableForOrders;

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
                                  NetworkMealImage(
                                    imageUrl: meal.primaryImage,
                                    width: 82,
                                    height: 82,
                                    borderRadius: 14,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                meal.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14.5,
                                                ),
                                              ),
                                            ),
                                            IconButton(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              onPressed: () => _toggleMeal(
                                                  context, state, meal),
                                              icon: const Icon(
                                                Icons.favorite_rounded,
                                                color: Colors.redAccent,
                                                size: 21,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (rest != null)
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  rest.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppTheme.primary,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              if (isUnavailable) ...[
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 6,
                                                      vertical: 1.5),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.softAccent(
                                                        context),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: Text(
                                                    AppStrings.tr('غير متاح'),
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppTheme.accent,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        const SizedBox(height: 6),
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
                                            const Spacer(),
                                            RatingPill(rating: meal.ratingAvg),
                                            const SizedBox(width: 6),
                                            InkWell(
                                              onTap: () => _handleAddMeal(
                                                  context, state, meal),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.all(7),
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
