import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../services/connectivity_service.dart';
import '../services/error_translator.dart';
import '../services/service_locator.dart';
import 'offline_banner.dart';
import '../services/locale_controller.dart';

/// Full-featured reporting page allowing users to report ANYTHING in the app
/// (bugs, orders, drivers, restaurants, incorrect data, suggestions, or other)
/// directly to the developer's database table (`public.reports`).
class ReportIssueScreen extends StatefulWidget {
  const ReportIssueScreen({
    super.key,
    this.initialPhone = '',
  });

  final String initialPhone;

  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectCtrl = TextEditingController();
  final _detailsCtrl = TextEditingController();
  late final TextEditingController _phoneCtrl;
  String _category = AppStrings.tr('مشكلة تقنية في التطبيق');
  bool _submitting = false;

  static const List<({String label, IconData icon})> _categories = [
    (label: AppStrings.tr('مشكلة تقنية في التطبيق'), icon: Icons.bug_report_outlined),
    (label: AppStrings.tr('مشكلة في طلبية أو توصيل'), icon: Icons.delivery_dining_outlined),
    (label: AppStrings.tr('مشكلة في مطعم أو وجبة'), icon: Icons.restaurant_outlined),
    (label: AppStrings.tr('بيانات أو موقع غير صحيح'), icon: Icons.wrong_location_outlined),
    (label: AppStrings.tr('تقييم أو تعليق غير لائق'), icon: Icons.flag_outlined),
    (label: AppStrings.tr('اقتراح لتحسين التطبيق'), icon: Icons.lightbulb_outline_rounded),
    (label: AppStrings.tr('أمر آخر'), icon: Icons.more_horiz_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _phoneCtrl = TextEditingController(text: widget.initialPhone);
  }

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _detailsCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final connectivity = ServiceLocator.connectivity;
    if (!connectivity.ensureOnline(
      context,
      message: AppStrings.tr('لا يوجد اتصال بالإنترنت. يرجى الاتصال لإرسال البلاغ.'),
    )) {
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    try {
      await ServiceLocator.backend.submitReport(
        category: _category,
        subject: _subjectCtrl.text.trim(),
        description: _detailsCtrl.text.trim(),
        contactPhone: _phoneCtrl.text.trim(),
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(
            Icons.check_circle_rounded,
            color: AppTheme.success,
            size: 48,
          ),
          title: Text(AppStrings.tr('تم إرسال بلاغك بنجاح')),
          content: Text(
            AppStrings.tr('شكراً لك على مساهمتك في تحسين التطبيق. تم حفظ بلاغك وملاحظاتك وسيتولى المطور مراجعتها في أقرب وقت.'),
            textAlign: TextAlign.center,
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppStrings.tr('حسناً')),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ConnectivityService connectivity = ServiceLocator.connectivity;

    return ListenableBuilder(
      listenable: connectivity,
      builder: (context, _) {
        final isOffline = !connectivity.isOnline;
        return Scaffold(
          appBar: AppBar(title: Text(AppStrings.tr('إبلاغ عن مشكلة أو ملاحظة'))),
          body: Column(
            children: [
              OfflineBanner(isOffline: isOffline),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.softPrimary(context),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.support_agent_rounded,
                                  color: AppTheme.primary, size: 28),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  AppStrings.tr('يمكنك الإبلاغ عن أي شيء داخل التطبيق بدون استثناء — خطأ، شكوى، ملاحظة، أو اقتراح. تصل رسالتك مباشرة إلى المطور.'),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          AppStrings.tr('اختر نوع البلاغ'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _categories.map((cat) {
                            final selected = _category == cat.label;
                            return ChoiceChip(
                              selected: selected,
                              onSelected: (_) =>
                                  setState(() => _category = cat.label),
                              avatar: Icon(
                                cat.icon,
                                size: 17,
                                color: selected
                                    ? AppTheme.primary
                                    : AppTheme.textSecondary(context),
                              ),
                              label: Text(cat.label),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _subjectCtrl,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('عنوان مختصر للبلاغ (اختياري)'),
                            prefixIcon: Icon(Icons.title_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _detailsCtrl,
                          maxLines: 5,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('اشرح المشكلة أو ملاحظتك بالتفصيل'),
                            hintText:
                                AppStrings.tr('اكتب كل التفاصيل التي تساعدنا على الفهم والحل بسرعة...'),
                            alignLabelWithHint: true,
                            prefixIcon: Padding(
                              padding: EdgeInsets.only(bottom: 72),
                              child: Icon(Icons.edit_note_rounded),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().length < 5) {
                              return AppStrings.tr('يرجى كتابة وصف واضح للبلاغ (5 أحرف على الأقل)');
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('رقم هاتف للتواصل معك (اختياري)'),
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                        const SizedBox(height: 22),
                        ElevatedButton.icon(
                          onPressed: _submitting ? null : _submit,
                          icon: _submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.3,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                          label: Text(
                            _submitting
                                ? AppStrings.tr('جاري إرسال البلاغ...')
                                : AppStrings.tr('إرسال البلاغ الآن'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
