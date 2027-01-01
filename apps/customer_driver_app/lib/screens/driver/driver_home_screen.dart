import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import '../customer/notifications_screen.dart';
import '../location_onboarding_screen.dart';
import 'driver_earnings_screen.dart';
import 'driver_shell.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _detectDriverZone();
    });
  }

  Future<void> _detectDriverZone() async {
    if (!mounted) return;
    setState(() => _locating = true);
    final res = await context.read<AppState>().refreshDriverGpsLocation();
    if (!mounted) return;
    setState(() => _locating = false);
    if (!res.isRealGps && res.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isOnline = state.user?.isDriverOnline ?? false;
    final nearby = state.nearbyDriverOrders;
    final hiddenCount = state.outOfRangeDriverOrdersCount;
    final activeOrder = state.activeDriverOrder;
    final unread = state.unreadNotificationsCount;
    const radiusOptions = [5.0, 10.0, 15.0, 25.0, 40.0];

    return Scaffold(
      appBar: AppBar(
        title: const BrandLogo(size: 32),
        actions: [
          IconButton(
            onPressed: () => DriverShell.showUsageGuide(context),
            icon: const Icon(Icons.help_outline_rounded),
            tooltip: AppStrings.tr('إرشادات التوصيل'),
          ),
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const DriverEarningsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.account_balance_wallet_rounded),
            tooltip: AppStrings.tr('أرباحي وتقييمي'),
          ),
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
            tooltip: AppStrings.tr('الإشعارات'),
          ),
          IconButton(
            onPressed: _locating ? null : _detectDriverZone,
            icon: _locating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded),
            tooltip: AppStrings.tr('تحديث موقعي عبر GPS'),
          ),
          IconButton(
            onPressed: state.refreshUserData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await state.refreshUserData();
          await _detectDriverZone();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Online / Offline card
            Card(
              color: isOnline
                  ? AppTheme.softSuccess(context)
                  : AppTheme.mutedSurface(context),
              child: SwitchListTile(
                value: isOnline,
                onChanged: state.toggleDriverOnline,
                activeColor: AppTheme.success,
                secondary: Icon(
                  isOnline
                      ? Icons.radio_button_checked_rounded
                      : Icons.pause_circle_outline_rounded,
                  color: isOnline
                      ? AppTheme.success
                      : AppTheme.textSecondary(context),
                  size: 30,
                ),
                title: Text(
                  isOnline ? AppStrings.tr('أنت متصل وجاهز للتوصيل') : AppStrings.tr('أنت غير متصل حالياً'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  isOnline
                      ? AppStrings.tr('تظهر لك الطلبات داخل نطاق مدينتك المحدد أدناه.')
                      : AppStrings.tr('فعّل الاتصال لاستقبال طلبات في نطاقك.'),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Earnings, rating and loyalty summary
            if (state.driverFinance != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DriverEarningsScreen(),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.softSuccess(context),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: AppTheme.success,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.tr('الرصيد المتاح: {0}', [
                                    AppConfig.formatPrice(
                                        state.driverFinance!.available),
                                  ]),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  AppStrings.tr(
                                      'المستوى: {0} • {1} توصيلة مكتملة', [
                                    state.driverFinance!.tierLabel,
                                    '${state.driverFinance!.completedDeliveries}',
                                  ]),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          RatingPill(
                            rating: state.driverFinance!.ratingAvg,
                            count: state.driverFinance!.ratingCount,
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 13),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Driver Geographic Zone / Radius Selector + Visual Circle Map
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          state.hasExplicitDriverLocation
                              ? Icons.gps_fixed_rounded
                              : Icons.warning_amber_rounded,
                          size: 18,
                          color: state.hasExplicitDriverLocation
                              ? AppTheme.success
                              : AppTheme.amber,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            state.driverLocationLabel ??
                                (state.user?.hasSavedLocation ?? false
                                    ? state.activeUserAddress
                                    : AppStrings.tr('لم يتم تحديد مدينتك بعد (الدار البيضاء مؤقتاً)')),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const LocationOnboardingScreen(
                                  isFromSettings: true,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.edit_location_alt_outlined,
                              size: 16),
                          label: Text(AppStrings.tr('تغيير')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TrackingMapWidget(
                      height: 140,
                      showRoute: false,
                      pickedPoint: state.activeDriverLocation,
                      radiusCenter: state.activeDriverLocation,
                      radiusKm: state.driverRadiusKm,
                      zoom: state.driverRadiusKm <= 10
                          ? 11.4
                          : (state.driverRadiusKm <= 25 ? 10.2 : 9.4),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppStrings.tr('نطاق التوصيل (داخل نفس المدينة):'),
                          style: TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          AppStrings.tr('{0} كم', [state.driverRadiusKm.round()]),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: radiusOptions.map((km) {
                          final selected = state.driverRadiusKm == km;
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChoiceChip(
                              selected: selected,
                              onSelected: (_) => state.setDriverRadiusKm(km),
                              label: Text(AppStrings.tr('{0} كم', [km.round()])),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (activeOrder != null) ...[
              const SizedBox(height: 14),
              InkWell(
                onTap: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => const DriverShell(initialIndex: 1),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.info,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.delivery_dining_rounded,
                          color: Colors.white, size: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.tr('لديك توصيل نشط {0}', [activeOrder.orderNumber]),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${activeOrder.status.arabicLabel} • ${activeOrder.deliveryAddress}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withAlpha(225),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded,
                          color: Colors.white, size: 16),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppStrings.tr('الطلبات المتاحة ({0})', [nearby.length]),
                  style: const TextStyle(
                      fontSize: 16.5, fontWeight: FontWeight.w800),
                ),
                if (hiddenCount > 0)
                  Text(
                    AppStrings.tr('{0} خارج نطاقك', [hiddenCount]),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (!isOnline)
              EmptyStateView(
                icon: Icons.wifi_off_rounded,
                title: AppStrings.tr('فعّل وضع الاتصال'),
                subtitle: AppStrings.tr('قم بتشغيل زر الاتصال بالأعلى لعرض الطلبات القريبة.'),
              )
            else if (nearby.isEmpty)
              EmptyStateView(
                icon: Icons.inventory_2_outlined,
                title:
                    AppStrings.tr('لا توجد طلبات داخل نطاق {0} كم حالياً', [state.driverRadiusKm.round()]),
                subtitle:
                    AppStrings.tr('تأكد أن موقعك الجغرافي مضبوط على مدينتك الحالية. اسحب للتحديث أو وسّع النطاق.'),
              )
            else
              ...nearby.asMap().entries.map(
                (mapEntry) {
                  final idx = mapEntry.key;
                  final entry = mapEntry.value;
                  final order = entry.order;
                  final isReady = order.status == OrderStatus.readyForPickup;
                  final isPending = order.status == OrderStatus.pending;
                  final totalTripKm =
                      entry.toRestaurantKm + entry.toCustomerKm;
                  final etaMin =
                      ((totalTripKm / 22.0) * 60).round().clamp(3, 180);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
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
                                    order.restaurantName ?? AppStrings.tr('مطعم'),
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (idx == 0) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppTheme.softPrimary(context),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      AppStrings.tr('الأقرب إليك'),
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.softSuccess(context),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '+${AppConfig.formatPrice(order.deliveryFee)}',
                                    style: const TextStyle(
                                      color: AppTheme.success,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                OrderStatusBadge(status: order.status),
                                const SizedBox(width: 8),
                                Text(
                                  order.orderNumber,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary(context),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            if (order.isRamadanPreorder &&
                                order.preorderSlot.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0E1B3D).withAlpha(22),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color:
                                        const Color(0xFFF5B841).withAlpha(140),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.nights_stay_rounded,
                                        size: 14, color: Color(0xFFD97706)),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        AppStrings.tr('طلب مسبق رمضان: {0}', [order.preorderSlot]),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFFB45309),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.storefront_rounded,
                                    size: 15, color: AppTheme.primary),
                                const SizedBox(width: 4),
                                Text(
                                  AppStrings.tr('المطعم {0}', [LocationService.formatDistance(entry.toRestaurantKm)]),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(width: 12),
                                const Icon(Icons.home_rounded,
                                    size: 15, color: AppTheme.success),
                                const SizedBox(width: 4),
                                Text(
                                  AppStrings.tr('الزبون {0}', [LocationService.formatDistance(entry.toCustomerKm)]),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.route_rounded,
                                    size: 15, color: AppTheme.info),
                                const SizedBox(width: 4),
                                Text(
                                  AppStrings.tr(
                                    'المسار الكلي: {0} • ~{1} دقيقة', [
                                    LocationService.formatDistance(totalTripKm),
                                    etaMin,
                                  ]),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.info,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined,
                                    size: 16, color: AppTheme.primary),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    order.deliveryAddress,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (isPending)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.mutedSurface(context),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  AppStrings.tr('بانتظار موافقة المطعم على الطلب قبل إتاحة القبول'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                              )
                            else
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isReady
                                      ? AppTheme.primary
                                      : AppTheme.info,
                                ),
                                onPressed: () async {
                                  if (!context
                                      .read<ConnectivityService>()
                                      .ensureOnline(context)) return;
                                  try {
                                    await state.acceptOrderAsDriver(order.id);
                                    if (!context.mounted) return;
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const DriverShell(initialIndex: 1),
                                      ),
                                    );
                                  } catch (e) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content:
                                            Text(ErrorTranslator.toArabic(e)),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.check_circle_rounded),
                                label: Text(
                                  isReady
                                      ? AppStrings.tr('قبول التوصيل الآن • تحصيل {0}', [AppConfig.formatPrice(order.total)])
                                      : AppStrings.tr('حجز التوصيل (قيد التحضير بالمطعم)'),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
