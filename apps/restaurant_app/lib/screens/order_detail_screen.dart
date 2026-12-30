import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';

class PartnerOrderDetailScreen extends StatefulWidget {
  const PartnerOrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<PartnerOrderDetailScreen> createState() =>
      _PartnerOrderDetailScreenState();
}

class _PartnerOrderDetailScreenState extends State<PartnerOrderDetailScreen> {
  OrderModel? _order;
  DriverLocation? _driverLoc;
  StreamSubscription<DriverLocation?>? _locSub;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<RestaurantState>();
    final order = await state.backend.getOrderById(widget.orderId);
    if (!mounted) return;
    setState(() => _order = order);
    if (order?.driverId != null) {
      final loc = await state.backend.getDriverLocation(order!.driverId!);
      if (mounted) setState(() => _driverLoc = loc);
      _locSub?.cancel();
      _locSub = state.backend.watchDriverLocation(order.driverId!).listen((l) {
        if (mounted && l != null) setState(() => _driverLoc = l);
      });
    }
  }

  @override
  void dispose() {
    _locSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();
    final order = _order;

    return Scaffold(
      appBar: AppBar(
        title: Text(order != null ? AppStrings.tr('طلب {0}', [order.orderNumber]) : AppStrings.tr('تفاصيل الطلب')),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: order == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TrackingMapWidget(
                    height: 240,
                    showRoute: true,
                    restaurantPoint: LatLng(
                      order.restaurantLat ?? AppConfig.defaultLat,
                      order.restaurantLng ?? AppConfig.defaultLng,
                    ),
                    customerPoint: LatLng(order.deliveryLat, order.deliveryLng),
                    driverPoint: _driverLoc != null
                        ? LatLng(_driverLoc!.latitude, _driverLoc!.longitude)
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  AppStrings.tr('حالة الطلب'),
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800, fontSize: 15),
                                ),
                              ),
                              OrderStatusBadge(status: order.status),
                            ],
                          ),
                          const SizedBox(height: 12),
                          OrderStatusStepper(status: order.status),
                          if (order.status.canConfirmDelivery) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                Chip(
                                  avatar: Icon(
                                    order.customerConfirmedDelivery
                                        ? Icons.check_circle_rounded
                                        : Icons.hourglass_empty_rounded,
                                    size: 16,
                                    color: order.customerConfirmedDelivery
                                        ? AppTheme.success
                                        : AppTheme.amber,
                                  ),
                                  label: Text(
                                    order.customerConfirmedDelivery
                                        ? AppStrings.tr('تأكيد الزبون: تم')
                                        : AppStrings.tr('تأكيد الزبون: بالانتظار'),
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                ),
                                Chip(
                                  avatar: Icon(
                                    order.driverConfirmedDelivery
                                        ? Icons.check_circle_rounded
                                        : Icons.hourglass_empty_rounded,
                                    size: 16,
                                    color: order.driverConfirmedDelivery
                                        ? AppTheme.success
                                        : AppTheme.amber,
                                  ),
                                  label: Text(
                                    order.driverConfirmedDelivery
                                        ? AppStrings.tr('تأكيد السائق: تم')
                                        : AppStrings.tr('تأكيد السائق: بالانتظار'),
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (order.status == OrderStatus.cancelled &&
                              order.cancellationReason.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              AppStrings.tr('سبب الإلغاء: {0}', [order.cancellationReason]),
                              style: const TextStyle(
                                color: AppTheme.accent,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                          if (order.status == OrderStatus.delivered &&
                              order.confirmedByRole != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              AppStrings.tr('تم تأكيد التسليم نهائياً من طرف الزبون وعامل التوصيل معاً.'),
                              style: const TextStyle(
                                color: AppTheme.success,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Direct Phone Calls (NO chat)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => CallService.callPhone(
                              context, order.customerPhone),
                          icon: const Icon(Icons.phone_rounded, size: 18),
                          label: Text(AppStrings.tr('اتصال بالزبون')),
                        ),
                      ),
                      if (order.driverId != null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => CallService.callPhone(
                                context, order.driverPhone ?? ''),
                            icon: const Icon(Icons.delivery_dining_rounded,
                                size: 18),
                            label: Text(AppStrings.tr('اتصال بالسائق')),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.tr('الزبون: {0}', [order.customerName ?? AppStrings.tr('زبون')]),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            order.deliveryAddress,
                            style: TextStyle(
                                color: AppTheme.textSecondary(context),
                                fontSize: 13),
                          ),
                          if (order.isRamadanPreorder &&
                              order.preorderSlot.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0E1B3D).withAlpha(24),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFF5B841).withAlpha(140),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.nights_stay_rounded,
                                      size: 16, color: Color(0xFFD97706)),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      AppStrings.tr('طلب مسبق لرمضان: {0}', [order.preorderSlot]),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFFB45309),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (order.notes.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              AppStrings.tr('ملاحظات: {0}', [order.notes]),
                              style: const TextStyle(
                                color: AppTheme.primaryDark,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                          const Divider(height: 20),
                          ...order.items.map(
                            (i) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                      child: Text('${i.quantity}x ${i.mealName}')),
                                  Text(AppConfig.formatPrice(i.lineTotal),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(AppStrings.tr('الإجمالي'),
                                  style: TextStyle(fontWeight: FontWeight.w900)),
                              Text(
                                AppConfig.formatPrice(order.total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (order.status == OrderStatus.pending) ...[
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: () async {
                        if (!context
                            .read<ConnectivityService>()
                            .ensureOnline(context)) return;
                        if (!state.canCoverOrder(order)) {
                          final comm = state.commissionForOrder(order);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppStrings.tr('رصيدك ({0}) أقل من عمولة هذا الطلب ({1}). يرجى تعبئة الرصيد أولاً.', [AppConfig.formatPrice(state.walletBalance), AppConfig.formatPrice(comm)]),
                              ),
                            ),
                          );
                          return;
                        }
                        try {
                          await state.updateOrderStatus(
                              order.id, OrderStatus.preparing);
                          await _load();
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(ErrorTranslator.toArabic(e))),
                          );
                        }
                      },
                      icon: const Icon(Icons.restaurant_rounded),
                      label: Text(AppStrings.tr('قبول وبدء التحضير')),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.accent,
                        side: const BorderSide(color: AppTheme.accent),
                      ),
                      onPressed: () async {
                        if (!context
                            .read<ConnectivityService>()
                            .ensureOnline(context)) return;
                        final maxCancels = state
                            .platformSettings.maxRestaurantCancellations;
                        final used = state.cancelCount;
                        final remaining =
                            (maxCancels - used).clamp(0, maxCancels);
                        final reason = await CancelOrderDialog.show(
                          context,
                          role: UserRole.restaurant,
                          warningText:
                              AppStrings.tr('تنبيه: لقد ألغيت {0} من أصل {1} طلبات مسموحة (يتبقى {2} قبل حظر الحساب تلقائياً).', [used, maxCancels, remaining]),
                        );
                        if (reason == null || !context.mounted) return;
                        try {
                          await state.cancelOrder(order.id, reason);
                          await _load();
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(ErrorTranslator.toArabic(e))),
                          );
                        }
                      },
                      icon: const Icon(Icons.cancel_outlined),
                      label: Text(AppStrings.tr('رفض / إلغاء الطلب')),
                    ),
                  ] else if (order.status == OrderStatus.preparing ||
                      order.status == OrderStatus.confirmed ||
                      order.status == OrderStatus.assigned) ...[
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.info),
                      onPressed: () async {
                        if (!context
                            .read<ConnectivityService>()
                            .ensureOnline(context)) return;
                        try {
                          await state.updateOrderStatus(
                              order.id, OrderStatus.readyForPickup);
                          await _load();
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(ErrorTranslator.toArabic(e))),
                          );
                        }
                      },
                      icon: const Icon(Icons.delivery_dining_rounded),
                      label: Text(AppStrings.tr('الطلب جاهز — إرسال للسائقين')),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
