import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import '../customer/profile_screen.dart';
import 'driver_active_order_screen.dart';
import 'driver_history_screen.dart';
import 'driver_home_screen.dart';

class DriverShell extends StatefulWidget {
  const DriverShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  static const String guidePrefKey = 'driver_usage_guide_seen_v3';

  static Future<void> showUsageGuide(
    BuildContext context, {
    bool onlyFirstTime = false,
  }) {
    const items = [
      GuideTipItem(
        icon: Icons.radio_button_checked_rounded,
        title: AppStrings.tr('فعّل وضع الاتصال وحدد نطاقك'),
        description:
            AppStrings.tr('قم بتشغيل زر "متصل" واضبط نطاق الكيلومترات حتى تظهر لك الطلبات القريبة في نفس مدينتك فقط.'),
        color: AppTheme.success,
      ),
      GuideTipItem(
        icon: Icons.payments_rounded,
        title: AppStrings.tr('ثمن التوصيل كامل لك 100% (15 د.م كحد أدنى)'),
        description:
            AppStrings.tr('لا يتم اقتطاع أي عمولة من أجر التوصيل! تحصل على ثمن التوصيل كاملاً (أقل ثمن للتوصيل هو 15 د.م).'),
        color: AppTheme.success,
      ),
      GuideTipItem(
        icon: Icons.navigation_rounded,
        title: AppStrings.tr('استخدم الخريطة والملاحة المباشرة'),
        description:
            AppStrings.tr('بعد قبول الطلب، افتح الملاحة للوصول إلى المطعم ثم إلى الزبون بأسرع طريق ممكن مع تحديث موقعك.'),
        color: AppTheme.info,
      ),
      GuideTipItem(
        icon: Icons.verified_rounded,
        title: AppStrings.tr('تأكيد التسليم (رمز OTP أو تأكيد مشترك)'),
        description:
            AppStrings.tr('عند تسليم الطلبية واستلام المبلغ نقداً، أدخل رمز التسليم (OTP) الذي يعطيه لك الزبون، أو أكّد التسليم المشترك لإغلاق الطلب فوراً.'),
        color: AppTheme.primary,
      ),
      GuideTipItem(
        icon: Icons.cancel_outlined,
        title: AppStrings.tr('توضيح سبب الإلغاء عند الطوارئ'),
        description:
            AppStrings.tr('لا تلغِ الطلب إلا لظرف حقيقي، وعند الإلغاء اختر السبب بوضوح ليتم إشعار المطعم والزبون والإدارة.'),
        color: AppTheme.accent,
      ),
    ];

    if (onlyFirstTime) {
      return UsageGuideDialog.showIfFirstTime(
        context,
        prefKey: guidePrefKey,
        title: AppStrings.tr('مرحباً بك يا بطل التوصيل!'),
        subtitle: AppStrings.tr('إرشادات سريعة لعمل مريح ومربح وتقييم ممتاز'),
        headerIcon: Icons.delivery_dining_rounded,
        items: items,
        highlightNote:
            AppStrings.tr('كلما كان توصيلك أسرع وتعاملك أرقى، حصلت على تقييمات أعلى وطلبات أكثر.'),
      );
    }
    return UsageGuideDialog.show(
      context,
      prefKey: guidePrefKey,
      title: AppStrings.tr('مرحباً بك يا بطل التوصيل!'),
      subtitle: AppStrings.tr('إرشادات سريعة لعمل مريح ومربح وتقييم ممتاز'),
      headerIcon: Icons.delivery_dining_rounded,
      items: items,
      highlightNote:
          AppStrings.tr('كلما كان توصيلك أسرع وتعاملك أرقى، حصلت على تقييمات أعلى وطلبات أكثر.'),
    );
  }

  @override
  State<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends State<DriverShell> {
  late int _index = widget.initialIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        DriverShell.showUsageGuide(context, onlyFirstTime: true);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isOffline = !context.watch<ConnectivityService>().isOnline;
    final hasActive = state.activeDriverOrder != null;

    final pages = const [
      DriverHomeScreen(),
      DriverActiveOrderScreen(),
      DriverHistoryScreen(),
      CustomerProfileScreen(),
    ];

    return Scaffold(
      body: WinterSnowOverlay(
        enabled: WinterSnowOverlay.isWinterSeason,
        flakeCount: 22,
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: state.availableOrders.isNotEmpty,
              label: Text('${state.availableOrders.length}'),
              child: const Icon(Icons.list_alt_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: state.availableOrders.isNotEmpty,
              label: Text('${state.availableOrders.length}'),
              child: const Icon(Icons.list_alt_rounded),
            ),
            label: AppStrings.t('nav_available'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: hasActive,
              smallSize: 8,
              child: const Icon(Icons.map_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: hasActive,
              smallSize: 8,
              child: const Icon(Icons.map_rounded),
            ),
            label: AppStrings.t('nav_active_delivery'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.history_outlined),
            selectedIcon: const Icon(Icons.history_rounded),
            label: AppStrings.t('nav_history'),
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
