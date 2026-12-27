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

  @override
  State<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends State<DriverShell> {
  late int _index = widget.initialIndex;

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
