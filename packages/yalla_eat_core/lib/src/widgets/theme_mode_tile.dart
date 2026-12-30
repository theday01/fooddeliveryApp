import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../services/theme_controller.dart';
import '../services/locale_controller.dart';

class ThemeModeSettingsCard extends StatelessWidget {
  const ThemeModeSettingsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final mode = ThemeController.instance.mode;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.brightness_6_rounded, color: AppTheme.primary),
                    SizedBox(width: 8),
                    Text(
                      AppStrings.tr('مظهر التطبيق (ليلي / نهاري)'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.phone_android_rounded, size: 17),
                      label: Text(AppStrings.tr('حسب الجهاز')),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_rounded, size: 17),
                      label: Text(AppStrings.tr('نهاري')),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_rounded, size: 17),
                      label: Text(AppStrings.tr('ليلي')),
                    ),
                  ],
                  selected: {mode},
                  onSelectionChanged: (s) {
                    if (s.isNotEmpty) {
                      ThemeController.instance.setMode(s.first);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
