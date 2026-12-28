import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'order_tracking_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          if (state.unreadNotificationsCount > 0)
            TextButton(
              onPressed: state.markAllNotificationsRead,
              child: const Text('تحديد الكل كمقروء'),
            ),
        ],
      ),
      body: items.isEmpty
          ? const EmptyStateView(
              icon: Icons.notifications_none_rounded,
              title: 'لا توجد إشعارات حالياً',
              subtitle: 'ستصلك تحديثات حالة طلباتك هنا فور حدوثها.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final n = items[idx];
                return Card(
                  color: n.isRead
                      ? AppTheme.cardColor(context)
                      : AppTheme.softPrimary(context),
                  child: ListTile(
                    onTap: () {
                      state.markNotificationRead(n.id);
                      if (n.orderId != null) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                OrderTrackingScreen(orderId: n.orderId!),
                          ),
                        );
                      }
                    },
                    leading: CircleAvatar(
                      backgroundColor: n.isRead
                          ? AppTheme.mutedSurface(context)
                          : AppTheme.primary,
                      child: Icon(
                        Icons.notifications_active_rounded,
                        color: n.isRead
                            ? AppTheme.textSecondary(context)
                            : Colors.white,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      n.title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(n.body),
                  ),
                );
              },
            ),
    );
  }
}
