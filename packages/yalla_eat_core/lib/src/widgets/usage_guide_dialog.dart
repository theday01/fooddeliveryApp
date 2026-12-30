import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_theme.dart';
import '../services/locale_controller.dart';

class GuideTipItem {
  const GuideTipItem({
    required this.icon,
    required this.title,
    required this.description,
    this.color = AppTheme.primary,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;
}

/// Reusable first-run onboarding & usage guide modal with a persistent
/// "فهمت، لا تظهرها مرة أخرى" button backed by SharedPreferences.
class UsageGuideDialog extends StatelessWidget {
  const UsageGuideDialog({
    super.key,
    required this.prefKey,
    required this.title,
    required this.subtitle,
    required this.items,
    required this.headerIcon,
    this.highlightNote,
    this.buttonLabel,
  });

  final String prefKey;
  final String title;
  final String subtitle;
  final List<GuideTipItem> items;
  final IconData headerIcon;
  final String? highlightNote;
  final String? buttonLabel;

  static Future<void> showIfFirstTime(
    BuildContext context, {
    required String prefKey,
    required String title,
    required String subtitle,
    required List<GuideTipItem> items,
    required IconData headerIcon,
    String? highlightNote,
    String? buttonLabel,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(prefKey) == true) return;
    } catch (_) {
      return;
    }
    if (!context.mounted) return;
    await show(
      context,
      prefKey: prefKey,
      title: title,
      subtitle: subtitle,
      items: items,
      headerIcon: headerIcon,
      highlightNote: highlightNote,
      buttonLabel: buttonLabel,
    );
  }

  static Future<void> show(
    BuildContext context, {
    required String prefKey,
    required String title,
    required String subtitle,
    required List<GuideTipItem> items,
    required IconData headerIcon,
    String? highlightNote,
    String? buttonLabel,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UsageGuideDialog(
        prefKey: prefKey,
        title: title,
        subtitle: subtitle,
        items: items,
        headerIcon: headerIcon,
        highlightNote: highlightNote,
        buttonLabel: buttonLabel,
      ),
    );
  }

  Future<void> _dismissForever(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefKey, true);
    } catch (_) {}
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 640, maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryDark, AppTheme.primary],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(45),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(headerIcon, color: Colors.white, size: 28),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withAlpha(230),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable tips
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                children: [
                  ...items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: item.color.withAlpha(28),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(item.icon, color: item.color, size: 21),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.description,
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    height: 1.48,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (highlightNote != null && highlightNote!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.softInfo(context),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.tips_and_updates_rounded,
                            color: AppTheme.info,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              highlightNote!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.info,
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

            // Footer button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _dismissForever(context),
                    icon: const Icon(Icons.check_circle_rounded, size: 20),
                    label: Text(
                      buttonLabel ?? AppStrings.tr('فهمت، لا تظهرها مرة أخرى'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
