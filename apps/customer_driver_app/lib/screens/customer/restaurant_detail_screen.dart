import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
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

  Future<void> _toggleFavorite(AppState state, Restaurant r) async {
    try {
      final isFav = await state.toggleFavoriteRestaurant(r.id);
      if (!mounted) return;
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
    }
  }

  Future<void> _shareStore(Restaurant r) async {
    final buffer = StringBuffer()
      ..writeln(AppStrings.tr('اكتشف مطعم "{0}" على تطبيق {1}!', [r.name, AppConfig.brandName]));
    if (r.description.trim().isNotEmpty) {
      buffer.writeln(r.description.trim());
    }
    buffer
      ..writeln(AppStrings.tr('العنوان: {0}', [r.address]))
      ..writeln(AppStrings.tr('رسوم التوصيل: {0}', [AppConfig.formatPrice(r.deliveryFee)]))
      ..writeln('https://yallaeat.app/store/${r.id}');
    await Share.share(buffer.toString().trim(), subject: r.name);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final r = state.findRestaurant(widget.restaurant.id) ?? widget.restaurant;
    final isFav = state.isFavoriteRestaurant(r.id);
    final isUnavailable = !r.isAvailableForOrders;
    final statusLabel = isUnavailable
        ? AppStrings.tr('غير متاح حالياً')
        : (r.isOpen ? AppStrings.tr('مفتوح الآن') : AppStrings.tr('مغلق حالياً'));
    final statusBg = isUnavailable
        ? AppTheme.softAccent(context)
        : (r.isOpen
            ? AppTheme.softSuccess(context)
            : AppTheme.mutedSurface(context));
    final statusFg = isUnavailable
        ? AppTheme.accent
        : (r.isOpen ? AppTheme.success : AppTheme.textSecondary(context));

    final menu = state.meals
        .where((m) => m.restaurantId == r.id && m.isAvailable)
        .toList();
    final soldOut = state.meals
        .where((m) => m.restaurantId == r.id && !m.isAvailable)
        .toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: _TopCircleAction(
                icon: Icons.arrow_back_rounded,
                tooltip: AppStrings.tr('رجوع'),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
            actions: [
              _TopCircleAction(
                icon: Icons.share_rounded,
                tooltip: AppStrings.tr('مشاركة المتجر'),
                onPressed: () => _shareStore(r),
              ),
              const SizedBox(width: 8),
              _TopCircleAction(
                icon: isFav
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                iconColor: isFav ? Colors.redAccent : Colors.white,
                tooltip: isFav ? AppStrings.tr('إزالة من المفضلة') : AppStrings.tr('إضافة للمفضلة'),
                onPressed: () => _toggleFavorite(state, r),
              ),
              const SizedBox(width: 12),
            ],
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
                        colors: [
                          Colors.black38,
                          Colors.transparent,
                          Colors.black54,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.35, 1.0],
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
                          color: statusBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: statusFg,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton.filledTonal(
                        onPressed: isUnavailable
                            ? () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppStrings.t('unavailable_store_msg'),
                                    ),
                                  ),
                                );
                              }
                            : () => CallService.callPhone(context, r.phone),
                        style: isUnavailable
                            ? IconButton.styleFrom(
                                backgroundColor:
                                    AppTheme.mutedSurface(context),
                              )
                            : null,
                        icon: Icon(
                          isUnavailable
                              ? Icons.phone_disabled_rounded
                              : Icons.phone_rounded,
                          color: isUnavailable
                              ? AppTheme.textSecondary(context)
                              : AppTheme.primary,
                        ),
                        tooltip: isUnavailable
                            ? AppStrings.tr('الاتصال غير متاح حالياً')
                            : AppStrings.tr('اتصال مباشر بالمطعم'),
                      ),
                    ],
                  ),
                  if (isUnavailable) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.softAccent(context),
                        borderRadius: BorderRadius.circular(14),
                        border:
                            Border.all(color: AppTheme.accent.withAlpha(90)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppTheme.accent,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              AppStrings.t('unavailable_store_msg'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  if (r.businessType.trim().isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.softPrimary(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.category_rounded,
                            size: 14,
                            color: AppTheme.primary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            r.businessType,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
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
                        AppStrings.tr('رسوم التوصيل: {0} • مدة التحضير: {1} دقيقة', [AppConfig.formatPrice(r.deliveryFee), r.avgPrepMinutes]),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    AppStrings.tr('قائمة الوجبات'),
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ),
          if (menu.isEmpty)
            SliverToBoxAdapter(
              child: EmptyStateView(
                icon: Icons.restaurant_menu_rounded,
                title: AppStrings.tr('لا توجد وجبات متاحة حالياً'),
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
                          backgroundColor: isUnavailable
                              ? AppTheme.mutedSurface(context)
                              : AppTheme.primary,
                        ),
                        onPressed: () {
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
                          if (!r.isOpen) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppStrings.tr('عذراً، هذا المطعم مغلق حالياً ولا يستقبل الطلبات.'),
                                ),
                              ),
                            );
                            return;
                          }
                          state.addToCart(m, r);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content:
                                    Text(AppStrings.tr('تمت إضافة "{0}" إلى السلة', [m.name]))),
                          );
                        },
                        icon: Icon(
                          isUnavailable
                              ? Icons.block_rounded
                              : Icons.add_rounded,
                          color: isUnavailable
                              ? AppTheme.textSecondary(context)
                              : Colors.white,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          if (soldOut.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.block_rounded,
                            color: AppTheme.accent, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            AppStrings.tr('وجبات نفدت حالياً'),
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.tr(
                        'هذه الوجبات غير متوفرة الآن. ستظهر تلقائياً عند توفرها من جديد.',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...soldOut.map(
                      (m) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppTheme.mutedSurface(context),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  m.name,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.softAccent(context),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  AppStrings.tr('نفدت الكمية'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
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
                    Text(
                      AppStrings.tr('تقييمات الزبناء'),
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
                                          rev.reviewerName ?? AppStrings.tr('زبون'),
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
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.verified_rounded,
                                                    size: 11,
                                                    color: AppTheme.success),
                                                SizedBox(width: 3),
                                                Text(
                                                  AppStrings.tr('طلب موثق'),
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

class _TopCircleAction extends StatelessWidget {
  const _TopCircleAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withAlpha(115),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: iconColor, size: 21),
          ),
        ),
      ),
    );
  }
}
