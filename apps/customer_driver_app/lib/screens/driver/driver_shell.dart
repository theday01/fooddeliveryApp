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

  static const String guidePrefKey = 'driver_usage_guide_seen_v2';

  static Future<void> showUsageGuide(
    BuildContext context, {
    bool onlyFirstTime = false,
  }) {
    const items = [
      GuideTipItem(
        icon: Icons.radio_button_checked_rounded,
        title: 'فعّل وضع الاتصال وحدد نطاقك',
        description:
            'قم بتشغيل زر "متصل" واضبط نطاق الكيلومترات حتى تظهر لك الطلبات القريبة في نفس مدينتك فقط.',
        color: AppTheme.success,
      ),
      GuideTipItem(
        icon: Icons.navigation_rounded,
        title: 'استخدم الخريطة والملاحة المباشرة',
        description:
            'بعد قبول الطلب، افتح الملاحة للوصول إلى المطعم ثم إلى الزبون بأسرع طريق ممكن مع تحديث موقعك.',
        color: AppTheme.info,
      ),
      GuideTipItem(
        icon: Icons.verified_rounded,
        title: 'تأكيد التسليم المشترك (الطرفان معاً)',
        description:
            'عند تسليم الطلبية واستلام المبلغ نقداً، يجب أن يضغط كل منك أنت والزبون على "تأكيد التسليم" لإغلاق الطلب رسمياً.',
        color: AppTheme.primary,
      ),
      GuideTipItem(
        icon: Icons.phone_rounded,
        title: 'تواصل باحترافية وأمان',
        description:
            'تأكد من مطابقة مبلغ التحصيل مع الفاتورة، وتواصل هاتفياً مع الزبون أو المطعم عند الحاجة.',
        color: AppTheme.amber,
      ),
      GuideTipItem(
        icon: Icons.cancel_outlined,
        title: 'توضيح سبب الإلغاء عند الطوارئ',
        description:
            'لا تلغِ الطلب إلا لظرف حقيقي، وعند الإلغاء اختر السبب بوضوح ليتم إشعار المطعم والزبون والإدارة.',
        color: AppTheme.accent,
      ),
    ];

    if (onlyFirstTime) {
      return UsageGuideDialog.showIfFirstTime(
        context,
        prefKey: guidePrefKey,
        title: 'مرحباً بك يا بطل التوصيل!',
        subtitle: 'إرشادات سريعة لعمل مريح ومربح وتقييم ممتاز',
        headerIcon: Icons.delivery_dining_rounded,
        items: items,
        highlightNote:
            'كلما كان توصيلك أسرع وتعاملك أرقى، حصلت على تقييمات أعلى وطلبات أكثر.',
      );
    }
    return UsageGuideDialog.show(
      context,
      prefKey: guidePrefKey,
      title: 'مرحباً بك يا بطل التوصيل!',
      subtitle: 'إرشادات سريعة لعمل مريح ومربح وتقييم ممتاز',
      headerIcon: Icons.delivery_dining_rounded,
      items: items,
      highlightNote:
          'كلما كان توصيلك أسرع وتعاملك أرقى، حصلت على تقييمات أعلى وطلبات أكثر.',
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
              isLabelVisible: state.availableOrders.isNotEmpty,
              label: Text('${state.availableOrders.length}'),
              child: const Icon(Icons.list_alt_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: state.availableOrders.isNotEmpty,
              label: Text('${state.availableOrders.length}'),
              child: const Icon(Icons.list_alt_rounded),
            ),
            label: 'المتاحة',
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
            label: 'التوصيل الحالي',
          ),
          const NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'السجل',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'حسابي',
          ),
        ],
      ),
    );
  }
}
