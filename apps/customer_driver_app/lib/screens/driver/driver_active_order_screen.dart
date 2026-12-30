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
        SnackBar(content: Text(AppStrings.tr('تم تحديث الحالة: {0}', [next.arabicLabel]))),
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
        title: Text(AppStrings.tr('تأكيد تسليم الطلبية')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.tr('استلم مبلغ {0} ثم أدخل رمز التسليم (OTP) المكون من 4 أرقام من الزبون لإغلاق الطلب فوراً:', [AppConfig.formatPrice(order.total)]),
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
              decoration: InputDecoration(
                labelText: AppStrings.tr('رمز OTP من الزبون'),
                hintText: '••••',
                counterText: '',
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppStrings.tr('إذا تعذر إدخال الرمز، يمكنك التأكيد بدون OTP وسيُغلق الطلب تلقائياً بعد 24 ساعة ما لم يعترض الزبون.'),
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
            child: Text(AppStrings.tr('إلغاء')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'no_otp'),
            child: Text(AppStrings.tr('تأكيد بدون رمز')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
            onPressed: () => Navigator.pop(ctx, 'otp'),
            child: Text(AppStrings.tr('تحقق وإغلاق فوري')),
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
          throw StateError(AppStrings.tr('يرجى إدخال رمز التسليم المكون من 4 أرقام.'));
        }
        await context.read<AppState>().verifyDeliveryOtp(
              orderId: order.id,
              otp: enteredOtp,
            );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.tr('تم التحقق من رمز OTP وإغلاق الطلب بنجاح! أحسنت.')),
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
                  ? AppStrings.tr('تم تأكيد التسليم بنجاح! أحسنت.')
                  : AppStrings.tr('تم تسجيل تأكيدك! سيُؤكد تلقائياً خلال 24 ساعة ما لم يعترض الزبون.'),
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
              tooltip: AppStrings.tr('تحديث موقعي على الخريطة'),
            ),
        ],
      ),
      body: order == null
          ? EmptyStateView(
              icon: Icons.route_outlined,
              title: AppStrings.tr('لا يوجد توصيل نشط حالياً'),
              subtitle: AppStrings.tr('انتقل إلى قائمة الطلبات المتاحة لقبول طلب جديد.'),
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
                          SnackBar(
                              content: Text(AppStrings.tr('تعذر فتح تطبيق الخرائط للملاحة.'))),
                        );
                      }
                    },
                    icon: const Icon(Icons.navigation_rounded),
                    label: Text(
                      headingToRestaurant
                          ? AppStrings.tr('فتح الملاحة نحو المطعم')
                          : AppStrings.tr('فتح الملاحة نحو الزبون'),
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
                              Expanded(
                                child: Text(
                                  AppStrings.tr('تفاصيل التسليم'),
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
                                  AppStrings.tr('مسار الطريق: {0} • ~{1} دقيقة', [LocationService.formatDistance(_routeInfo!.distanceKm), _routeInfo!.durationMinutes]),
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
                            label: AppStrings.tr('المطعم'),
                            value: order.restaurantName ?? AppStrings.tr('مطعم'),
                          ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.person_outline_rounded,
                            label: AppStrings.tr('الزبون'),
                            value: order.customerName ?? AppStrings.tr('زبون'),
                          ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.location_on_outlined,
                            label: AppStrings.tr('عنوان التسليم'),
                            value: order.deliveryAddress,
                          ),
                          if (order.notes.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _InfoRow(
                              icon: Icons.note_outlined,
                              label: AppStrings.tr('ملاحظات'),
                              value: order.notes,
                            ),
                          ],
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.payments_outlined,
                            label: AppStrings.tr('المبلغ المطلوب تحصيله'),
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
                          label: Text(AppStrings.tr('اتصال بالزبون')),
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
                          label: Text(AppStrings.tr('اتصال بالمطعم')),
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
                      label: Text(
                        AppStrings.tr('استلمت الطلب من المطعم — بدء التوصيل'),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ] else if (order.status == OrderStatus.onTheWay) ...[
                    OutlinedButton.icon(
                      onPressed: _updating
                          ? null
                          : () => _setStatus(order, OrderStatus.arrived),
                      icon: const Icon(Icons.place_rounded),
                      label: Text(AppStrings.tr('وصلت إلى عنوان الزبون')),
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
                      child: Row(
                        children: [
                          Icon(Icons.hourglass_top_rounded,
                              color: AppTheme.amber),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              AppStrings.tr('لقد أكدت التسليم. اطلب من الزبون الضغط على "تأكيد الاستلام" لإغلاق الطلب نهائياً.'),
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
                            ? AppStrings.tr('جاري التأكيد...')
                            : (order.customerConfirmedDelivery
                                ? AppStrings.tr('أكد الزبون الاستلام — اضغط لتأكيد التسليم')
                                : AppStrings.tr('تأكيد التسليم — تم التسليم للزبون')),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.tr('يجب أن يضغط كل من الزبون وعامل التوصيل على "تأكيد التسليم" لإغلاق الطلب نهائياً.'),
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
                          SnackBar(
                              content: Text(AppStrings.tr('تم إلغاء الطلب وحفظ السبب.'))),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(ErrorTranslator.toArabic(e))),
                        );
                      }
                    },
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: Text(AppStrings.tr('إلغاء التوصيل (مع ذكر السبب)')),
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
