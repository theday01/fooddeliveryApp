import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'driver_shell.dart';

class DriverHomeScreen extends StatelessWidget {
  const DriverHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isOnline = state.user?.isDriverOnline ?? false;
    final available = state.availableOrders;
    final activeOrder = state.activeDriverOrder;

    return Scaffold(
      appBar: AppBar(
        title: const BrandLogo(size: 32),
        actions: [
          IconButton(
            onPressed: state.refreshUserData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshUserData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Online / Offline card
            Card(
              color: isOnline ? AppTheme.successSoft : AppTheme.surfaceMuted,
              child: SwitchListTile(
                value: isOnline,
                onChanged: state.toggleDriverOnline,
                activeColor: AppTheme.success,
                secondary: Icon(
                  isOnline
                      ? Icons.radio_button_checked_rounded
                      : Icons.pause_circle_outline_rounded,
                  color: isOnline ? AppTheme.success : AppTheme.inkSecondary,
                  size: 30,
                ),
                title: Text(
                  isOnline ? 'أنت متصل وجاهز للتوصيل' : 'أنت غير متصل حالياً',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  isOnline
                      ? 'تظهر لك الطلبات الجاهزة من المطاعم القريبة.'
                      : 'فعّل الاتصال لاستقبال طلبات جديدة.',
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
            const Text(
              'الطلبات الجاهزة للاستلام',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (!isOnline)
              const EmptyStateView(
                icon: Icons.wifi_off_rounded,
                title: 'فعّل وضع الاتصال',
                subtitle: 'قم بتشغيل زر الاتصال بالأعلى لعرض الطلبات الجاهزة.',
              )
            else if (available.isEmpty)
              const EmptyStateView(
                icon: Icons.inventory_2_outlined,
                title: 'لا توجد طلبات جاهزة حالياً',
                subtitle: 'اسحب للأسفل للتحديث فور تجهيز المطعم لطلب جديد.',
              )
            else
              ...available.map(
                (order) => Padding(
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
                                  color: AppTheme.successSoft,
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
                          Text(
                            'رقم الطلب: ${order.orderNumber} • التحصيل: ${AppConfig.formatPrice(order.total)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.inkSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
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
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () async {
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
                            label: const Text('قبول التوصيل'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
