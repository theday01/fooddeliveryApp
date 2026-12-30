import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'order_history_screen.dart';
import 'order_tracking_screen.dart';

class CustomerOrdersScreen extends StatelessWidget {
  const CustomerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final orders = state.customerOrders;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('my_orders_title')),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const CustomerOrderHistoryScreen(),
              ),
            ),
            icon: const Icon(Icons.history_rounded, size: 18),
            label: Text(AppStrings.t('nav_history')),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshUserData,
        child: orders.isEmpty
            ? EmptyStateView(
                icon: Icons.receipt_long_outlined,
                title: AppStrings.t('empty_orders'),
                subtitle: AppStrings.pick(
                  ar: 'اختر وجبتك المفضلة من الصفحة الرئيسية وابدأ الطلب.',
                  darija: 'ختار الماكلة اللي كتشهي من الرئيسية وكوموندي دابا.',
                  fr: 'Choisissez vos plats préférés depuis l’accueil.',
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, idx) {
                  final order = orders[idx];
                  return Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                OrderTrackingScreen(orderId: order.id),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    order.restaurantName ?? AppStrings.tr('مطعم'),
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                OrderStatusBadge(status: order.status),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppStrings.tr('رقم الطلب: {0} • {1} وجبات', [order.orderNumber, order.items.length]),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary(context),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  AppConfig.formatPrice(order.total),
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.primary,
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      order.status.isActive
                                          ? AppStrings.tr('تتبع مباشر')
                                          : AppStrings.tr('التفاصيل'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.primary,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 13,
                                      color: AppTheme.primary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
