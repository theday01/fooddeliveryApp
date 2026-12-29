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

  static const String guidePrefKey = 'partner_usage_guide_seen_v1';

  static Future<void> showUsageGuide(
    BuildContext context, {
    bool onlyFirstTime = false,
  }) {
    const items = [
      GuideTipItem(
        icon: Icons.card_giftcard_rounded,
        title: 'أسبوع مجاني بالكامل لتجربة التطبيق!',
        description:
            'يمكنك استعمال التطبيق واستقبال الطلبات مجاناً لمدة 7 أيام منذ تسجيل مطعمك، وبعد انتهاء الأسبوع يجب تعبئة الرصيد للاستمرار في استقبال الطلبات.',
        color: AppTheme.success,
      ),
      GuideTipItem(
        icon: Icons.account_balance_wallet_rounded,
        title: 'تعبئة الرصيد وحد الإيقاف (30 د.م)',
        description:
            'أقل مبلغ للتعبئة هو 100 د.م عبر التحويل البنكي أو رمز QR مع إرفاق صورة الوصل (إجباري). إذا وصل رصيدك إلى 30 د.م أو أقل بعد الفترة المجانية، يتوقف استقبال الطلبات مع بقاء تعديل الوجبات مفعّلاً.',
        color: AppTheme.primary,
      ),
      GuideTipItem(
        icon: Icons.gavel_rounded,
        title: 'سياسة إلغاء الطلبات (5 إلغاءات كحد أقصى)',
        description:
            'تجنب إلغاء الطلبات بدون سبب وجيه؛ عند الإلغاء يُطلب منك تحديد السبب، وبعد 5 إلغاءات يتم حظر حساب المطعم تلقائياً حمايةً للمنصة من التلاعب.',
        color: AppTheme.accent,
      ),
      GuideTipItem(
        icon: Icons.percent_rounded,
        title: 'أقل عمولة (5%) وتأكيد التسليم من الطرفين',
        description:
            'تُخصم عمولة 5% فقط بعد أن يضغط كل من الزبون وعامل التوصيل على "تم التوصيل". كما يصلك تنبيه صوتي مخصص لتذكيرك بالطلبات الجديدة حتى لا تنساها.',
        color: AppTheme.info,
      ),
      GuideTipItem(
        icon: Icons.chat_rounded,
        title: 'تفعيل سريع عبر واتساب الدعم',
        description:
            'أرفق صورة الوصل (تصوير بالكاميرا أو من المعرض) في تبويب "الرصيد"، أو أرسله عبر واتساب الدعم (+212623422858) للتأكيد السريع.',
        color: AppTheme.amber,
      ),
    ];

    if (onlyFirstTime) {
      return UsageGuideDialog.showIfFirstTime(
        context,
        prefKey: guidePrefKey,
        title: 'دليل استخدام تطبيق المطاعم',
        subtitle: 'خطوات بسيطة لاستقبال الطلبات وإدارة رصيدك بنجاح',
        headerIcon: Icons.storefront_rounded,
        items: items,
        highlightNote:
            'قريباً سيتم توفير الدفع الإلكتروني المباشر عبر بوابات الدفع داخل التطبيق.',
      );
    }
    return UsageGuideDialog.show(
      context,
      prefKey: guidePrefKey,
      title: 'دليل استخدام تطبيق المطاعم',
      subtitle: 'خطوات بسيطة لاستقبال الطلبات وإدارة رصيدك بنجاح',
      headerIcon: Icons.storefront_rounded,
      items: items,
      highlightNote:
          'قريباً سيتم توفير الدفع الإلكتروني المباشر عبر بوابات الدفع داخل التطبيق.',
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
      body: Column(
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
            label: 'الطلبات',
          ),
          const NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu_rounded),
            label: 'الوجبات',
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
            label: 'الرصيد',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'المطعم',
          ),
        ],
      ),
    );
  }
}
