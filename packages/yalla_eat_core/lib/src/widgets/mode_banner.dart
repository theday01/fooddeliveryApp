import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../services/locale_controller.dart';

class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({super.key, required this.isDemo});

  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    if (!isDemo) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      color: AppTheme.amber.withAlpha(38),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFFB45309)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              AppStrings.tr('الوضع التجريبي مفعل — اربط SUPABASE_URL و SUPABASE_ANON_KEY في GitHub Secrets للمزامنة الحية.'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
