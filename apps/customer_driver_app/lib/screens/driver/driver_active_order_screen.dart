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
  RoadRouteResult? _routeInfo;
  Timer? _gpsTimer;
  bool _confirming = false;
  bool _updating = false;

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
    if (!mounted) return;
    final state = context.read<AppState>();
    final order = state.activeDriverOrder;
    if (order == null || !order.status.isActive) return;
    if (!context.read<ConnectivityService>().isOnline) return;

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
      final res = await LocationService.detectLocation();
      if (!res.isRealGps) return;
      pos = res.point;
    }
    if (!mounted) return;
    setState(() => _currentDriverPos = pos);
    try {
      await state.pushDriverLocation(orderId: order.id, location: pos);
    } catch (_) {}
  }

  @override
  void dispose() {
    _gpsTimer?.cancel();
    super.dispose();
  }

  Future<void> _setStatus(OrderModel order, OrderStatus next) async {
    if (!context.read<ConnectivityService>().ensureOnline(context)) return;
    setState(() => _updating = true);
    try {
      await context.read<AppState>().updateOrderStatus(order.id, next);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم تحديث الحالة: ${next.arabicLabel}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _confirmDelivered(OrderModel order) async {
    if (!context.read<ConnectivityService>().ensureOnline(context)) return;
    final otpCtrl = TextEditingController();
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد تسليم الطلبية'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'استلم مبلغ ${AppConfig.formatPrice(order.total)} ثم أدخل رمز التسليم (OTP) المكون من 4 أرقام من الزبون لإغلاق الطلب فوراً:',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: otpCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 8,
              ),
              decoration: const InputDecoration(
                labelText: 'رمز OTP من الزبون',
                hintText: '••••',
                counterText: '',
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'إذا تعذر إدخال الرمز، يمكنك التأكيد بدون OTP وسيُغلق الطلب تلقائياً بعد 24 ساعة ما لم يعترض الزبون.',
              style: TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary(ctx),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'no_otp'),
            child: const Text('تأكيد بدون رمز'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
            onPressed: () => Navigator.pop(ctx, 'otp'),
            child: const Text('تحقق وإغلاق فوري'),
          ),
        ],
      ),
    );
    final enteredOtp = otpCtrl.text.trim();
    otpCtrl.dispose();
    if (action == null || !mounted) return;

    setState(() => _confirming = true);
    try {
      if (action == 'otp') {
        if (enteredOtp.length < 4) {
          throw StateError('يرجى إدخال رمز التسليم المكون من 4 أرقام.');
        }
        await context.read<AppState>().verifyDeliveryOtp(
              orderId: order.id,
              otp: enteredOtp,
            );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم التحقق من رمز OTP وإغلاق الطلب بنجاح! أحسنت.'),
          ),
        );
      } else {
        final updated = await context.read<AppState>().confirmDelivery(
              orderId: order.id,
              role: UserRole.driver,
            );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updated.status == OrderStatus.delivered
                  ? 'تم تأكيد التسليم بنجاح! أحسنت.'
                  : 'تم تسجيل تأكيدك! سيُؤكد تلقائياً خلال 24 ساعة ما لم يعترض الزبون.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final order = state.activeDriverOrder;

    final restPt = order != null
        ? LatLng(
            order.restaurantLat ?? AppConfig.defaultLat,
            order.restaurantLng ?? AppConfig.defaultLng,
          )
        : null;
    final custPt =
        order != null ? LatLng(order.deliveryLat, order.deliveryLng) : null;
    final driverPt = _currentDriverPos ?? state.activeDriverLocation;
    final headingToRestaurant = order?.status == OrderStatus.assigned;

    return Scaffold(
      appBar: AppBar(
        title: Text(order != null
            ? '${AppStrings.t('nav_active_delivery')} ${order.orderNumber}'
            : AppStrings.t('driver_active_title')),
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
                    showRoute: true,
                    restaurantPoint: restPt,
                    customerPoint: custPt,
                    driverPoint: driverPt,
                    onRouteComputed: (r) {
                      if (mounted) setState(() => _routeInfo = r);
                    },
                  ),
                  const SizedBox(height: 10),
                  // One-tap External Turn-by-Turn Navigation
                  OutlinedButton.icon(
                    onPressed: () async {
                      final dest = headingToRestaurant ? restPt! : custPt!;
                      final ok = await RouteService.openExternalNavigation(
                        destination: dest,
                        origin: driverPt,
                      );
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('تعذر فتح تطبيق الخرائط للملاحة.')),
                        );
                      }
                    },
                    icon: const Icon(Icons.navigation_rounded),
                    label: Text(
                      headingToRestaurant
                          ? 'فتح الملاحة نحو المطعم'
                          : 'فتح الملاحة نحو الزبون',
                    ),
                  ),
                  const SizedBox(height: 12),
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
                          if (_routeInfo != null &&
                              _routeInfo!.distanceKm > 0) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.alt_route_rounded,
                                    size: 16, color: AppTheme.primary),
                                const SizedBox(width: 6),
                                Text(
                                  'مسار الطريق: ${LocationService.formatDistance(_routeInfo!.distanceKm)} • ~${_routeInfo!.durationMinutes} دقيقة',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const Divider(height: 18),
                          _InfoRow(
                            icon: Icons.storefront_outlined,
                            label: 'المطعم',
                            value: order.restaurantName ?? 'مطعم',
                          ),
                          const SizedBox(height: 8),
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

                  // Step-by-step driver actions
                  if (order.status == OrderStatus.assigned) ...[
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                      ),
                      onPressed: _updating
                          ? null
                          : () => _setStatus(order, OrderStatus.onTheWay),
                      icon: const Icon(Icons.delivery_dining_rounded),
                      label: const Text(
                        'استلمت الطلب من المطعم — بدء التوصيل',
                      ),
                    ),
                    const SizedBox(height: 10),
                  ] else if (order.status == OrderStatus.onTheWay) ...[
                    OutlinedButton.icon(
                      onPressed: _updating
                          ? null
                          : () => _setStatus(order, OrderStatus.arrived),
                      icon: const Icon(Icons.place_rounded),
                      label: const Text('وصلت إلى عنوان الزبون'),
                    ),
                    const SizedBox(height: 10),
                  ],

                  // Dual Delivery Confirmation (Driver side)
                  if (order.driverConfirmedDelivery &&
                      !order.customerConfirmedDelivery)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.softAmber(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.amber.withAlpha(110),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.hourglass_top_rounded,
                              color: AppTheme.amber),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'لقد أكدت التسليم. اطلب من الزبون الضغط على "تأكيد الاستلام" لإغلاق الطلب نهائياً.',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                                color: AppTheme.amber,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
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
                            : (order.customerConfirmedDelivery
                                ? 'أكد الزبون الاستلام — اضغط لتأكيد التسليم'
                                : 'تأكيد التسليم — تم التسليم للزبون'),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    'يجب أن يضغط كل من الزبون وعامل التوصيل على "تأكيد التسليم" لإغلاق الطلب نهائياً.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.accent,
                      side: const BorderSide(color: AppTheme.accent),
                    ),
                    onPressed: () async {
                      final reason = await CancelOrderDialog.show(
                        context,
                        role: UserRole.driver,
                      );
                      if (reason == null || !context.mounted) return;
                      try {
                        await context.read<AppState>().cancelOrder(
                              orderId: order.id,
                              role: UserRole.driver,
                              reason: reason,
                            );
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('تم إلغاء الطلب وحفظ السبب.')),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(ErrorTranslator.toArabic(e))),
                        );
                      }
                    },
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('إلغاء التوصيل (مع ذكر السبب)'),
                  ),
                  const SizedBox(height: 20),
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
