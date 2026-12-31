import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../services/locale_controller.dart';

/// First-run Language Picker shown immediately after the Splash/Loading Screen.
/// Uses its OWN mounted BuildContext when navigating to [nextScreenBuilder]
/// so it never freezes after SplashScreen is disposed.
class LanguagePickerScreen extends StatefulWidget {
  const LanguagePickerScreen({
    super.key,
    required this.nextScreenBuilder,
  });

  final WidgetBuilder nextScreenBuilder;

  @override
  State<LanguagePickerScreen> createState() => _LanguagePickerScreenState();
}

class _LanguagePickerScreenState extends State<LanguagePickerScreen> {
  AppLanguage _selected = LocaleController.instance.language;
  bool _saving = false;

  String _t({
    required String ar,
    required String darija,
    required String fr,
  }) {
    switch (_selected) {
      case AppLanguage.darija:
        return darija;
      case AppLanguage.fr:
        return fr;
      case AppLanguage.ar:
        return ar;
    }
  }

  Future<void> _confirm() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await LocaleController.instance.setLanguage(_selected);
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: widget.nextScreenBuilder),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = _selected.direction == TextDirection.rtl;
    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Center(
                  child: Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.primaryDark, AppTheme.primary],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withAlpha(75),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.translate_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  AppConfig.brandName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _t(
                    ar: 'اختر لغتك',
                    darija: 'ختار لغتك',
                    fr: 'Choisissez votre langue',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 28),
                _LangCard(
                  language: AppLanguage.darija,
                  subtitle: 'مكتوبة بالدارجة المغربية الحقيقية والقريبة للقلب',
                  selected: _selected == AppLanguage.darija,
                  onTap: () => setState(() => _selected = AppLanguage.darija),
                ),
                const SizedBox(height: 12),
                _LangCard(
                  language: AppLanguage.ar,
                  subtitle: 'اللغة العربية الفصحى الواضحة والمرتبة',
                  selected: _selected == AppLanguage.ar,
                  onTap: () => setState(() => _selected = AppLanguage.ar),
                ),
                const SizedBox(height: 12),
                _LangCard(
                  language: AppLanguage.fr,
                  subtitle: 'Interface complète en français',
                  selected: _selected == AppLanguage.fr,
                  onTap: () => setState(() => _selected = AppLanguage.fr),
                ),
                const Spacer(flex: 2),
                ElevatedButton.icon(
                  onPressed: _saving ? null : _confirm,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    _t(
                      ar: 'متابعة',
                      darija: 'كمّل دابا',
                      fr: 'Continuer',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _t(
                    ar: 'يمكنك تغيير اللغة في أي وقت من الإعدادات.',
                    darija: 'تقدر تبدل اللغة فأي وقت من الإعدادات.',
                    fr: 'Vous pouvez changer la langue à tout moment dans les paramètres.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LangCard extends StatelessWidget {
  const _LangCard({
    required this.language,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final AppLanguage language;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppTheme.softPrimary(context)
          : AppTheme.cardColor(context),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color:
                  selected ? AppTheme.primary : AppTheme.borderColor(context),
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Text(language.flag, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      language.nativeLabel,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected
                    ? AppTheme.primary
                    : AppTheme.textSecondary(context),
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Settings card allowing the user to switch language at any time.
/// MANDATORILY closes the app after confirmation so the new language
/// and text direction (RTL/LTR) apply cleanly on relaunch.
class LanguageSettingsCard extends StatelessWidget {
  const LanguageSettingsCard({super.key});

  Future<void> _forceCloseApp() async {
    try {
      await SystemNavigator.pop();
    } catch (_) {}
    await Future<void>.delayed(const Duration(milliseconds: 200));
    exit(0);
  }

  Future<void> _select(BuildContext context, AppLanguage lang) async {
    final current = LocaleController.instance.language;
    if (lang == current) return;
    await LocaleController.instance.setLanguage(lang);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: Directionality(
          textDirection: lang.direction,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            icon: const Icon(
              Icons.restart_alt_rounded,
              color: AppTheme.primary,
              size: 40,
            ),
            title: Text(AppStrings.t('language_restart_title')),
            content: Text(
              AppStrings.t('language_restart_msg'),
              textAlign: TextAlign.center,
              style: const TextStyle(height: 1.55, fontWeight: FontWeight.w600),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              ElevatedButton.icon(
                onPressed: _forceCloseApp,
                icon: const Icon(Icons.power_settings_new_rounded, size: 18),
                label: Text(AppStrings.t('language_close_now')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LocaleController.instance,
      builder: (context, _) {
        final current = LocaleController.instance.language;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.softPrimary(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.translate_rounded,
                        color: AppTheme.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.t('language_title'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                          Text(
                            AppStrings.t('language_subtitle'),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: AppLanguage.values.map((lang) {
                    final sel = current == lang;
                    return ChoiceChip(
                      selected: sel,
                      selectedColor: AppTheme.softPrimary(context),
                      onSelected: (_) => _select(context, lang),
                      label: Text(
                        '${lang.flag} ${lang.nativeLabel}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                          color: sel
                              ? AppTheme.primary
                              : AppTheme.textPrimary(context),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
