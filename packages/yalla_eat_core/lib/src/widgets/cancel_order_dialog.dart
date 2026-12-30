import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/user_profile.dart';
import '../services/locale_controller.dart';

/// Shows a clean modal dialog asking the user to pick or type a cancellation
/// reason before cancelling an order. Returns the chosen reason string, or null
/// if the user dismissed the dialog.
class CancelOrderDialog extends StatefulWidget {
  const CancelOrderDialog({
    super.key,
    required this.role,
    this.warningText,
  });

  final UserRole role;
  final String? warningText;

  static Future<String?> show(
    BuildContext context, {
    required UserRole role,
    String? warningText,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CancelOrderDialog(
        role: role,
        warningText: warningText,
      ),
    );
  }

  @override
  State<CancelOrderDialog> createState() => _CancelOrderDialogState();
}

class _CancelOrderDialogState extends State<CancelOrderDialog> {
  final _customCtrl = TextEditingController();
  String? _selected;
  String get _otherLabel => AppStrings.tr('سبب آخر (سأكتبه بالأسفل)');

  List<String> get _reasons {
    switch (widget.role) {
      case UserRole.restaurant:
        return [
          AppStrings.tr('الوجبة غير متوفرة حالياً'),
          AppStrings.tr('ضغط كبير في المطبخ'),
          AppStrings.tr('المطعم أوشك على الإغلاق'),
          AppStrings.tr('تعذر التواصل مع الزبون'),
          AppStrings.tr('عطل تقني أو ظرف طارئ'),
          _otherLabel,
        ];
      case UserRole.driver:
        return [
          AppStrings.tr('المطعم تأخر كثيراً في التحضير'),
          AppStrings.tr('تعذر الوصول إلى عنوان الزبون'),
          AppStrings.tr('الزبون لا يجيب على الهاتف'),
          AppStrings.tr('عطل في وسيلة التوصيل'),
          AppStrings.tr('المسافة بعيدة جداً'),
          _otherLabel,
        ];
      case UserRole.customer:
        return [
          AppStrings.tr('غيّرت رأيي'),
          AppStrings.tr('الطلب استغرق وقتاً طويلاً'),
          AppStrings.tr('أخطأت في العنوان أو الوجبة'),
          AppStrings.tr('أريد تعديل الطلب وإعادة إرساله'),
          _otherLabel,
        ];
    }
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  void _confirm() {
    String reason = '';
    if (_selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.tr('يرجى اختيار سبب الإلغاء أولاً.'))),
      );
      return;
    }
    if (_selected == _otherLabel) {
      reason = _customCtrl.text.trim();
      if (reason.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.tr('يرجى كتابة سبب الإلغاء.'))),
        );
        return;
      }
    } else {
      reason = _selected!;
      final extra = _customCtrl.text.trim();
      if (extra.isNotEmpty) {
        reason = '$reason — $extra';
      }
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(Icons.cancel_outlined, color: AppTheme.accent),
          SizedBox(width: 8),
          Text(
            AppStrings.tr('سبب إلغاء الطلب'),
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.warningText != null &&
                widget.warningText!.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppTheme.softAccent(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.accent.withAlpha(90)),
                ),
                child: Text(
                  widget.warningText!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accent,
                  ),
                ),
              ),
            ],
            ..._reasons.map(
              (r) => RadioListTile<String>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: r,
                groupValue: _selected,
                activeColor: AppTheme.accent,
                title: Text(
                  r,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onChanged: (v) => setState(() => _selected = v),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _customCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: _selected == _otherLabel
                    ? AppStrings.tr('اكتب سبب الإلغاء (إجباري)')
                    : AppStrings.tr('تفاصيل إضافية (اختياري)'),
                prefixIcon: const Icon(Icons.edit_note_rounded),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(AppStrings.tr('تراجع')),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accent),
          onPressed: _confirm,
          child: Text(AppStrings.tr('تأكيد الإلغاء')),
        ),
      ],
    );
  }
}
