import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'meal_detail_screen.dart';

class RestaurantDetailScreen extends StatefulWidget {
  const RestaurantDetailScreen({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  List<ReviewModel> _reviews = [];

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    final state = context.read<AppState>();
    final data = await state.backend.getReviews(
      targetType: 'restaurant',
      targetId: widget.restaurant.id,
    );
    if (mounted) setState(() => _reviews = data);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final r = widget.restaurant;
    final menu = state.meals
        .where((m) => m.restaurantId == r.id && m.isAvailable)
        .toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                r.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  NetworkMealImage(
                    imageUrl: r.coverUrl ?? r.imageUrl,
                    borderRadius: 0,
                    fallbackIcon: Icons.storefront_rounded,
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.transparent, Colors.black54],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      RatingPill(rating: r.ratingAvg, count: r.ratingCount),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: r.isOpen
                              ? AppTheme.softSuccess(context)
                              : AppTheme.mutedSurface(context),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          r.isOpen ? 'مفتوح الآن' : 'مغلق حالياً',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: r.isOpen
                                ? AppTheme.success
                                : AppTheme.textSecondary(context),
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton.filledTonal(
                        onPressed: () => CallService.callPhone(context, r.phone),
                        icon: const Icon(Icons.phone_rounded,
                            color: AppTheme.primary),
                        tooltip: 'اتصال مباشر بالمطعم',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    r.description,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined,
                          size: 16, color: AppTheme.textSecondary(context)),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          r.address,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.delivery_dining_outlined,
                          size: 16, color: AppTheme.textSecondary(context)),
                      const SizedBox(width: 5),
                      Text(
                        'رسوم التوصيل: ${AppConfig.formatPrice(r.deliveryFee)} • مدة التحضير: ${r.avgPrepMinutes} دقيقة',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'قائمة الوجبات',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ),
          if (menu.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyStateView(
                icon: Icons.restaurant_menu_rounded,
                title: 'لا توجد وجبات متاحة حالياً',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.separated(
                itemCount: menu.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  final m = menu[idx];
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(10),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MealDetailScreen(meal: m),
                          ),
                        );
                      },
                      leading: NetworkMealImage(
                        imageUrl: m.imageUrl,
                        width: 68,
                        height: 68,
                        borderRadius: 12,
                      ),
                      title: Text(
                        m.name,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppConfig.formatPrice(m.finalPrice),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                      trailing: IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                        ),
                        onPressed: () {
                          state.addToCart(m, r);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content:
                                    Text('تمت إضافة "${m.name}" إلى السلة')),
                          );
                        },
                        icon: const Icon(Icons.add_rounded, color: Colors.white),
                      ),
                    ),
                  );
                },
              ),
            ),
          if (_reviews.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    const Text(
                      'تقييمات الزبناء',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    ..._reviews.map(
                      (rev) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          rev.reviewerName ?? 'زبون',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                        ),
                                        if (rev.isVerified) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color:
                                                  AppTheme.softSuccess(context),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.verified_rounded,
                                                    size: 11,
                                                    color: AppTheme.success),
                                                SizedBox(width: 3),
                                                Text(
                                                  'طلب موثق',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppTheme.success,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    RatingPill(rating: rev.rating.toDouble()),
                                  ],
                                ),
                                if (rev.comment.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    rev.comment,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textSecondary(context),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
      ),
    );
  }
}
