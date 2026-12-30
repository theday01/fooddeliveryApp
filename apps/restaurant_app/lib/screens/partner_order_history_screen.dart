import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';
import 'order_detail_screen.dart';

/// Complete partner order reference archive (delivered, cancelled, disputed,
/// Ramadan pre-orders, OTP/confirmation info, driver & customer details).
class PartnerOrderHistoryScreen extends StatefulWidget {
  const PartnerOrderHistoryScreen({super.key});

  @override
  State<PartnerOrderHistoryScreen> createState() =>
      _PartnerOrderHistoryScreenState();
}

class _PartnerOrderHistoryScreenState extends State<PartnerOrderHistoryScreen> {
  String _filter = 'all';
  String _query = '';

  String _fmtDate(DateTime dt) {
    final l = dt.toLocal();
    return '${l.year}/${l.month.toString().padLeft(2, '0')}/${l.day.toString().padLeft(2, '0')} • ${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();
    final orders = state.orders.where((o) {
      if (_filter == 'delivered' && o.status != OrderStatus.delivered) {
        return false;
      }
      if (_filter == 'cancelled' && o.status != OrderStatus.cancelled) {
        return false;
      }
      if (_filter == 'disputed' && !o.isDisputed) return false;
      if (_filter == 'ramadan' && !o.isRamadanPreorder) return false;
      if (_query.isNotEmpty) {
        final hay =
            '${o.orderNumber} ${o.customerName ?? ''} ${o.driverName ?? ''} ${o.customerPhone} ${o.items.map((e) => e.mealName).join(' ')}'
                .toLowerCase();
        if (!hay.contains(_query.toLowerCase())) return false;
      }
      return true;
    }).toList();

    final deliveredCount =
        state.orders.where((o) => o.status == OrderStatus.delivered).length;
    final cancelledCount =
        state.orders.where((o) => o.status == OrderStatus.cancelled).length;

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.tr('سجل الطلبات المرجعي'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Card(
                        color: AppTheme.softSuccess(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(AppStrings.tr('مكتملة'),
                                  style:
                                      TextStyle(fontWeight: FontWeight.w700)),
                              Text(
                                '$deliveredCount',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: AppTheme.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Card(
                        color: AppTheme.softAccent(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(AppStrings.tr('ملغاة'),
                                  style:
                                      TextStyle(fontWeight: FontWeight.w700)),
                              Text(
                                '$cancelledCount',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: AppTheme.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: InputDecoration(
                    hintText: AppStrings.tr('ابحث برقم الطلب أو الزبون أو السائق أو الوجبة...'),
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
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
                        ('ramadan', AppStrings.tr('رمضان 🌙')),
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
                    title: AppStrings.tr('لا توجد طلبات في السجل'),
                    subtitle:
                        AppStrings.tr('ستُحفظ هنا كل الطلبات بتفاصيلها الكاملة كمرجع عند أي مراجعة أو خلاف.'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final o = orders[idx];
                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  PartnerOrderDetailScreen(orderId: o.id),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        o.orderNumber,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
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
                                const Divider(height: 14),
                                Text(
                                  AppStrings.tr('الزبون: {0} ({1})', [o.customerName ?? AppStrings.tr('زبون'), o.customerPhone]),
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                                if (o.driverName != null)
                                  Text(
                                    AppStrings.tr('السائق: {0} ({1})', [o.driverName, o.driverPhone ?? '']),
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                Text(
                                  AppStrings.tr('العنوان: {0}', [o.deliveryAddress]),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  o.items
                                      .map((i) =>
                                          '${i.quantity}x ${i.mealName}')
                                      .join(' • '),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (o.status == OrderStatus.cancelled &&
                                    o.cancellationReason.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    AppStrings.tr('سبب الإلغاء ({0}): {1}', [o.cancelledByRole ?? '', o.cancellationReason]),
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
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      AppStrings.tr('الإجمالي: {0}', [AppConfig.formatPrice(o.total)]),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                    Text(
                                      AppStrings.tr('عرض التفاصيل ←'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.info,
                                      ),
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
        ],
      ),
    );
  }
}
