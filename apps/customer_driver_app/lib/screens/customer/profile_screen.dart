import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import '../auth_screen.dart';
import '../driver/driver_shell.dart';
import '../location_onboarding_screen.dart';
import 'customer_shell.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    final isDriverMode = state.activeMode == UserRole.driver;

    return Scaffold(
      appBar: AppBar(title: const Text('حسابي والإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppTheme.softPrimary(context),
                    child: Icon(
                      isDriverMode
                          ? Icons.delivery_dining_rounded
                          : Icons.person_rounded,
                      color: AppTheme.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? 'مستخدم',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if ((user?.phone ?? '').isNotEmpty)
                          Text(
                            user!.phone,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.softPrimary(context),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            state.activeMode.arabicLabel,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Theme Mode (Light / Dark / System)
          const ThemeModeSettingsCard(),
          const SizedBox(height: 12),

          // Default delivery location
          Card(
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.softPrimary(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.location_on_rounded,
                    color: AppTheme.primary),
              ),
              title: const Text(
                'موقعي الافتراضي للتوصيل',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                state.activeUserAddress,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.edit_location_alt_outlined),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        const LocationOnboardingScreen(isFromSettings: true),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Switch Customer / Driver mode
          Card(
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.softInfo(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isDriverMode
                      ? Icons.shopping_bag_rounded
                      : Icons.delivery_dining_rounded,
                  color: AppTheme.info,
                ),
              ),
              title: Text(
                isDriverMode
                    ? 'التبديل إلى وضع الزبون'
                    : 'التبديل إلى وضع عامل التوصيل',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                isDriverMode
                    ? 'اطلب وجبات من المطاعم'
                    : 'استلم الطلبات الجاهزة ووصّلها للزبناء',
              ),
              trailing: const Icon(Icons.swap_horiz_rounded),
              onTap: () async {
                final next =
                    isDriverMode ? UserRole.customer : UserRole.driver;
                await state.switchMode(next);
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => next == UserRole.driver
                        ? const DriverShell()
                        : const CustomerShell(),
                  ),
                  (_) => false,
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.payments_outlined),
                  title: Text('طريقة الدفع'),
                  subtitle: Text('الدفع عند الاستلام فقط (MAD د.م)'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.map_outlined),
                  title: Text('خدمة الخرائط والبحث الذكي'),
                  subtitle: Text('OpenStreetMap + GPS + بحث متعدد اللهجات'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('التطبيق'),
                  subtitle: Text(
                    '${AppConfig.brandName} v2.0.0 ${state.isDemoMode ? '(وضع تجريبي)' : '(متصل بـ Supabase)'}',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.accent,
              side: const BorderSide(color: AppTheme.accent),
            ),
            onPressed: () async {
              await state.signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const AuthScreen()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
  }
}
