import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import '../auth_screen.dart';
import '../driver/driver_shell.dart';
import '../location_onboarding_screen.dart';
import 'customer_shell.dart';
import 'order_history_screen.dart';
import 'referral_screen.dart';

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
                  title: const Text(
                    'سجل الطلبات الكامل',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text('جميع طلباتك السابقة وإعادة الطلب بنقرة'),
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
                      color: AppTheme.softSuccess(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.card_giftcard_rounded,
                        color: AppTheme.success),
                  ),
                  title: const Text(
                    'دعوة صديق (اربح رصيداً)',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    'اربح ${AppConfig.formatPrice(state.platformSettings.referralRewardAmount)} عن كل متجر ينجز أول مبيعة',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded,
                      size: 15),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ReferralScreen(),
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
                    AppStrings.pick(
                      ar: 'القوانين والشروط',
                      darija: 'القوانين والشروط',
                      fr: 'Conditions & Règles',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    AppStrings.pick(
                      ar: 'سياسة استرجاع الرصيد وقواعد حسابك',
                      darija: 'استرجاع الصولد والقوانين ديال الكونط ديالك',
                      fr: 'Remboursement du solde et règles de votre compte',
                    ),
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
                  title: const Text(
                    'طريقة الدفع المعتمدة',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle:
                      const Text('الدفع نقداً عند الاستلام (${AppConfig.currency})'),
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
              title: const Text(
                'إبلاغ',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.accent,
                ),
              ),
              subtitle: const Text(
                'بلّغ عن أي مشكلة تقنية أو طلبية أو ملاحظة للمطور',
              ),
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
                  const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: AppTheme.primary),
                      SizedBox(width: 8),
                      Text(
                        'عن التطبيق',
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
                  const _AboutRow(label: 'الاسم', value: AppConfig.brandName),
                  const SizedBox(height: 6),
                  const _AboutRow(
                      label: 'الإصدار', value: 'v${AppConfig.appVersion}'),
                  const SizedBox(height: 6),
                  const _AboutRow(
                    label: 'المطور الرئيسي',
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
            label: const Text('تسجيل الخروج'),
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
