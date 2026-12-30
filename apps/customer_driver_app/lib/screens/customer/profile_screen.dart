import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import '../auth_screen.dart';
import '../location_onboarding_screen.dart';
import 'order_history_screen.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    final isDriverMode = state.activeMode == UserRole.driver;

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.t('profile_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User Profile Card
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
                          user?.fullName ?? AppStrings.tr('مستخدم'),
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
                        Row(
                          children: [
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
                            if (isDriverMode && user != null) ...[
                              const SizedBox(width: 8),
                              RatingPill(
                                rating: user.ratingAvg,
                                count: user.ratingCount,
                              ),
                            ],
                          ],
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

          // App Language (Arabic / Darija / French)
          const LanguageSettingsCard(),
          const SizedBox(height: 12),

          // Smart User Preferences & Shortcuts
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.softPrimary(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.location_on_rounded,
                        color: AppTheme.primary),
                  ),
                  title: Text(
                    AppStrings.t('default_address'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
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
                        builder: (_) => const LocationOnboardingScreen(
                            isFromSettings: true),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.softAmber(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.history_rounded,
                        color: AppTheme.amber),
                  ),
                  title: Text(
                    AppStrings.t('order_history_full'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    isDriverMode
                        ? AppStrings.t('driver_history_title')
                        : AppStrings.pick(
                            ar: 'جميع طلباتك السابقة وإعادة الطلب بنقرة',
                            darija: 'كاع الكوموندات اللي دازو وتعاود كوموندي',
                            fr: 'Toutes vos commandes passées',
                          ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded,
                      size: 15),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CustomerOrderHistoryScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.softPrimary(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.gavel_rounded,
                        color: AppTheme.primary),
                  ),
                  title: Text(
                    AppStrings.t('terms_title'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    isDriverMode
                        ? AppStrings.t('terms_subtitle_driver')
                        : AppStrings.t('terms_subtitle_customer'),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded,
                      size: 15),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TermsAndRulesScreen(
                        role: state.activeMode,
                        commissionPercent:
                            state.platformSettings.commissionPercent,
                        minDeliveryFee: state.platformSettings.minDeliveryFee,
                        lowBalanceAlert:
                            state.platformSettings.minActiveBalance,
                        minTopUpAmount: state.platformSettings.minTopUpAmount,
                        maxCancellations:
                            state.platformSettings.maxRestaurantCancellations,
                        supportWhatsApp:
                            state.platformSettings.supportWhatsApp,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.softSuccess(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.payments_rounded,
                        color: AppTheme.success),
                  ),
                  title: Text(
                    AppStrings.t('payment_cod'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(AppStrings.t('payment_cod_sub')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Report Anything Button
          Card(
            color: AppTheme.accent.withAlpha(AppTheme.isDark(context) ? 35 : 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: AppTheme.accent.withAlpha(90)),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withAlpha(32),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.flag_rounded, color: AppTheme.accent),
              ),
              title: Text(
                AppStrings.t('report_title'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.accent,
                ),
              ),
              subtitle: Text(AppStrings.t('report_sub')),
              trailing: const Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: AppTheme.accent),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ReportIssueScreen(initialPhone: user?.phone ?? ''),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // About App Card (role, version, main developer Hamza Saadi — no Supabase text)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: AppTheme.primary),
                      SizedBox(width: 8),
                      Text(
                        AppStrings.tr('عن التطبيق'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppConfig.customerAppRole,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary(context),
                      height: 1.5,
                    ),
                  ),
                  const Divider(height: 20),
                  _AboutRow(label: AppStrings.tr('الاسم'), value: AppConfig.brandName),
                  const SizedBox(height: 6),
                  _AboutRow(
                      label: AppStrings.tr('الإصدار'), value: 'v${AppConfig.appVersion}'),
                  const SizedBox(height: 6),
                  _AboutRow(
                    label: AppStrings.tr('المطور الرئيسي'),
                    value: AppConfig.developerName,
                  ),
                ],
              ),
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
            label: Text(AppStrings.t('logout')),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary(context),
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
