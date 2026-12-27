import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'cart_checkout_screen.dart';
import 'meal_detail_screen.dart';
import 'order_tracking_screen.dart';
import 'restaurant_detail_screen.dart';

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
    if (state.isDifferentRestaurant(meal)) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('بدء سلة جديدة؟'),
          content: Text(
            'سلتك الحالية تحتوي على وجبات من "${state.cartRestaurant?.name}". هل تريد إفراغها وإضافة وجبة من "${restaurant.name}"؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                state.addToCart(meal, restaurant);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تمت إضافة "${meal.name}" إلى السلة')),
                );
              },
              child: const Text('نعم، أضف'),
            ),
          ],
        ),
      );
      return;
    }
    state.addToCart(meal, restaurant);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تمت إضافة "${meal.name}" إلى السلة')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final query = _searchCtrl.text.trim().toLowerCase();

    final filteredMeals = state.meals.where((m) {
      if (!m.isAvailable) return false;
      if (_selectedCategoryId != null && m.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_onlyOffers && !m.hasDiscount) return false;
      if (query.isNotEmpty) {
        final restName =
            state.findRestaurant(m.restaurantId)?.name.toLowerCase() ?? '';
        return m.name.toLowerCase().contains(query) ||
            m.description.toLowerCase().contains(query) ||
            restName.contains(query);
      }
      return true;
    }).toList();

    OrderModel? activeOrder;
    for (final o in state.customerOrders) {
      if (o.status.isActive) {
        activeOrder = o;
        break;
      }
    }

    return SafeArea(
      top: !state.isDemoMode,
      child: RefreshIndicator(
        onRefresh: () async {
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.border),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.location_on_rounded,
                                      size: 16, color: AppTheme.primary),
                                  SizedBox(width: 4),
                                  Text(
                                    AppConfig.defaultCityName,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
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
                        hintText: 'ابحث عن وجبة أو مطعم...',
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

            // Active order live tracking shortcut card
            if (activeOrder != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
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
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withAlpha(65),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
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
                                  'طلبك النشط ${activeOrder.orderNumber}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  '${activeOrder.status.arabicLabel} • اضغط للتتبع المباشر',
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

            // Promo Coupon Banner
            if (state.coupons.isNotEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 112,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: state.coupons.where((c) => c.isActive).length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, idx) {
                      final activeCoupons =
                          state.coupons.where((c) => c.isActive).toList();
                      final c = activeCoupons[idx];
                      return Container(
                        width: 265,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: idx.isEven
                                ? [const Color(0xFF1F1C1A), const Color(0xFF3E3530)]
                                : [AppTheme.amber, const Color(0xFFEA580C)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'خصم ${c.discountPercent}%',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    'كود: ${c.code}',
                                    style: TextStyle(
                                      color: Colors.white.withAlpha(235),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'للطلب من ${AppConfig.formatPrice(c.minOrderAmount)}',
                                    style: TextStyle(
                                      color: Colors.white.withAlpha(200),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(35),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.local_offer_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

            // Categories
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'التصنيفات',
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
                            : AppTheme.inkSecondary,
                      ),
                      label: const Text('العروض فقط'),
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
                              : AppTheme.inkSecondary,
                        ),
                        label: const Text('الكل'),
                      );
                    }
                    final cat = state.categories[index - 1];
                    final selected = _selectedCategoryId == cat.id;
                    return ChoiceChip(
                      selected: selected,
                      onSelected: (_) => setState(
                          () => _selectedCategoryId = selected ? null : cat.id),
                      avatar: Icon(
                        mapCategoryIcon(cat.iconName),
                        size: 17,
                        color:
                            selected ? AppTheme.primary : AppTheme.inkSecondary,
                      ),
                      label: Text(cat.name),
                    );
                  },
                ),
              ),
            ),

            // Restaurants horizontal row
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 18, 16, 10),
                child: Text(
                  'أشهر المطاعم',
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
                  itemCount: state.restaurants.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final r = state.restaurants[idx];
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
                                        color: r.isOpen
                                            ? AppTheme.success
                                            : AppTheme.inkSecondary,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        r.isOpen ? 'مفتوح' : 'مغلق',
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
                                        const Icon(Icons.timer_outlined,
                                            size: 14,
                                            color: AppTheme.inkSecondary),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${r.avgPrepMinutes} د',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.inkSecondary,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        const Icon(
                                            Icons.delivery_dining_outlined,
                                            size: 14,
                                            color: AppTheme.inkSecondary),
                                        const SizedBox(width: 4),
                                        Text(
                                          AppConfig.formatPrice(r.deliveryFee),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.inkSecondary,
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

            // Meals list
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 10),
                child: Text(
                  'الوجبات الجاهزة للطلب',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            if (filteredMeals.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: 'لا توجد وجبات مطابقة',
                    subtitle: 'جرب تغيير التصنيف أو كلمة البحث.',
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
                                    imageUrl: meal.imageUrl,
                                    width: 96,
                                    height: 96,
                                    borderRadius: 14,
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
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.inkSecondary,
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
                                            color: AppTheme.ink,
                                          ),
                                        ),
                                        if (meal.hasDiscount) ...[
                                          const SizedBox(width: 6),
                                          Text(
                                            AppConfig.formatPrice(meal.price),
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                              color: AppTheme.inkSecondary,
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
                                              color: AppTheme.primary,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: const Icon(
                                              Icons.add_rounded,
                                              color: Colors.white,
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
