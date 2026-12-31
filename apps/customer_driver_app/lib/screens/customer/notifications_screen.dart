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
        title: Text(AppStrings.t('notifications_title')),
        actions: [
          if (state.unreadNotificationsCount > 0)
            TextButton(
              onPressed: state.markAllNotificationsRead,
              child: Text(AppStrings.t('mark_all_read')),
            ),
        ],
      ),
      body: items.isEmpty
          ? EmptyStateView(
              icon: Icons.notifications_none_rounded,
              title: AppStrings.pick(
                ar: 'لا توجد إشعارات حالياً',
                darija: 'ما كاين حتى تنبيه دابا',
                fr: 'Aucune notification',
              ),
              subtitle: AppStrings.pick(
                ar: 'ستصلك تحديثات حالة طلباتك هنا فور حدوثها.',
                darija: 'غادي يوصلك كل جديد على الكوموند ديالك هنا.',
                fr: 'Les mises à jour de vos commandes s’afficheront ici.',
              ),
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
                      AppStrings.trText(n.title),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(AppStrings.trText(n.body)),
                  ),
                );
              },
            ),
    );
  }
}
