import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class CallService {
  CallService._();

  /// Opens the native Android phone dialer directly (no chat feature).
  static Future<void> callPhone(BuildContext context, String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رقم الهاتف غير متوفر حالياً')),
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
          SnackBar(content: Text('تعذر فتح الاتصال. الرقم: $cleaned')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر فتح الاتصال. الرقم: $cleaned')),
        );
      }
    }
  }
}
