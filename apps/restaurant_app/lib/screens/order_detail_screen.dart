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
        title: Text(order != null ? 'طلب ${order.orderNumber}' : 'تفاصيل الطلب'),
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
                              const Expanded(
                                child: Text(
                                  'حالة الطلب',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800, fontSize: 15),
                                ),
                              ),
                              OrderStatusBadge(status: order.status),
                            ],
                          ),
                          const SizedBox(height: 12),
                          OrderStatusStepper(status: order.status),
                          if (order.status == OrderStatus.delivered &&
                              order.confirmedByRole != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              'تم تأكيد التسليم نهائياً من طرف: ${order.confirmedByRole == UserRole.customer ? 'الزبون' : 'عامل التوصيل'}',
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
                          label: const Text('اتصال بالزبون'),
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
                            label: const Text('اتصال بالسائق'),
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
                            'الزبون: ${order.customerName ?? 'زبون'}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            order.deliveryAddress,
                            style: TextStyle(
                                color: AppTheme.textSecondary(context),
                                fontSize: 13),
                          ),
                          if (order.notes.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'ملاحظات: ${order.notes}',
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
                              const Text('الإجمالي',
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
                      label: const Text('قبول وبدء التحضير'),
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
                      label: const Text('الطلب جاهز — إرسال للسائقين'),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
