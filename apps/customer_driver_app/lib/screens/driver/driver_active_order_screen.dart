import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';

class DriverActiveOrderScreen extends StatefulWidget {
  const DriverActiveOrderScreen({super.key});

  @override
  State<DriverActiveOrderScreen> createState() =>
      _DriverActiveOrderScreenState();
}

class _DriverActiveOrderScreenState extends State<DriverActiveOrderScreen> {
  LatLng? _currentDriverPos;
  Timer? _gpsTimer;
  bool _confirming = false;

  @override
  void initState() {
    super.initState();
    _initLocationBroadcast();
  }

  void _initLocationBroadcast() {
    _sendGpsUpdate();
    _gpsTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      _sendGpsUpdate();
    });
  }

  Future<void> _sendGpsUpdate() async {
    final state = context.read<AppState>();
    final order = state.activeDriverOrder;
    if (order == null || !mounted) return;

    LatLng pos;
    if (state.isDemoMode) {
      final base = _currentDriverPos ??
          LatLng(
            ((order.restaurantLat ?? AppConfig.defaultLat) +
                    order.deliveryLat) /
                2,
            ((order.restaurantLng ?? AppConfig.defaultLng) +
                    order.deliveryLng) /
                2,
          );
      pos = LatLng(
        base.latitude + (order.deliveryLat - base.latitude) * 0.14,
        base.longitude + (order.deliveryLng - base.longitude) * 0.14,
      );
    } else {
      pos = await LocationService.getCurrentOrDefault();
    }
    if (!mounted) return;
    setState(() => _currentDriverPos = pos);
    await state.pushDriverLocation(orderId: order.id, location: pos);
  }

  @override
  void dispose() {
    _gpsTimer?.cancel();
    super.dispose();
  }

  Future<void> _confirmDelivered(OrderModel order) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد تسليم الطلبية'),
        content: Text(
          'هل سلمت الطلبية إلى الزبون واستلمت مبلغ ${AppConfig.formatPrice(order.total)}؟ سيتم إغلاق الطلب نهائياً لدى الجميع.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('نعم، تم التسليم'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _confirming = true);
    try {
      await context.read<AppState>().confirmDelivery(
            orderId: order.id,
            role: UserRole.driver,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تأكيد التسليم بنجاح! أحسنت.')),
      );
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final order = state.activeDriverOrder;

    return Scaffold(
      appBar: AppBar(
        title: Text(order != null
            ? 'توصيل ${order.orderNumber}'
            : 'التوصيل الحالي'),
        actions: [
          if (order != null)
            IconButton(
              onPressed: _sendGpsUpdate,
              icon: const Icon(Icons.my_location_rounded),
              tooltip: 'تحديث موقعي على الخريطة',
            ),
        ],
      ),
      body: order == null
          ? const EmptyStateView(
              icon: Icons.route_outlined,
              title: 'لا يوجد توصيل نشط حالياً',
              subtitle: 'انتقل إلى قائمة الطلبات المتاحة لقبول طلب جديد.',
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TrackingMapWidget(
                    height: 300,
                    restaurantPoint: LatLng(
                      order.restaurantLat ?? AppConfig.defaultLat,
                      order.restaurantLng ?? AppConfig.defaultLng,
                    ),
                    customerPoint: LatLng(order.deliveryLat, order.deliveryLng),
                    driverPoint: _currentDriverPos ??
                        LatLng(
                          ((order.restaurantLat ?? AppConfig.defaultLat) +
                                  order.deliveryLat) /
                              2,
                          ((order.restaurantLng ?? AppConfig.defaultLng) +
                                  order.deliveryLng) /
                              2,
                        ),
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
                                  'تفاصيل التسليم',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              OrderStatusBadge(status: order.status),
                            ],
                          ),
                          const Divider(height: 18),
                          _InfoRow(
                            icon: Icons.person_outline_rounded,
                            label: 'الزبون',
                            value: order.customerName ?? 'زبون',
                          ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.location_on_outlined,
                            label: 'عنوان التسليم',
                            value: order.deliveryAddress,
                          ),
                          if (order.notes.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _InfoRow(
                              icon: Icons.note_outlined,
                              label: 'ملاحظات',
                              value: order.notes,
                            ),
                          ],
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.payments_outlined,
                            label: 'المبلغ المطلوب تحصيله',
                            value: AppConfig.formatPrice(order.total),
                            highlight: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Direct phone CALL buttons (Customer & Restaurant) — NO chat
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.success,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                          ),
                          onPressed: () => CallService.callPhone(
                              context, order.customerPhone),
                          icon: const Icon(Icons.phone_rounded, size: 18),
                          label: const Text('اتصال بالزبون'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          onPressed: () => CallService.callPhone(
                              context, order.restaurantPhone ?? ''),
                          icon: const Icon(Icons.storefront_rounded, size: 18),
                          label: const Text('اتصال بالمطعم'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (order.status != OrderStatus.arrived &&
                      order.status.isActive)
                    OutlinedButton.icon(
                      onPressed: () => state.updateOrderStatus(
                        order.id,
                        OrderStatus.arrived,
                      ),
                      icon: const Icon(Icons.place_rounded),
                      label: const Text('وصلت إلى عنوان الزبون'),
                    ),
                  const SizedBox(height: 10),
                  // Shared Delivery Confirmation (Driver side)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.success,
                    ),
                    onPressed:
                        _confirming ? null : () => _confirmDelivered(order),
                    icon: const Icon(Icons.check_circle_rounded),
                    label: Text(
                      _confirming
                          ? 'جاري التأكيد...'
                          : 'تأكيد التسليم — تم التسليم للزبون',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'يشترك الزبون والسائق في نفس حالة التسليم: أي طرف يؤكد الاستلام يغلق الطلب لدى الجميع.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon,
            size: 18,
            color: highlight
                ? AppTheme.primary
                : AppTheme.textSecondary(context)),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: DefaultTextStyle.of(context).style,
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                TextSpan(
                  text: value,
                  style: TextStyle(
                    fontWeight: highlight ? FontWeight.w900 : FontWeight.w600,
                    color: highlight
                        ? AppTheme.primary
                        : AppTheme.textPrimary(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
