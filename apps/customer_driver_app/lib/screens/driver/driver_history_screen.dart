import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';

class DriverHistoryScreen extends StatelessWidget {
  const DriverHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final completed = state.driverOrders
        .where((o) => o.status == OrderStatus.delivered)
        .toList();
    final totalFees =
        completed.fold<double>(0, (sum, o) => sum + o.deliveryFee);

    return Scaffold(
      appBar: AppBar(title: const Text('سجل التوصيلات والأرباح')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Card(
                  color: AppTheme.softPrimary(context),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(Icons.local_shipping_rounded,
                            color: AppTheme.primary),
                        const SizedBox(height: 6),
                        Text(
                          '${completed.length}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Text(
                          'توصيلات مكتملة',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  color: AppTheme.softSuccess(context),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(Icons.payments_rounded,
                            color: AppTheme.success),
                        const SizedBox(height: 6),
                        Text(
                          AppConfig.formatPrice(totalFees),
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.success,
                          ),
                        ),
                        const Text(
                          'أرباح التوصيل',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.verified_rounded,
                  color: AppTheme.amber, size: 28),
              title: const Text(
                'تقييمك الموثق من الزبناء',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              trailing: RatingPill(
                rating: state.user?.ratingAvg ?? 0.0,
                count: state.user?.ratingCount ?? 0,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'التوصيلات السابقة',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          if (completed.isEmpty)
            const EmptyStateView(
              icon: Icons.history_rounded,
              title: 'لا توجد توصيلات مكتملة بعد',
              subtitle: 'ستظهر جميع طلباتك المسلمة وأرباحها هنا.',
            )
          else
            ...completed.map(
              (o) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.softSuccess(context),
                      child: const Icon(Icons.check_circle_rounded,
                          color: AppTheme.success),
                    ),
                    title: Text(
                      '${o.orderNumber} • ${o.restaurantName ?? 'مطعم'}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      o.confirmedByRole == UserRole.customer
                          ? 'تم التأكيد من طرف الزبون'
                          : 'تم التأكيد من طرفك',
                    ),
                    trailing: Text(
                      '+${AppConfig.formatPrice(o.deliveryFee)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppTheme.success,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
