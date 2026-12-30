import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'locale_controller.dart';

class CallService {
  CallService._();

  /// Opens the native Android phone dialer directly (no chat feature).
  static Future<void> callPhone(BuildContext context, String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.tr('رقم الهاتف غير متوفر حالياً'))),
      );
      return;
    }

    final uri = Uri(scheme: 'tel', path: cleaned);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.tr('تعذر فتح الاتصال. الرقم: {0}', [cleaned]))),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.tr('تعذر فتح الاتصال. الرقم: {0}', [cleaned]))),
        );
      }
    }
  }

  /// Opens WhatsApp chat with an optional pre-filled message.
  static Future<void> openWhatsApp(
    BuildContext context,
    String phone, {
    String message = '',
  }) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.tr('رقم واتساب غير متوفر حالياً'))),
      );
      return;
    }
    final query = message.isNotEmpty
        ? '?text=${Uri.encodeComponent(message)}'
        : '';
    final uri = Uri.parse('https://wa.me/$digits$query');
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.tr('تعذر فتح واتساب. الرقم: +{0}', [digits]))),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.tr('تعذر فتح واتساب. الرقم: +{0}', [digits]))),
        );
      }
    }
  }
}
