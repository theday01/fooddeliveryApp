import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  OrderModel? _order;
  DriverLocation? _driverLoc;
  RoadRouteResult? _routeInfo;
  StreamSubscription<DriverLocation?>? _locSub;
  StreamSubscription<List<OrderModel>>? _ordersSub;
  Timer? _demoSimTimer;
  bool _confirming = false;
  bool _regeneratingOtp = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final order = await state.backend.getOrderById(widget.orderId);
    if (!mounted) return;
    setState(() => _order = order);
    if (order?.driverId != null) {
      final loc = await state.backend.getDriverLocation(order!.driverId!);
      if (mounted) setState(() => _driverLoc = loc);
      _listenDriverLocation(order.driverId!);
      _maybeSimulateDemoMovement(state, order);
    }

    _ordersSub?.cancel();
    _ordersSub = state.backend.watchOrders().listen((_) async {
      final latest = await state.backend.getOrderById(widget.orderId);
      if (!mounted || latest == null) return;
      final prevDriver = _order?.driverId;
      setState(() => _order = latest);
      if (latest.driverId != null && latest.driverId != prevDriver) {
        _listenDriverLocation(latest.driverId!);
        _maybeSimulateDemoMovement(state, latest);
      }
      if (latest.status == OrderStatus.delivered) {
        _demoSimTimer?.cancel();
      }
    });
  }

  void _listenDriverLocation(String driverId) {
    final state = context.read<AppState>();
    _locSub?.cancel();
    _locSub = state.backend.watchDriverLocation(driverId).listen((loc) {
      if (mounted && loc != null) {
        setState(() => _driverLoc = loc);
      }
    });
  }

  void _maybeSimulateDemoMovement(AppState state, OrderModel order) {
    if (!state.isDemoMode || !order.status.isActive || order.driverId == null) {
      return;
    }
    _demoSimTimer?.cancel();
    final targetLat = order.deliveryLat;
    final targetLng = order.deliveryLng;
    _demoSimTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted || _order == null || !_order!.status.isActive) {
        timer.cancel();
        return;
      }
      final currentLat =
          _driverLoc?.latitude ?? (_order!.restaurantLat ?? AppConfig.defaultLat);
      final currentLng =
          _driverLoc?.longitude ?? (_order!.restaurantLng ?? AppConfig.defaultLng);
      final nextLat = currentLat + (targetLat - currentLat) * 0.16;
      final nextLng = currentLng + (targetLng - currentLng) * 0.16;
      state.backend.updateDriverLocation(
        driverId: order.driverId!,
        orderId: order.id,
        latitude: nextLat,
        longitude: nextLng,
      );
    });
  }

  @override
  void dispose() {
    _locSub?.cancel();
    _ordersSub?.cancel();
    _demoSimTimer?.cancel();
    super.dispose();
  }

  String _cancelledTitle(OrderModel order) {
    switch (order.cancelledByRole) {
      case 'restaurant':
        return AppStrings.tr('رفض المطعم الطلب');
      case 'driver':
        return AppStrings.tr('ألغى عامل التوصيل الطلب');
      case 'customer':
        return AppStrings.tr('تم إلغاء الطلب من طرفك');
      default:
        return AppStrings.tr('تم إلغاء الطلب');
    }
  }

  Future<void> _regenerateOtp() async {
    final order = _order;
    if (order == null || _regeneratingOtp) return;
    if (!context.read<ConnectivityService>().ensureOnline(context)) return;
    setState(() => _regeneratingOtp = true);
    try {
      final updated =
          await context.read<AppState>().regenerateDeliveryOtp(order.id);
      if (!mounted) return;
      setState(() => _order = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr(
              'تم توليد رمز تسليم جديد. الرمز الجديد جاهز في بطاقة رمز التسليم.',
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
    } finally {
      if (mounted) setState(() => _regeneratingOtp = false);
    }
  }

  Future<void> _confirmReceived() async {
    if (_order == null) return;
    if (!context.read<ConnectivityService>().ensureOnline(context)) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.tr('تأكيد استلام الطلبية')),
        content: Text(
          AppStrings.tr('هل توصلت بطلبيتك كاملة؟ عند التأكيد سيتم إغلاق الطلب نهائياً لدى المطعم وعامل التوصيل.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.tr('ليس بعد')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppStrings.tr('نعم، توصلت بها')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _confirming = true);
    try {
      final updated = await context.read<AppState>().confirmDelivery(
            orderId: _order!.id,
            role: UserRole.customer,
          );
      if (!mounted) return;
      setState(() => _order = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated.status == OrderStatus.delivered
                ? AppStrings.tr('تم تأكيد الاستلام من الطرفين بنجاح. بالصحة والعافية!')
                : AppStrings.tr('تم تسجيل تأكيدك! بانتظار ضغط عامل التوصيل على "تم التسليم" لإغلاق الطلب.'),
          ),
        ),
      );
      if (updated.status == OrderStatus.delivered) {
        _showRatingDialog();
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

  Future<void> _showRatingDialog() async {
    if (_order == null || _order!.customerRated) return;
    int restaurantRating = 5;
    int driverRating = 5;
    final commentCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(AppStrings.tr('قيّم تجربتك')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tr('تقييم المطعم والوجبة'),
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                StarRatingPicker(
                  value: restaurantRating,
                  onChanged: (v) => setModalState(() => restaurantRating = v),
                ),
                if (_order!.driverId != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.tr('تقييم عامل التوصيل'),
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  StarRatingPicker(
                    value: driverRating,
                    onChanged: (v) => setModalState(() => driverRating = v),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: commentCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: AppStrings.tr('أضف تعليقاً قصيراً (اختياري)'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppStrings.tr('لاحقاً')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(AppStrings.tr('إرسال التقييم')),
            ),
          ],
        ),
      ),
    );

    if (submitted == true && mounted) {
      if (!context.read<ConnectivityService>().ensureOnline(context)) {
        commentCtrl.dispose();
        return;
      }
      final state = context.read<AppState>();
      try {
        await state.backend.submitReview(
          orderId: _order!.id,
          targetType: 'restaurant',
          targetId: _order!.restaurantId,
          rating: restaurantRating,
          comment: commentCtrl.text,
        );
        if (_order!.driverId != null) {
          await state.backend.submitReview(
            orderId: _order!.id,
            targetType: 'driver',
            targetId: _order!.driverId!,
            rating: driverRating,
            comment: commentCtrl.text,
          );
        }
        await state.backend.markOrderRated(_order!.id);
        if (mounted) {
          setState(() => _order = _order!.copyWith(customerRated: true));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(AppStrings.tr('شكراً لك! تم توثيق تقييمك كطلب حقيقي.'))),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(ErrorTranslator.toArabic(e))),
          );
        }
      }
    }
    commentCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;

    return Scaffold(
      appBar: AppBar(
        title: Text(order != null ? AppStrings.tr('تتبع {0}', [order.orderNumber]) : AppStrings.tr('تتبع الطلب')),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: order == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Live OpenStreetMap Tracker
                  TrackingMapWidget(
                    height: 290,
                    showRoute: true,
                    restaurantPoint: LatLng(
                      order.restaurantLat ?? AppConfig.defaultLat,
                      order.restaurantLng ?? AppConfig.defaultLng,
                    ),
                    customerPoint: LatLng(order.deliveryLat, order.deliveryLng),
                    driverPoint: _driverLoc != null
                        ? LatLng(_driverLoc!.latitude, _driverLoc!.longitude)
                        : null,
                    onRouteComputed: (r) {
                      if (mounted) setState(() => _routeInfo = r);
                    },
                  ),
                  const SizedBox(height: 14),
                  // Clear cancellation explanation (restaurant rejected / cancelled)
                  if (order.status == OrderStatus.cancelled) ...[
                    Card(
                      color: AppTheme.softAccent(context),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.cancel_rounded,
                                    color: AppTheme.accent, size: 22),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _cancelledTitle(order),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      color: AppTheme.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (order.cancellationReason.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                AppStrings.tr('السبب: {0}', [
                                  AppStrings.trText(order.cancellationReason.trim()),
                                ]),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              AppStrings.tr(
                                'لن تدفع أي مبلغ لأن الدفع يتم عند الاستلام. يمكنك الطلب من مطعم آخر أو إعادة المحاولة.',
                              ),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  // Status & ETA
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  order.status.arabicLabel,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              if ((_routeInfo != null || _driverLoc != null) &&
                                  order.status.isActive)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppTheme.softPrimary(context),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.schedule_rounded,
                                          size: 15, color: AppTheme.primary),
                                      const SizedBox(width: 4),
                                      Text(
                                        _routeInfo != null &&
                                                _routeInfo!.durationMinutes > 0
                                            ? AppStrings.tr('~{0} د', [_routeInfo!.durationMinutes])
                                            : AppStrings.tr('~{0} د', [LocationService.estimateMinutes(LatLng(_driverLoc!.latitude, _driverLoc!.longitude), LatLng(order.deliveryLat, order.deliveryLng))]),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.primary,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          OrderStatusStepper(status: order.status),
                          if (order.status == OrderStatus.pending) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.softAmber(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppTheme.amber.withAlpha(110),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.hourglass_top_rounded,
                                      color: AppTheme.amber, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      AppStrings.tr(
                                        'طلبك وصل للمطعم وينتظر الموافقة. عادة يتم الرد خلال دقائق. إذا تأخر الرد يمكنك إلغاء الطلب من الأسفل.',
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                        color: AppTheme.amber,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (order.status == OrderStatus.delivered &&
                              order.confirmedByRole != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.softSuccess(context),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.verified_rounded,
                                      color: AppTheme.success, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      AppStrings.tr('تم تأكيد التسليم نهائياً من طرف: {0}', [order.confirmedByRole == UserRole.customer ? AppStrings.tr('الزبون') : AppStrings.tr('عامل التوصيل')]),
                                      style: const TextStyle(
                                        color: AppTheme.success,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Driver card with DIRECT PHONE CALL (no chat)
                  if (order.driverId != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: AppTheme.softInfo(context),
                              child: const Icon(Icons.delivery_dining_rounded,
                                  color: AppTheme.info, size: 26),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppStrings.tr('عامل التوصيل'),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.textSecondary(context),
                                    ),
                                  ),
                                  Text(
                                    order.driverName ?? AppStrings.tr('مندوب التوصيل'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.success,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => CallService.callPhone(
                                  context, order.driverPhone ?? ''),
                              icon: const Icon(Icons.phone_rounded, size: 18),
                              label: Text(AppStrings.tr('اتصال')),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Delivery OTP Card (give this 4-digit code to the driver upon receiving the order)
                  if (order.status.isActive &&
                      order.deliveryOtp.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Card(
                      color: AppTheme.softPrimary(context),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: AppTheme.primary.withAlpha(110),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary.withAlpha(28),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.pin_rounded,
                                    color: AppTheme.primary,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        AppStrings.tr('رمز تأكيد التسليم (OTP)'),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      Text(
                                        AppStrings.tr('أعطِ هذا الرمز للسائق فقط بعد استلام طلبك كاملاً.'),
                                        style: TextStyle(fontSize: 11.5),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    order.deliveryOtp,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 20,
                                      letterSpacing: 4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _regeneratingOtp
                                        ? null
                                        : _regenerateOtp,
                                    icon: _regeneratingOtp
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2),
                                          )
                                        : const Icon(
                                            Icons.refresh_rounded,
                                            size: 16,
                                          ),
                                    label: Text(
                                      AppStrings.tr('نسيت الرمز أو هاتفك مغلق؟ ولّد رمزاً جديداً'),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppStrings.tr(
                                'يمكنك أيضاً تأكيد الاستلام من هاتفك بالزر الأخضر بالأسفل دون الحاجة إلى الرمز.',
                              ),
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Dual Delivery Confirmation (Customer side)
                  if (order.status.canConfirmDelivery) ...[
                    const SizedBox(height: 14),
                    if (order.isDisputed)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.softAccent(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.accent),
                        ),
                        child: Text(
                          AppStrings.tr('تم تسجيل اعتراضك على تسليم الطلب ({0}). تم إيقاف التأكيد التلقائي حتى تراجع الإدارة البلاغ.', [order.disputeReason]),
                          style: const TextStyle(
                            color: AppTheme.accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      )
                    else if (order.customerConfirmedDelivery &&
                        !order.driverConfirmedDelivery)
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
                                AppStrings.tr('لقد أكدت استلام الطلبية. بانتظار تأكيد عامل التوصيل لإتمام الطلب نهائياً.'),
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
                        onPressed: _confirming ? null : _confirmReceived,
                        icon: const Icon(Icons.check_circle_rounded),
                        label: Text(
                          _confirming
                              ? AppStrings.tr('جاري التأكيد...')
                              : (order.driverConfirmedDelivery
                                  ? AppStrings.tr('أكد السائق التسليم — اضغط لتأكيد الاستلام')
                                  : AppStrings.tr('توصلت بالطلبية — تأكيد الاستلام')),
                        ),
                      ),
                    if (order.driverConfirmedDelivery &&
                        !order.customerConfirmedDelivery &&
                        !order.isDisputed) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.accent,
                          side: const BorderSide(color: AppTheme.accent),
                        ),
                        onPressed: () async {
                          final reasonCtrl = TextEditingController();
                          final reason = await showDialog<String>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(AppStrings.tr('الاعتراض على التسليم')),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    AppStrings.tr('إذا لم تستلم طلبك، اكتب السبب وسيُوقف التأكيد التلقائي لمدة 24 ساعة ويُحال الطلب للإدارة.'),
                                    style: TextStyle(fontSize: 12.5),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: reasonCtrl,
                                    maxLines: 3,
                                    decoration: InputDecoration(
                                      labelText: AppStrings.tr('سبب الاعتراض'),
                                      hintText:
                                          AppStrings.tr('مثال: لم يصل السائق أو الطلب غير كامل'),
                                    ),
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: Text(AppStrings.tr('إلغاء')),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.accent,
                                  ),
                                  onPressed: () => Navigator.pop(
                                    ctx,
                                    reasonCtrl.text.trim(),
                                  ),
                                  child: Text(AppStrings.tr('إرسال الاعتراض')),
                                ),
                              ],
                            ),
                          );
                          reasonCtrl.dispose();
                          if (reason == null ||
                              reason.isEmpty ||
                              !context.mounted) return;
                          try {
                            final updated =
                                await context.read<AppState>().disputeDelivery(
                                      orderId: order.id,
                                      reason: reason,
                                    );
                            if (!mounted) return;
                            setState(() => _order = updated);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppStrings.tr('تم تسجيل اعتراضك وإيقاف التأكيد التلقائي.'),
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ErrorTranslator.toArabic(e)),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.report_problem_outlined,
                            size: 18),
                        label: Text(AppStrings.tr('لم أستلم طلبي — اعتراض')),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.tr('أعطِ رمز OTP للسائق لتأكيد التسليم فوراً، أو يُؤكد تلقائياً بعد 24 ساعة في حال عدم وجود اعتراض.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],

                  if (order.status == OrderStatus.pending) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.accent,
                        side: const BorderSide(color: AppTheme.accent),
                      ),
                      onPressed: () async {
                        final reason = await CancelOrderDialog.show(
                          context,
                          role: UserRole.customer,
                        );
                        if (reason == null || !context.mounted) return;
                        try {
                          final updated =
                              await context.read<AppState>().cancelOrder(
                                    orderId: order.id,
                                    role: UserRole.customer,
                                    reason: reason,
                                  );
                          if (!mounted) return;
                          setState(() => _order = updated);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(AppStrings.tr('تم إلغاء الطلب وحفظ السبب.'))),
                          );
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(ErrorTranslator.toArabic(e))),
                          );
                        }
                      },
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: Text(AppStrings.tr('إلغاء الطلب')),
                    ),
                  ],

                  if (order.status == OrderStatus.delivered &&
                      !order.customerRated) ...[
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: _showRatingDialog,
                      icon: const Icon(Icons.star_rounded),
                      label: Text(AppStrings.tr('قيّم المطعم وعامل التوصيل')),
                    ),
                  ],

                  const SizedBox(height: 14),
                  // Restaurant info + Direct Call
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.softPrimary(context),
                        child: const Icon(Icons.storefront_rounded,
                            color: AppTheme.primary),
                      ),
                      title: Text(
                        order.restaurantName ?? AppStrings.tr('المطعم'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(order.restaurantAddress ?? ''),
                      trailing: IconButton.filledTonal(
                        onPressed: () => CallService.callPhone(
                            context, order.restaurantPhone ?? ''),
                        icon: const Icon(Icons.phone_rounded,
                            color: AppTheme.primary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Order summary
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.tr('تفاصيل الطلب'),
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                          const Divider(height: 18),
                          ...order.items.map(
                            (i) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text('${i.quantity}x ${i.mealName}'),
                                  ),
                                  Text(
                                    AppConfig.formatPrice(i.lineTotal),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppStrings.tr('الإجمالي (دفع عند الاستلام)'),
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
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
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}
