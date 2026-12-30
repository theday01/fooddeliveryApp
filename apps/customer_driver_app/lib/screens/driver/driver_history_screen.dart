import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';

/// Complete audit reference log for delivery drivers (completed, cancelled,
/// disputed orders, OTP status, and full delivery fee breakdown).
class DriverHistoryScreen extends StatefulWidget {
  const DriverHistoryScreen({super.key});

  @override
  State<DriverHistoryScreen> createState() => _DriverHistoryScreenState();
}

class _DriverHistoryScreenState extends State<DriverHistoryScreen> {
  String _filter = 'all';

  String _fmtDate(DateTime dt) {
    final l = dt.toLocal();
    return '${l.year}/${l.month.toString().padLeft(2, '0')}/${l.day.toString().padLeft(2, '0')} • ${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final allOrders = state.driverOrders;
    final completed =
        allOrders.where((o) => o.status == OrderStatus.delivered).toList();
    final totalFees =
        completed.fold<double>(0, (sum, o) => sum + o.deliveryFee);

    final filtered = allOrders.where((o) {
      if (_filter == 'delivered') return o.status == OrderStatus.delivered;
      if (_filter == 'cancelled') return o.status == OrderStatus.cancelled;
      if (_filter == 'disputed') return o.isDisputed;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.t('driver_history_title'))),
      body: RefreshIndicator(
        onRefresh: state.refreshUserData,
        child: ListView(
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
                          Text(
                            AppStrings.tr('توصيلات مكتملة'),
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
                          Text(
                            AppStrings.tr('أرباح التوصيل'),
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
                title: Text(
                  AppStrings.tr('تقييمك الموثق من الزبناء'),
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                trailing: RatingPill(
                  rating: state.user?.ratingAvg ?? 0.0,
                  count: state.user?.ratingCount ?? 0,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              AppStrings.tr('سجل مرجع الطلبات'),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in [
                    ('all', AppStrings.tr('الكل')),
                    ('delivered', AppStrings.tr('مكتملة')),
                    ('cancelled', AppStrings.tr('ملغاة')),
                    ('disputed', AppStrings.tr('اعتراضات')),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        selected: _filter == f.$1,
                        onSelected: (_) => setState(() => _filter = f.$1),
                        label: Text(f.$2),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (filtered.isEmpty)
              EmptyStateView(
                icon: Icons.history_rounded,
                title: AppStrings.tr('لا توجد سجلات مطابقة'),
                subtitle: AppStrings.tr('ستظهر جميع توصيلاتك وتفاصيلها الكاملة كمرجع هنا.'),
              )
            else
              ...filtered.map(
                (o) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${o.orderNumber} • ${o.restaurantName ?? AppStrings.tr('مطعم')}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                              OrderStatusBadge(status: o.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _fmtDate(o.createdAt),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                          const Divider(height: 14),
                          Text(
                            AppStrings.tr('الزبون: {0} • {1}', [o.customerName ?? AppStrings.tr('زبون'), o.customerPhone]),
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          Text(
                            AppStrings.tr('العنوان: {0}', [o.deliveryAddress]),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppStrings.tr('تحصيل: {0}', [AppConfig.formatPrice(o.total)]),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              Text(
                                AppStrings.tr('أجرة التوصيل: +{0}', [AppConfig.formatPrice(o.deliveryFee)]),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.success,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          if (o.status == OrderStatus.cancelled &&
                              o.cancellationReason.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              AppStrings.tr('سبب الإلغاء: {0}', [o.cancellationReason]),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          if (o.isDisputed) ...[
                            const SizedBox(height: 6),
                            Text(
                              AppStrings.tr('اعتراض الزبون: {0}', [o.disputeReason]),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
