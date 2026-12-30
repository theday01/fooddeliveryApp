import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'cart_checkout_screen.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  late int _index = widget.initialIndex;

  static const String _guidePrefKey = 'customer_usage_guide_seen_v1';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      UsageGuideDialog.showIfFirstTime(
        context,
        prefKey: _guidePrefKey,
        title: AppStrings.tr('مرحباً بك في {0}', [AppConfig.brandName]),
        subtitle: AppStrings.tr('نصائح سريعة لأفضل تجربة طلب وتوصيل'),
        headerIcon: Icons.fastfood_rounded,
        items: [
          GuideTipItem(
            icon: Icons.location_on_rounded,
            title: AppStrings.tr('حدد عنوانك بدقة على الخريطة'),
            description:
                AppStrings.tr('تحديد موقعك الصحيح يساعد في عرض أقرب المطاعم إليك ويسرّع وصول المندوب إلى باب بيتك.'),
            color: AppTheme.primary,
          ),
          GuideTipItem(
            icon: Icons.favorite_rounded,
            title: AppStrings.tr('استفد من المفضلات ومشاركة المتاجر'),
            description:
                AppStrings.tr('احفظ مطاعمك ووجباتك المفضلة في تبويب "المفضلات"، وشارك أي متجر تحبه مع أصدقائك بضغطة زر.'),
            color: Colors.redAccent,
          ),
          GuideTipItem(
            icon: Icons.payments_rounded,
            title: AppStrings.tr('الدفع نقداً عند الاستلام بكل أمان'),
            description:
                AppStrings.tr('راجع تفاصيل سلتك وتأكد من رقم هاتفك قبل تأكيد الطلب، وتأكد من استلام كامل طلبك قبل إنهاء التوصيل.'),
            color: AppTheme.success,
          ),
          GuideTipItem(
            icon: Icons.delivery_dining_rounded,
            title: AppStrings.tr('تتبّع مباشر وتقييم موثّق'),
            description:
                AppStrings.tr('تابع مسار طلبك لحظة بلحظة، وبعد الاستلام شارك تقييمك الحقيقي للمطعم والمندوب لمساعدة الآخرين.'),
            color: AppTheme.info,
          ),
          GuideTipItem(
            icon: Icons.storefront_rounded,
            title: AppStrings.tr('المطاعم غير المتاحة مؤقتاً'),
            description:
                AppStrings.tr('إذا ظهرت لك رسالة بأن متجراً غير متاح حالياً، يمكنك بكل بساطة اختيار مطعم آخر مفتوح ومتاح للطلب فوراً.'),
            color: AppTheme.amber,
          ),
        ],
        highlightNote:
            AppStrings.tr('لأفضل خدمة، اجعل هاتفك متاحاً بعد تأكيد الطلب حتى يتواصل معك المندوب بسهولة.'),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isOffline = !context.watch<ConnectivityService>().isOnline;
    final unread = state.unreadNotificationsCount;
    final cartCount = state.cartItemCount;

    final pages = const [
      CustomerHomeScreen(),
      FavoritesScreen(),
      CustomerOrdersScreen(),
      NotificationsScreen(),
      CustomerProfileScreen(),
    ];

    return Scaffold(
      body: WinterSnowOverlay(
        enabled: WinterSnowOverlay.isWinterSeason,
        child: Column(
          children: [
            if (state.isDemoMode || isOffline)
              SafeArea(
                bottom: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OfflineBanner(isOffline: isOffline),
                    DemoModeBanner(isDemo: state.isDemoMode),
                  ],
                ),
              ),
            Expanded(child: pages[_index]),
          ],
        ),
      ),
      floatingActionButton: (_index == 0 && cartCount > 0)
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const CartCheckoutScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.shopping_bag_rounded),
              label: Text(
                '${AppStrings.t('cart')} ($cartCount) • ${AppConfig.formatPrice(state.cartTotal)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: AppStrings.t('nav_home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_border_rounded),
            selectedIcon: const Icon(Icons.favorite_rounded),
            label: AppStrings.t('nav_favorites'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: AppStrings.t('nav_orders'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_rounded),
            ),
            label: AppStrings.t('nav_notifications'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: AppStrings.t('nav_profile'),
          ),
        ],
      ),
    );
  }
}
