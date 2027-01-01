import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../models/platform_settings.dart';
import '../models/user_profile.dart';
import '../services/call_service.dart';
import '../services/locale_controller.dart';
import 'privacy_policy_screen.dart';
import 'terms_rules_screen.dart';

/// Professional "About app" screen shared by the customer/driver and partner apps.
/// Shows accurate, synchronized app metadata (name, version, build, developer,
/// official links, support and legal pages).
class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({
    super.key,
    required this.role,
    this.platformSettings = const PlatformSettings(),
  });

  final UserRole role;
  final PlatformSettings platformSettings;

  bool get _isPartner => role == UserRole.restaurant;

  String get _appName =>
      _isPartner ? AppConfig.partnerAppName : AppConfig.brandName;

  String get _roleBadge {
    switch (role) {
      case UserRole.customer:
        return AppStrings.pick(
          ar: 'تطبيق الزبائن',
          darija: 'تطبيق الكليان',
          fr: 'Application client',
        );
      case UserRole.driver:
        return AppStrings.pick(
          ar: 'تطبيق الزبائن وعاملي التوصيل',
          darija: 'تطبيق الكليان والليفرور',
          fr: 'Application client & livreur',
        );
      case UserRole.restaurant:
        return AppStrings.pick(
          ar: 'تطبيق المطاعم الشريكة',
          darija: 'تطبيق المطاعم الشريكة',
          fr: 'Application restaurants partenaires',
        );
    }
  }

  String get _roleDescription {
    switch (role) {
      case UserRole.customer:
        return AppConfig.customerAppRole;
      case UserRole.driver:
        return AppConfig.driverAppRole;
      case UserRole.restaurant:
        return AppConfig.partnerAppRole;
    }
  }

  Future<void> _openLink(BuildContext context, String url) async {
    try {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppStrings.pick(
                ar: 'تعذر فتح الرابط. الرجاء المحاولة مرة أخرى.',
                darija: 'ما قدرناش نفتحو الرابط. عاود المحاولة.',
                fr: 'Impossible d’ouvrir le lien. Veuillez réessayer.',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.pick(
              ar: 'تعذر فتح الرابط. الرجاء المحاولة مرة أخرى.',
              darija: 'ما قدرناش نفتحو الرابط. عاود المحاولة.',
              fr: 'Impossible d’ouvrir le lien. Veuillez réessayer.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final supportPhone = platformSettings.supportWhatsApp.isNotEmpty
        ? platformSettings.supportWhatsApp
        : AppConfig.defaultSupportWhatsApp;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.pick(
            ar: 'حول التطبيق',
            darija: 'على التطبيق',
            fr: 'À propos',
          ),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 26),
        children: [
          _buildHeroCard(context),
          const SizedBox(height: 14),
          _buildInfoCard(context),
          const SizedBox(height: 14),
          _buildSectionTitle(
            context,
            AppStrings.pick(
              ar: 'المطور',
              darija: 'المطور',
              fr: 'Développeur',
            ),
          ),
          _buildDeveloperCard(context),
          const SizedBox(height: 14),
          _buildSectionTitle(
            context,
            AppStrings.pick(
              ar: 'الموقع والدعم',
              darija: 'الموقع والدعم',
              fr: 'Site & assistance',
            ),
          ),
          Card(
            child: Column(
              children: [
                _buildLinkTile(
                  context,
                  icon: Icons.language_rounded,
                  color: AppTheme.info,
                  title: AppStrings.pick(
                    ar: 'الموقع الرسمي',
                    darija: 'الموقع الرسمي',
                    fr: 'Site officiel',
                  ),
                  subtitle: 'theday01.github.io/fooddeliveryApp',
                  onTap: () => _openLink(context, AppConfig.websiteUrl),
                ),
                const Divider(height: 1),
                _buildLinkTile(
                  context,
                  icon: Icons.chat_rounded,
                  color: AppTheme.success,
                  title: AppStrings.pick(
                    ar: 'واتساب الدعم',
                    darija: 'واتساب الدعم',
                    fr: 'Assistance WhatsApp',
                  ),
                  subtitle: AppConfig.supportWhatsAppDisplay,
                  onTap: () => CallService.openWhatsApp(
                    context,
                    supportPhone,
                    message: AppStrings.pick(
                      ar: 'السلام عليكم، أحتاج مساعدة بخصوص تطبيق YALLA EAT.',
                      darija: 'السلام، بغيت مساعدة بخصوص تطبيق YALLA EAT.',
                      fr: 'Bonjour, j’ai besoin d’aide concernant l’application YALLA EAT.',
                    ),
                  ),
                ),
                const Divider(height: 1),
                _buildLinkTile(
                  context,
                  icon: Icons.phone_in_talk_rounded,
                  color: AppTheme.primary,
                  title: AppStrings.pick(
                    ar: 'الاتصال الهاتفي بالدعم',
                    darija: 'الاتصال الهاتفي بالدعم',
                    fr: 'Appel du support',
                  ),
                  subtitle: AppConfig.supportWhatsAppDisplay,
                  onTap: () => CallService.callPhone(context, supportPhone),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildSectionTitle(
            context,
            AppStrings.pick(
              ar: 'القانوني والخصوصية',
              darija: 'القانوني والخصوصية',
              fr: 'Mentions légales & confidentialité',
            ),
          ),
          Card(
            child: Column(
              children: [
                _buildLinkTile(
                  context,
                  icon: Icons.privacy_tip_rounded,
                  color: AppTheme.primary,
                  title: AppStrings.pick(
                    ar: 'سياسة الخصوصية',
                    darija: 'سياسة الخصوصية',
                    fr: 'Politique de confidentialité',
                  ),
                  subtitle: AppStrings.pick(
                    ar: 'كيف نجمع بياناتك ونستخدمها ونحميها',
                    darija: 'كيفاش كنجمعو البيانات ديالك ونحموها',
                    fr: 'Comment vos données sont utilisées et protégées',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PrivacyPolicyScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _buildLinkTile(
                  context,
                  icon: Icons.gavel_rounded,
                  color: AppTheme.amber,
                  title: AppStrings.pick(
                    ar: 'القوانين والشروط',
                    darija: 'القوانين والشروط',
                    fr: 'Conditions & règles',
                  ),
                  subtitle: AppStrings.pick(
                    ar: 'حقوقك وواجباتك حسب نوع الحساب',
                    darija: 'الحقوق والواجبات ديالك حسب نوع الكونط',
                    fr: 'Vos droits et obligations selon votre compte',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TermsAndRulesScreen(
                        role: role,
                        commissionPercent: platformSettings.commissionPercent,
                        minDeliveryFee: platformSettings.minDeliveryFee,
                        lowBalanceAlert: platformSettings.minActiveBalance,
                        minTopUpAmount: platformSettings.minTopUpAmount,
                        maxCancellations:
                            platformSettings.maxRestaurantCancellations,
                        supportWhatsApp: supportPhone,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '© ${DateTime.now().year} ${AppConfig.brandName} — ${AppStrings.pick(
              ar: 'جميع الحقوق محفوظة',
              darija: 'جميع الحقوق محفوظة',
              fr: 'Tous droits réservés',
            )}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.pick(
              ar: 'صُنع بفخر في المغرب',
              darija: 'مصاوب بفخر فالمغرب',
              fr: 'Conçu avec fierté au Maroc',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(BuildContext context) {
    final accent = _isPartner ? AppTheme.amber : AppTheme.primary;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF0E1722), Color(0xFF1C2833)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        border: Border.all(color: accent.withAlpha(120), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(50),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -48,
            left: -34,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withAlpha(28),
              ),
            ),
          ),
          Positioned(
            bottom: -56,
            right: -28,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(10),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: _isPartner
                        ? const LinearGradient(
                            colors: [Color(0xFF1F1C1A), Color(0xFF3A312B)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          )
                        : const LinearGradient(
                            colors: [AppTheme.primary, AppTheme.accent],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                    border: _isPartner
                        ? Border.all(color: AppTheme.amber, width: 2.4)
                        : Border.all(
                            color: Colors.white.withAlpha(190),
                            width: 2,
                          ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withAlpha(105),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: _isPartner
                      ? const Icon(
                          Icons.restaurant_menu_rounded,
                          color: AppTheme.amber,
                          size: 38,
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            'assets/images/brand_logo.png',
                            package: 'yalla_eat_core',
                            width: 76,
                            height: 76,
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
                const SizedBox(height: 14),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    _appName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _pill(
                      icon: Icons.verified_rounded,
                      label: 'v${AppConfig.appVersion}',
                      color: accent,
                    ),
                    if (AppConfig.appBuild.trim().isNotEmpty)
                      _pill(
                        icon: Icons.build_circle_rounded,
                        label: AppStrings.pick(
                          ar: 'بناء ${AppConfig.appBuild}',
                          darija: 'بناء ${AppConfig.appBuild}',
                          fr: 'Build ${AppConfig.appBuild}',
                        ),
                        color: Colors.white,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: accent.withAlpha(30),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: accent.withAlpha(95)),
                  ),
                  child: Text(
                    _roleBadge,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _isPartner
                          ? const Color(0xFFFFD27A)
                          : const Color(0xFFFFB39A),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _roleDescription,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withAlpha(208),
                    fontSize: 12.8,
                    height: 1.55,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(42)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.apps_rounded, color: AppTheme.primary, size: 21),
                const SizedBox(width: 8),
                Text(
                  AppStrings.pick(
                    ar: 'معلومات التطبيق',
                    darija: 'معلومات التطبيق',
                    fr: 'Informations de l’application',
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _InfoRow(
              label: AppStrings.pick(
                ar: 'اسم التطبيق',
                darija: 'سمية التطبيق',
                fr: 'Nom de l’application',
              ),
              value: _appName,
            ),
            const SizedBox(height: 9),
            _InfoRow(
              label: AppStrings.pick(
                ar: 'الإصدار',
                darija: 'النسخة',
                fr: 'Version',
              ),
              value: 'v${AppConfig.appVersion}',
            ),
            if (AppConfig.appBuild.trim().isNotEmpty) ...[
              const SizedBox(height: 9),
              _InfoRow(
                label: AppStrings.pick(
                  ar: 'رقم البناء',
                  darija: 'رقم البناء',
                  fr: 'Numéro de build',
                ),
                value: AppConfig.appBuild,
              ),
            ],
            const SizedBox(height: 9),
            _InfoRow(
              label: AppStrings.pick(
                ar: 'نظام التشغيل',
                darija: 'نظام التشغيل',
                fr: 'Système requis',
              ),
              value: AppConfig.minAndroidLabel,
            ),
            const SizedBox(height: 9),
            _InfoRow(
              label: AppStrings.pick(
                ar: 'اللغة',
                darija: 'اللغة',
                fr: 'Langues',
              ),
              value: AppStrings.pick(
                ar: 'العربية • الدارجة • الفرنسية',
                darija: 'العربية • الدارجة • الفرنسية',
                fr: 'Arabe • Darija • Français',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(right: 4, left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: AppTheme.textSecondary(context),
        ),
      ),
    );
  }

  Widget _buildDeveloperCard(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              colors: [AppTheme.primary, AppTheme.accent],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          child: const Icon(
            Icons.code_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
        title: Text(
          '${AppConfig.developerName} / ${AppConfig.developerNameEn}',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          AppStrings.pick(
            ar: 'مطوّر ومصمّم التطبيق — اضغط لزيارة الموقع الشخصي',
            darija: 'مطور ومصمم التطبيق — دوز للموقع الشخصي',
            fr: 'Développeur & concepteur — voir le portfolio',
          ),
          style: const TextStyle(fontSize: 12, height: 1.4),
        ),
        trailing: const Icon(Icons.open_in_new_rounded, size: 18),
        onTap: () => _openLink(context, AppConfig.developerUrl),
      ),
    );
  }

  Widget _buildLinkTile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withAlpha(28),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 21),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: AppTheme.textSecondary(context),
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
      onTap: onTap,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
