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
        icon: Icons.account_balance_wallet_rounded,
        title: 'تعبئة الرصيد ضرورية لاستقبال الطلبات',
        description:
            'لكي يظهر متجرك للزبناء وتستقبل طلبات الشراء، يجب أن يكون رصيدك مفعلاً وأعلى من 30 د.م.',
        color: AppTheme.primary,
      ),
      GuideTipItem(
        icon: Icons.warning_amber_rounded,
        title: 'الإيقاف التلقائي عند 30 د.م أو أقل',
        description:
            'إذا وصل رصيدك إلى 30 د.م أو أقل، يتوقف استقبال الطلبات الجديدة فوراً ويظهر للزبون أن المتجر غير متاح حالياً، لكن يمكنك دائماً إضافة وتعديل وجباتك بحرية.',
        color: AppTheme.accent,
      ),
      GuideTipItem(
        icon: Icons.payments_rounded,
        title: 'أقل مبلغ للتعبئة هو 100 د.م',
        description:
            'يمكنك التعبئة عبر التحويل البنكي من جميع البنوك المغربية باستخدام رقم RIB أو رمز QR داخل تبويب "الرصيد".',
        color: AppTheme.success,
      ),
      GuideTipItem(
        icon: Icons.percent_rounded,
        title: 'أقل عمولة في السوق (5% فقط)',
        description:
            'تُخصم عمولة 5% فقط من كل طلب مُسلَّم بنجاح، وهي أقل بكثير من التطبيقات المنافسة، وتُعرض جميع الحركات بشفافية في سجل الرصيد.',
        color: AppTheme.info,
      ),
      GuideTipItem(
        icon: Icons.chat_rounded,
        title: 'تفعيل سريع عبر الوصل أو واتساب',
        description:
            'بعد التحويل، أرفق صورة الوصل في تبويب "الرصيد" أو أرسلها مباشرة عبر واتساب الدعم (+212623422858) لتأكيد التعبئة بسرعة.',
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
