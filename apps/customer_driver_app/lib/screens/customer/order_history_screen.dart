import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'cart_checkout_screen.dart';
import 'order_tracking_screen.dart';

/// Complete customer order reference log with filters, full audit details,
/// and one-tap "إعادة الطلب".
class CustomerOrderHistoryScreen extends StatefulWidget {
  const CustomerOrderHistoryScreen({super.key});

  @override
  State<CustomerOrderHistoryScreen> createState() =>
      _CustomerOrderHistoryScreenState();
}

class _CustomerOrderHistoryScreenState
    extends State<CustomerOrderHistoryScreen> {
  String _filter = 'all';
  String _query = '';

  String _fmtDate(DateTime dt) {
    final l = dt.toLocal();
    return '${l.year}/${l.month.toString().padLeft(2, '0')}/${l.day.toString().padLeft(2, '0')} • ${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final orders = state.customerOrders.where((o) {
      if (_filter == 'delivered' && o.status != OrderStatus.delivered) {
        return false;
      }
      if (_filter == 'cancelled' && o.status != OrderStatus.cancelled) {
        return false;
      }
      if (_filter == 'disputed' && !o.isDisputed) return false;
      if (_query.isNotEmpty) {
        final hay =
            '${o.orderNumber} ${o.restaurantName ?? ''} ${o.items.map((e) => e.mealName).join(' ')}'
                .toLowerCase();
        if (!hay.contains(_query.toLowerCase())) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.tr('سجل الطلبات الكامل'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: InputDecoration(
                    hintText: AppStrings.tr('ابحث برقم الطلب أو اسم المطعم أو الوجبة...'),
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 10),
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
              ],
            ),
          ),
          Expanded(
            child: orders.isEmpty
                ? EmptyStateView(
                    icon: Icons.history_rounded,
                    title: AppStrings.tr('لا توجد طلبات مطابقة'),
                    subtitle: AppStrings.tr('ستظهر جميع طلباتك السابقة وتفاصيلها الكاملة هنا.'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final o = orders[idx];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      o.restaurantName ?? AppStrings.tr('مطعم'),
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  OrderStatusBadge(status: o.status),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${o.orderNumber} • ${_fmtDate(o.createdAt)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary(context),
                                ),
                              ),
                              if (o.isRamadanPreorder &&
                                  o.preorderSlot.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  AppStrings.tr('🌙 طلب مسبق: {0}', [o.preorderSlot]),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.info,
                                  ),
                                ),
                              ],
                              const Divider(height: 16),
                              ...o.items.map(
                                (i) => Text(
                                  '• ${i.quantity}x ${i.mealName} (${AppConfig.formatPrice(i.lineTotal)})',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppStrings.tr('العنوان: {0}', [o.deliveryAddress]),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary(context),
                                ),
                              ),
                              if (o.status == OrderStatus.cancelled &&
                                  o.cancellationReason.isNotEmpty) ...[
                                const SizedBox(height: 4),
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
                                const SizedBox(height: 4),
                                Text(
                                  AppStrings.tr('اعتراض: {0}', [o.disputeReason]),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Text(
                                    AppConfig.formatPrice(o.total),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            OrderTrackingScreen(orderId: o.id),
                                      ),
                                    ),
                                    child: Text(AppStrings.tr('التفاصيل')),
                                  ),
                                  const SizedBox(width: 6),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      minimumSize: const Size(0, 40),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                    ),
                                    onPressed: () {
                                      try {
                                        final cnt = state.reorderFromOrder(o);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              AppStrings.tr('تمت إعادة إضافة {0} وجبات إلى السلة!', [cnt]),
                                            ),
                                          ),
                                        );
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const CartCheckoutScreen(),
                                          ),
                                        );
                                      } catch (e) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              ErrorTranslator.toArabic(e),
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.replay_rounded,
                                      size: 18,
                                    ),
                                    label: Text(AppStrings.tr('إعادة الطلب')),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
