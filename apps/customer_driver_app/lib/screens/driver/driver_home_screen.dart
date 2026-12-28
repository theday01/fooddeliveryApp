import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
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
    const radiusOptions = [5.0, 10.0, 15.0, 25.0, 40.0];

    return Scaffold(
      appBar: AppBar(
        title: const BrandLogo(size: 32),
        actions: [
          IconButton(
            onPressed: _locating ? null : _detectDriverZone,
            icon: _locating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded),
            tooltip: 'تحديث موقعي الجغرافي',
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
                  isOnline ? 'أنت متصل وجاهز للتوصيل' : 'أنت غير متصل حالياً',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  isOnline
                      ? 'تظهر لك الطلبات داخل نطاق مدينتك فقط.'
                      : 'فعّل الاتصال لاستقبال طلبات في نطاقك.',
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Driver Geographic Zone / Radius Selector
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            size: 18, color: AppTheme.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            state.driverLocationLabel ??
                                state.activeUserAddress,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        Text(
                          'نطاق ${state.driverRadiusKm.round()} كم',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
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
                              label: Text('${km.round()} كم'),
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
                              'لديك توصيل نشط ${activeOrder.orderNumber}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              activeOrder.deliveryAddress,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withAlpha(220),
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
                  'الطلبات المتاحة في نطاقك (${nearby.length})',
                  style: const TextStyle(
                      fontSize: 16.5, fontWeight: FontWeight.w800),
                ),
                if (hiddenCount > 0)
                  Text(
                    '$hiddenCount خارج مدينتك',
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
              const EmptyStateView(
                icon: Icons.wifi_off_rounded,
                title: 'فعّل وضع الاتصال',
                subtitle: 'قم بتشغيل زر الاتصال بالأعلى لعرض الطلبات القريبة.',
              )
            else if (nearby.isEmpty)
              EmptyStateView(
                icon: Icons.inventory_2_outlined,
                title: 'لا توجد طلبات داخل نطاق ${state.driverRadiusKm.round()} كم حالياً',
                subtitle:
                    'تظهر لك فقط الطلبات التي يقع فيها المطعم والزبون ضمن نفس مدينتك/نطاقك. اسحب للتحديث أو وسّع النطاق.',
              )
            else
              ...nearby.map(
                (entry) {
                  final order = entry.order;
                  final isReady = order.status == OrderStatus.readyForPickup;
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
                                    order.restaurantName ?? 'مطعم',
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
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
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.storefront_rounded,
                                    size: 15, color: AppTheme.primary),
                                const SizedBox(width: 4),
                                Text(
                                  'يبعد المطعم ${LocationService.formatDistance(entry.toRestaurantKm)}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(width: 12),
                                Icon(Icons.home_rounded,
                                    size: 15, color: AppTheme.success),
                                const SizedBox(width: 4),
                                Text(
                                  'الزبون ${LocationService.formatDistance(entry.toCustomerKm)}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700),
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
                                    ? 'قبول التوصيل الآن • تحصيل ${AppConfig.formatPrice(order.total)}'
                                    : 'حجز التوصيل (قيد التحضير بالمطعم)',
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
