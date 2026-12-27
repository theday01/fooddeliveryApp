import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';
import 'dashboard_orders_screen.dart';
import 'menu_management_screen.dart';
import 'restaurant_settings_screen.dart';

class PartnerShell extends StatefulWidget {
  const PartnerShell({super.key});

  @override
  State<PartnerShell> createState() => _PartnerShellState();
}

class _PartnerShellState extends State<PartnerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();
    final isOffline = !context.watch<ConnectivityService>().isOnline;
    final pending = state.pendingOrdersCount;

    final pages = const [
      DashboardOrdersScreen(),
      MenuManagementScreen(),
      RestaurantSettingsScreen(),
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
