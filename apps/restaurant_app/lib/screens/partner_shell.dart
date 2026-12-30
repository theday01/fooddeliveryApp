import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';
import 'dashboard_orders_screen.dart';
import 'menu_management_screen.dart';
import 'restaurant_settings_screen.dart';
import 'wallet_screen.dart';

class PartnerShell extends StatefulWidget {
  const PartnerShell({super.key});

  static const String guidePrefKey = 'partner_usage_guide_seen_v2';

  static Future<void> showUsageGuide(
    BuildContext context, {
    bool onlyFirstTime = false,
  }) {
    final items = [
      GuideTipItem(
        icon: Icons.card_giftcard_rounded,
        title: AppStrings.tr('أسبوع مجاني بالكامل لتجربة التطبيق!'),
        description:
            AppStrings.tr('يمكنك استعمال التطبيق واستقبال الطلبات مجاناً لمدة 7 أيام منذ تسجيل مطعمك، وبعد انتهاء الأسبوع يجب تعبئة الرصيد للاستمرار في استقبال الطلبات.'),
        color: AppTheme.success,
      ),
      GuideTipItem(
        icon: Icons.account_balance_wallet_rounded,
        title: AppStrings.tr('تعبئة الرصيد وتنبيه 20 د.م'),
        description:
            AppStrings.tr('أقل مبلغ للتعبئة هو 100 د.م عبر التحويل البنكي أو رمز QR مع إرفاق صورة الوصل (إجباري). يصلك تنبيه عندما يصل رصيدك إلى 20 د.م أو أقل، ولا تُقبل طلبات جديدة إذا كان الرصيد أقل من عمولة الطلب (مع بقاء تعديل الوجبات مفعّلاً).'),
        color: AppTheme.primary,
      ),
      GuideTipItem(
        icon: Icons.percent_rounded,
        title: AppStrings.tr('عمولة 15% على الوجبات فقط — والتوصيل كامل للسائق'),
        description:
            AppStrings.tr('تُخصم عمولة 15% من ثمن الوجبات فقط بعد تأكيد التسليم، ويذهب ثمن التوصيل كاملاً لعامل التوصيل دون أي نقصان (أقل ثمن للتوصيل 15 د.م). مثال: طلب بـ 30 د.م + توصيل 15 د.م ← العمولة 4.50 د.م والسائق يأخذ 15 د.م كاملة.'),
        color: AppTheme.info,
      ),
      GuideTipItem(
        icon: Icons.gavel_rounded,
        title: AppStrings.tr('سياسة إلغاء الطلبات (5 إلغاءات خلال 30 يوماً)'),
        description:
            AppStrings.tr('تجنب إلغاء الطلبات بدون سبب وجيه؛ عند الإلغاء يُطلب منك تحديد السبب، وبعد 5 إلغاءات خلال 30 يوماً يتم حظر الحساب مؤقتاً حمايةً للمنصة من التلاعب.'),
        color: AppTheme.accent,
      ),
      GuideTipItem(
        icon: Icons.receipt_long_rounded,
        title: AppStrings.tr('سجل اقتطاعات شفاف ودعم واتساب سريع'),
        description:
            AppStrings.tr('في تبويب "الرصيد" ستجد سجلاً شفافاً لكل اقتطاع (رقم الطلب، ثمن الوجبات، نسبة 15%، والمبلغ المخصوم). أرسل الوصل عبر واتساب الدعم (+212623422858) للتأكيد السريع.'),
        color: AppTheme.amber,
      ),
    ];

    if (onlyFirstTime) {
      return UsageGuideDialog.showIfFirstTime(
        context,
        prefKey: guidePrefKey,
        title: AppStrings.tr('دليل استخدام تطبيق المطاعم'),
        subtitle: AppStrings.tr('خطوات بسيطة لاستقبال الطلبات وإدارة رصيدك بنجاح'),
        headerIcon: Icons.storefront_rounded,
        items: items,
        highlightNote:
            AppStrings.tr('قريباً سيتم توفير الدفع الإلكتروني المباشر عبر بوابات الدفع داخل التطبيق.'),
      );
    }
    return UsageGuideDialog.show(
      context,
      prefKey: guidePrefKey,
      title: AppStrings.tr('دليل استخدام تطبيق المطاعم'),
      subtitle: AppStrings.tr('خطوات بسيطة لاستقبال الطلبات وإدارة رصيدك بنجاح'),
      headerIcon: Icons.storefront_rounded,
      items: items,
      highlightNote:
          AppStrings.tr('قريباً سيتم توفير الدفع الإلكتروني المباشر عبر بوابات الدفع داخل التطبيق.'),
    );
  }

  @override
  State<PartnerShell> createState() => _PartnerShellState();
}

class _PartnerShellState extends State<PartnerShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      PartnerShell.showUsageGuide(context, onlyFirstTime: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();
    final isOffline = !context.watch<ConnectivityService>().isOnline;
    final pending = state.pendingOrdersCount;
    final needsTopUp = state.needsTopUp;

    final pages = [
      DashboardOrdersScreen(
        onOpenWallet: () => setState(() => _index = 2),
      ),
      const MenuManagementScreen(),
      const WalletScreen(),
      const RestaurantSettingsScreen(),
    ];

    return Scaffold(
      body: WinterSnowOverlay(
        enabled: WinterSnowOverlay.isWinterSeason,
        flakeCount: 24,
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
              isLabelVisible: pending > 0,
              label: Text('$pending'),
              child: const Icon(Icons.receipt_long_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pending > 0,
              label: Text('$pending'),
              child: const Icon(Icons.receipt_long_rounded),
            ),
            label: AppStrings.t('nav_orders'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.restaurant_menu_outlined),
            selectedIcon: const Icon(Icons.restaurant_menu_rounded),
            label: AppStrings.t('nav_menu'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: needsTopUp,
              backgroundColor: AppTheme.accent,
              smallSize: 9,
              child: const Icon(Icons.account_balance_wallet_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: needsTopUp,
              backgroundColor: AppTheme.accent,
              smallSize: 9,
              child: const Icon(Icons.account_balance_wallet_rounded),
            ),
            label: AppStrings.t('nav_wallet'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: AppStrings.t('nav_store'),
          ),
        ],
      ),
    );
  }
}
