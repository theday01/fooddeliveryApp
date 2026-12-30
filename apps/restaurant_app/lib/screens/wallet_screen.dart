import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';
import 'partner_shell.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final _amountCtrl = TextEditingController(text: '100');
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _selectedBank = AppConfig.moroccanBanks.first;
  Uint8List? _receiptBytes;
  String? _receiptName;
  bool _submitting = false;
  int _historyTab = 0;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _copyText(String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم نسخ $label')),
    );
  }

  Future<void> _openWhatsApp(PlatformSettings settings, String restName) async {
    final phone = settings.supportWhatsApp.replaceAll(RegExp(r'[^0-9]'), '');
    final msg =
        'السلام عليكم، أود تأكيد تحويل بنكي لتعبئة رصيد متجري "$restName" بمبلغ ${_amountCtrl.text.trim()} د.م عبر $_selectedBank.';
    await CallService.openWhatsApp(context, phone, message: msg);
  }

  Future<void> _pickReceipt() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'إرفاق وصل التحويل البنكي',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded,
                    color: AppTheme.primary),
                title: const Text('تصوير المستند بالكاميرا',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded,
                    color: AppTheme.info),
                title: const Text('الاختيار من المعرض (الغالوري)',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _receiptBytes = bytes;
      _receiptName = file.name;
    });
  }

  Future<void> _submitTopUp() async {
    if (!context.read<ConnectivityService>().ensureOnline(context)) return;
    final state = context.read<RestaurantState>();
    final minTopUp = state.platformSettings.minTopUpAmount;
    final raw = _amountCtrl.text.trim().replaceAll(',', '.');
    final amount = double.tryParse(raw);

    if (amount == null || amount < minTopUp) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'أقل مبلغ لتعبئة الرصيد هو ${AppConfig.formatPrice(minTopUp)}.',
          ),
        ),
      );
      return;
    }

    if (_receiptBytes == null || _receiptName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'إرفاق صورة وصل التحويل البنكي إجباري لإتمام الطلب (تصوير أو من المعرض).',
          ),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final receiptUrl = await state.uploadTopUpReceipt(
        _receiptBytes!,
        _receiptName!,
      );
      await state.submitTopUpRequest(
        bankName: _selectedBank,
        amount: amount,
        transferReference: _refCtrl.text.trim(),
        receiptUrl: receiptUrl,
        notes: _notesCtrl.text.trim(),
      );
      if (!mounted) return;
      _refCtrl.clear();
      _notesCtrl.clear();
      setState(() {
        _receiptBytes = null;
        _receiptName = null;
        _historyTab = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'تم إرسال طلب تعبئة الرصيد بنجاح، وسيتم مراجعته وإضافة المبلغ قريباً.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$y/$m/$d • $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();
    final settings = state.platformSettings;
    final rest = state.restaurant;
    final balance = state.walletBalance;
    final needsTopUp = state.needsTopUp;
    final minActive = settings.minActiveBalance;
    final minTopUp = settings.minTopUpAmount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الرصيد والتعبئة'),
        actions: [
          IconButton(
            onPressed: () => PartnerShell.showUsageGuide(context),
            icon: const Icon(Icons.help_outline_rounded),
            tooltip: 'دليل الاستخدام والرصيد',
          ),
          IconButton(
            onPressed: state.refreshWallet,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'تحديث الرصيد',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.loadPartnerData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Balance Hero Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: needsTopUp
                      ? const [Color(0xFFB91C1C), Color(0xFFDC2626)]
                      : const [AppTheme.primaryDark, AppTheme.primary],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: (needsTopUp ? AppTheme.accent : AppTheme.primary)
                        .withAlpha(65),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'رصيد متجرك الحالي',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(45),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          state.isInFreeTrial
                              ? 'فترة مجانية (${state.trialDaysLeft} يوم)'
                              : (needsTopUp ? 'موقوف مؤقتاً' : 'نشط للطلبات'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    AppConfig.formatPrice(balance),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'العمولة: ${settings.commissionPercent.toStringAsFixed(0)}% على الوجبات فقط (التوصيل كامل للسائق، أقل ثمن ${settings.minDeliveryFee.toStringAsFixed(0)} د.م) • تنبيه الرصيد عند ${AppConfig.formatPrice(minActive)}',
                    style: TextStyle(
                      color: Colors.white.withAlpha(230),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            // Low balance alert (<= 20 MAD)
            if (needsTopUp) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.softAccent(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.accent.withAlpha(95)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppTheme.accent,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.t('wallet_low_alert'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: AppTheme.accent,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'وصل رصيدك إلى ${AppConfig.formatPrice(minActive)} أو أقل! لن يمكنك قبول أي طلب جديد إذا كان رصيدك أقل من عمولته (${settings.commissionPercent.toStringAsFixed(0)}% من ثمن الوجبات). لا يزال بإمكانك إضافة وتعديل الوجبات بشكل طبيعي. أقل مبلغ للتعبئة هو ${AppConfig.formatPrice(minTopUp)}.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.5,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Coming soon notice for online payment gateways
            const SizedBox(height: 14),
            Card(
              color: AppTheme.softInfo(context),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.credit_card_rounded,
                      color: AppTheme.info,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Flexible(
                                child: Text(
                                  'الدفع الإلكتروني عبر بوابات الدفع',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color: AppTheme.info,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.info,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'قريباً',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'حالياً يتم شحن الرصيد يدوياً عبر التحويل البنكي للبنوك المغربية، وسيتوفر الدفع الإلكتروني عبر بوابات الدفع قريباً إن شاء الله.',
                            style: TextStyle(
                              fontSize: 12,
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

            // Moroccan Bank Transfer Instructions Card
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.account_balance_rounded,
                          color: AppTheme.primary,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'معلومات التحويل البنكي (المغرب)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _InfoCopyRow(
                      label: 'اسم صاحب الحساب',
                      value: settings.bankAccountHolder,
                      onCopy: () => _copyText(
                        settings.bankAccountHolder,
                        'اسم صاحب الحساب',
                      ),
                    ),
                    const SizedBox(height: 8),
                    _InfoCopyRow(
                      label: 'البنك',
                      value: settings.bankName,
                      onCopy: () => _copyText(settings.bankName, 'اسم البنك'),
                    ),
                    const SizedBox(height: 8),
                    _InfoCopyRow(
                      label: 'رقم الحساب',
                      value: settings.bankAccountNumber,
                      onCopy: () => _copyText(
                        settings.bankAccountNumber,
                        'رقم الحساب',
                      ),
                    ),
                    const SizedBox(height: 8),
                    _InfoCopyRow(
                      label: 'بيان التعريف البنكي (RIB)',
                      value: settings.bankRib,
                      onCopy: () => _copyText(settings.bankRib, 'رقم RIB'),
                    ),
                    const SizedBox(height: 8),
                    _InfoCopyRow(
                      label: 'IBAN',
                      value: settings.bankIban,
                      onCopy: () => _copyText(settings.bankIban, 'رمز IBAN'),
                    ),
                    const SizedBox(height: 8),
                    _InfoCopyRow(
                      label: 'رمز SWIFT',
                      value: settings.bankSwift,
                      onCopy: () => _copyText(settings.bankSwift, 'رمز SWIFT'),
                    ),
                    const SizedBox(height: 14),
                    // QR Code card for fast CIH / Moroccan bank transfer
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppTheme.borderColor(context),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.qr_code_2_rounded,
                                color: AppTheme.primary,
                                size: 20,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'امسح رمز QR للتحويل السريع',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.ink,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/bank_qr.png',
                              width: 210,
                              height: 210,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'بعد التحويل، أرفق الوصل بالأسفل أو أرسله عبر واتساب للتأكيد السريع.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.inkSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'يمكنك التحويل من جميع البنوك المغربية:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: AppConfig.moroccanBanks
                          .take(6)
                          .map(
                            (b) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.mutedSurface(context),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                b,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),

            // Submit Top-Up Request Form
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'إرسال طلب تعبئة الرصيد',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'بعد إتمام التحويل البنكي، أدخل البيانات وأرفق صورة الوصل ليتم تفعيل رصيدك.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _selectedBank,
                      decoration: const InputDecoration(
                        labelText: 'البنك الذي تم التحويل منه',
                        prefixIcon: Icon(Icons.account_balance_outlined),
                      ),
                      items: AppConfig.moroccanBanks
                          .map(
                            (b) => DropdownMenuItem(value: b, child: Text(b)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedBank = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _amountCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText:
                            'المبلغ (${AppConfig.currency}) - أقل مبلغ ${AppConfig.formatPrice(minTopUp)}',
                        prefixIcon: const Icon(Icons.payments_outlined),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [100, 200, 500, 1000]
                          .map(
                            (amt) => ChoiceChip(
                              label: Text('$amt د.م'),
                              selected: _amountCtrl.text.trim() == '$amt',
                              onSelected: (_) {
                                setState(() => _amountCtrl.text = '$amt');
                              },
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _refCtrl,
                      decoration: const InputDecoration(
                        labelText: 'رقم العملية أو المرجع (اختياري)',
                        prefixIcon: Icon(Icons.tag_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'ملاحظات إضافية (اختياري)',
                        prefixIcon: Icon(Icons.note_alt_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Receipt image picker
                    InkWell(
                      onTap: _pickReceipt,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.mutedSurface(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _receiptBytes != null
                                ? AppTheme.success
                                : AppTheme.borderColor(context),
                          ),
                        ),
                        child: _receiptBytes != null
                            ? Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.memory(
                                      _receiptBytes!,
                                      width: 58,
                                      height: 58,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'تم إرفاق صورة الوصل',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.success,
                                          ),
                                        ),
                                        Text(
                                          _receiptName ?? '',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary(
                                                context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => setState(() {
                                      _receiptBytes = null;
                                      _receiptName = null;
                                    }),
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                                ],
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.upload_file_rounded,
                                    color: AppTheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'إرفاق صورة وصل التحويل (إجباري — كاميرا أو معرض)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textPrimary(context),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _submitting ? null : _submitTopUp,
                      icon: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded),
                      label: Text(
                        _submitting
                            ? 'جاري إرسال الطلب...'
                            : 'إرسال طلب تعبئة الرصيد',
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _openWhatsApp(
                        settings,
                        rest?.name ?? 'مطعمي',
                      ),
                      icon: const Icon(
                        Icons.chat_rounded,
                        color: AppTheme.success,
                      ),
                      label: const Text(
                        'إرسال الوصل أو الاستفسار عبر واتساب',
                        style: TextStyle(color: AppTheme.success),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // History Section
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: Center(
                      child: Text(
                        'طلبات التعبئة (${state.topUpRequests.length})',
                      ),
                    ),
                    selected: _historyTab == 0,
                    onSelected: (_) => setState(() => _historyTab = 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: Center(
                      child: Text(
                        'سجل الرصيد (${state.walletTransactions.length})',
                      ),
                    ),
                    selected: _historyTab == 1,
                    onSelected: (_) => setState(() => _historyTab = 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (_historyTab == 0)
              if (state.topUpRequests.isEmpty)
                const EmptyStateView(
                  icon: Icons.receipt_long_outlined,
                  title: 'لا توجد طلبات تعبئة بعد',
                  subtitle: 'ستظهر طلبات التعبئة وحالة مراجعتها هنا.',
                )
              else
                ...state.topUpRequests.map((req) {
                  final Color statusColor;
                  final Color statusBg;
                  switch (req.status) {
                    case TopUpStatus.approved:
                      statusColor = AppTheme.success;
                      statusBg = AppTheme.softSuccess(context);
                      break;
                    case TopUpStatus.rejected:
                      statusColor = AppTheme.accent;
                      statusBg = AppTheme.softAccent(context);
                      break;
                    case TopUpStatus.pending:
                      statusColor = AppTheme.amber;
                      statusBg = AppTheme.softAmber(context);
                      break;
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    AppConfig.formatPrice(req.amount),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    req.status.arabicLabel,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              req.bankName +
                                  (req.transferReference.isNotEmpty
                                      ? ' • مرجع: ${req.transferReference}'
                                      : ''),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary(context),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (req.createdAt != null)
                              Text(
                                _formatDate(req.createdAt),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.textSecondary(context),
                                ),
                              ),
                            if (req.adminNote.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                'ملاحظة الإدارة: ${req.adminNote}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                })
            else if (state.walletTransactions.isEmpty)
              const EmptyStateView(
                icon: Icons.history_rounded,
                title: 'لا توجد حركات رصيد بعد',
                subtitle: 'ستظهر هنا جميع عمليات التعبئة وخصومات عمولة الطلبات.',
              )
            else
              ...state.walletTransactions.map(
                (tx) {
                  final hasOrderMeta = (tx.orderNumber ?? '').isNotEmpty ||
                      tx.orderSubtotal != null;
                  final rateLabel = tx.commissionRate != null
                      ? '${tx.commissionRate!.toStringAsFixed(0)}%'
                      : '${settings.commissionPercent.toStringAsFixed(0)}%';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: tx.isCredit
                                      ? AppTheme.softSuccess(context)
                                      : AppTheme.softAccent(context),
                                  child: Icon(
                                    tx.isCredit
                                        ? Icons.arrow_downward_rounded
                                        : Icons.arrow_upward_rounded,
                                    color: tx.isCredit
                                        ? AppTheme.success
                                        : AppTheme.accent,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tx.description.isNotEmpty
                                            ? tx.description
                                            : tx.type.arabicLabel,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_formatDate(tx.createdAt)} • الرصيد بعدها: ${AppConfig.formatPrice(tx.balanceAfter)}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color:
                                              AppTheme.textSecondary(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${tx.isCredit ? '+' : ''}${AppConfig.formatPrice(tx.amount)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14.5,
                                    color: tx.isCredit
                                        ? AppTheme.success
                                        : AppTheme.accent,
                                  ),
                                ),
                              ],
                            ),
                            if (!tx.isCredit && hasOrderMeta) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.mutedSurface(context),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Wrap(
                                  spacing: 12,
                                  runSpacing: 6,
                                  children: [
                                    if ((tx.orderNumber ?? '').isNotEmpty)
                                      Text(
                                        'رقم الطلب: ${tx.orderNumber}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    if (tx.orderSubtotal != null)
                                      Text(
                                        'ثمن الوجبات: ${AppConfig.formatPrice(tx.orderSubtotal!)}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    Text(
                                      'العمولة ($rateLabel): ${AppConfig.formatPrice(tx.amount.abs())}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _InfoCopyRow extends StatelessWidget {
  const _InfoCopyRow({
    required this.label,
    required this.value,
    required this.onCopy,
  });

  final String label;
  final String value;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.mutedSurface(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCopy,
            icon: const Icon(
              Icons.copy_rounded,
              size: 19,
              color: AppTheme.primary,
            ),
            tooltip: 'نسخ',
          ),
        ],
      ),
    );
  }
}
