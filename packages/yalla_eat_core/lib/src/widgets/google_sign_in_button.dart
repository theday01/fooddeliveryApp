import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Branded Google Sign-In placeholder button. When tapped, displays a clean
/// message explaining it activates after app purchase and customization.
class GoogleSignInPlaceholderButton extends StatelessWidget {
  const GoogleSignInPlaceholderButton({super.key});

  void _showNotice(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.softPrimary(context),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.lock_clock_rounded,
            color: AppTheme.primary,
            size: 32,
          ),
        ),
        title: const Text('تسجيل الدخول عبر Google'),
        content: const Text(
          'هذا الزر سيعمل بعد شرائك للتطبيق وتعديل الخصائص عليه.',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w600, height: 1.5),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.textPrimary(context),
        backgroundColor: AppTheme.cardColor(context),
        side: BorderSide(color: AppTheme.borderColor(context), width: 1.2),
        minimumSize: const Size(double.infinity, 50),
      ),
      onPressed: () => _showNotice(context),
      icon: Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.mutedSurface(context),
          shape: BoxShape.circle,
        ),
        child: const Text(
          'G',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: Color(0xFFEA4335),
          ),
        ),
      ),
      label: const Text(
        'المتابعة باستخدام Google',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}
