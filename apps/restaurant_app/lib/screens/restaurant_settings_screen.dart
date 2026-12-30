import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';
import 'auth_screen.dart';
import 'partner_order_history_screen.dart';
import 'partner_referral_screen.dart';

class RestaurantSettingsScreen extends StatefulWidget {
  const RestaurantSettingsScreen({super.key});

  @override
  State<RestaurantSettingsScreen> createState() =>
      _RestaurantSettingsScreenState();
}

class _RestaurantSettingsScreenState extends State<RestaurantSettingsScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _feeCtrl = TextEditingController();
  final _prepCtrl = TextEditingController();
  final _keywordsCtrl = TextEditingController();
  String _businessType = AppConfig.businessTypes.first;
  LatLng _location = const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
  String? _imageUrl;
  String? _coverUrl;
  Uint8List? _pickedLogoBytes;
  String? _pickedLogoName;
  Uint8List? _pickedCoverBytes;
  String? _pickedCoverName;
  bool _saving = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final r = context.read<RestaurantState>().restaurant;
      if (r != null) {
        _nameCtrl.text = r.name;
        _descCtrl.text = r.description;
        _phoneCtrl.text = r.phone;
        _addressCtrl.text = r.address;
        _feeCtrl.text = r.deliveryFee.toString();
        _prepCtrl.text = r.avgPrepMinutes.toString();
        _keywordsCtrl.text = r.searchKeywords.join(AppStrings.tr('، '));
        _businessType = AppConfig.businessTypes.contains(r.businessType)
            ? r.businessType
            : AppConfig.businessTypes.first;
        _location = LatLng(r.latitude, r.longitude);
        _imageUrl = r.imageUrl;
        _coverUrl = r.coverUrl;
        _initialized = true;
      }
    }
  }

  Future<void> _pickRestaurantPhoto({required bool isCover}) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: isCover ? 1600 : 900,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      if (isCover) {
        _pickedCoverBytes = bytes;
        _pickedCoverName = file.name;
      } else {
        _pickedLogoBytes = bytes;
        _pickedLogoName = file.name;
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _feeCtrl.dispose();
    _prepCtrl.dispose();
    _keywordsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!context.read<ConnectivityService>().ensureOnline(context)) return;
    final state = context.read<RestaurantState>();
    final existing = state.restaurant;
    final ownerId = state.user?.id ?? '';
    if (ownerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.tr('يرجى تسجيل الدخول أولاً.'))),
      );
      return;
    }
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.tr('يرجى إدخال اسم المطعم.'))),
      );
      return;
    }
    final minFee = state.platformSettings.minDeliveryFee;
    final parsedFee =
        double.tryParse(_feeCtrl.text.trim().replaceAll(',', '.'));
    if (parsedFee != null && parsedFee < minFee) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr('أقل ثمن للتوصيل هو {0} ويذهب بالكامل لعامل التوصيل دون أي نقصان.', [AppConfig.formatPrice(minFee)]),
          ),
        ),
      );
      setState(() => _feeCtrl.text = minFee.toStringAsFixed(0));
      return;
    }
    final r = existing ??
        Restaurant(
          id: '',
          ownerId: ownerId,
          name: _nameCtrl.text.trim(),
          businessType: _businessType,
          description: _descCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          address: _addressCtrl.text.trim().isNotEmpty
              ? _addressCtrl.text.trim()
              : AppConfig.defaultCityName,
          latitude: _location.latitude,
          longitude: _location.longitude,
        );
    setState(() => _saving = true);
    try {
      final keywords = _keywordsCtrl.text
          .split(RegExp(AppStrings.tr('[,،]')))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      String? nextLogo = _imageUrl;
      String? nextCover = _coverUrl;
      if (_pickedLogoBytes != null) {
        nextLogo = await state.uploadMealImage(
          _pickedLogoBytes!,
          'store_logo_${_pickedLogoName ?? 'logo.jpg'}',
        );
      }
      if (_pickedCoverBytes != null) {
        nextCover = await state.uploadMealImage(
          _pickedCoverBytes!,
          'store_cover_${_pickedCoverName ?? 'cover.jpg'}',
        );
      }

      await state.saveRestaurant(
        r.copyWith(
          name: _nameCtrl.text.trim(),
          businessType: _businessType,
          description: _descCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          searchKeywords: keywords,
          imageUrl: nextLogo,
          coverUrl: nextCover ?? nextLogo,
          deliveryFee: (parsedFee ?? r.deliveryFee) < minFee
              ? minFee
              : (parsedFee ?? r.deliveryFee),
          avgPrepMinutes:
              int.tryParse(_prepCtrl.text.trim()) ?? r.avgPrepMinutes,
          latitude: _location.latitude,
          longitude: _location.longitude,
        ),
      );
      _imageUrl = nextLogo;
      _coverUrl = nextCover ?? nextLogo;
      _pickedLogoBytes = null;
      _pickedCoverBytes = null;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.tr('تم حفظ بيانات المطعم بنجاح'))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();
    final r = state.restaurant;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(title: Text(AppStrings.t('partner_settings_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (r != null)
            Card(
              color: r.isOpen
                  ? AppTheme.softSuccess(context)
                  : AppTheme.mutedSurface(context),
              child: SwitchListTile(
                value: r.isOpen,
                onChanged: state.toggleOpen,
                secondary: Icon(
                  r.isOpen
                      ? Icons.storefront_rounded
                      : Icons.lock_clock_rounded,
                  color: r.isOpen
                      ? AppTheme.success
                      : AppTheme.textSecondary(context),
                ),
                title: Text(
                  r.isOpen ? AppStrings.tr('المطعم مفتوح للطلبات') : AppStrings.tr('المطعم مغلق مؤقتاً'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: RatingPill(rating: r.ratingAvg, count: r.ratingCount),
              ),
            ),
          const SizedBox(height: 12),

          // Theme Mode Setting (Light / Dark / System)
          const ThemeModeSettingsCard(),
          const SizedBox(height: 12),

          // App Language (Arabic / Darija / French)
          const LanguageSettingsCard(),
          const SizedBox(height: 14),

          // Restaurant Photos (Store Logo + Cover Banner)
          Text(
            AppStrings.tr('صور المتجر (تظهر للزبناء بوضوح)'),
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => _pickRestaurantPhoto(isCover: true),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 148,
              decoration: BoxDecoration(
                color: AppTheme.softPrimary(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.borderColor(context)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_pickedCoverBytes != null)
                    Image.memory(_pickedCoverBytes!, fit: BoxFit.cover)
                  else if ((_coverUrl ?? '').trim().isNotEmpty)
                    NetworkMealImage(
                      imageUrl: _coverUrl,
                      borderRadius: 0,
                      fallbackIcon: Icons.storefront_rounded,
                    )
                  else
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_rounded,
                            size: 36, color: AppTheme.primary),
                        SizedBox(height: 6),
                        Text(
                          AppStrings.tr('اضغط لإضافة صورة غلاف للمتجر'),
                          style: TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(165),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.camera_alt_rounded,
                              size: 14, color: Colors.white),
                          SizedBox(width: 5),
                          Text(
                            AppStrings.tr('تغيير الغلاف'),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              onTap: () => _pickRestaurantPhoto(isCover: false),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: _pickedLogoBytes != null
                      ? Image.memory(_pickedLogoBytes!, fit: BoxFit.cover)
                      : NetworkMealImage(
                          imageUrl: _imageUrl,
                          width: 52,
                          height: 52,
                          borderRadius: 12,
                          fallbackIcon: Icons.storefront_rounded,
                        ),
                ),
              ),
              title: Text(
                AppStrings.tr('صورة / شعار المطعم الرئيسية'),
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(AppStrings.tr('اضغط لاختيار صورة واضحة من الهاتف')),
              trailing: const Icon(Icons.upload_rounded,
                  color: AppTheme.primary),
            ),
          ),
          const SizedBox(height: 14),

          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: AppStrings.tr('اسم المحل / المطعم'),
              prefixIcon: Icon(Icons.storefront_outlined),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _businessType,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: AppStrings.tr('نوع المحل / النشاط'),
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: AppConfig.businessTypes
                .map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Text(AppStrings.tr(t)),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _businessType = v);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: AppStrings.tr('نبذة عن المطعم'),
              prefixIcon: Icon(Icons.description_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _keywordsCtrl,
            decoration: InputDecoration(
              labelText: AppStrings.tr('كلمات البحث للمطعم (بكل اللغات واللهجات)'),
              hintText: AppStrings.tr('مثال: مشاوي، grill، بيتزا، pizza، المعاريف'),
              prefixIcon: Icon(Icons.translate_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: AppStrings.tr('هاتف المطعم للاتصال المباشر'),
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressCtrl,
            decoration: InputDecoration(
              labelText: AppStrings.tr('العنوان'),
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _feeCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText:
                        AppStrings.tr('ثمن التوصيل (أقل: {0} د.م)', [state.platformSettings.minDeliveryFee.toStringAsFixed(0)]),
                    helperText: AppStrings.tr('يذهب 100% لعامل التوصيل'),
                    helperMaxLines: 2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _prepCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: AppStrings.tr('متوسط التحضير (د)'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            AppStrings.tr('موقع المطعم على الخريطة الذكية'),
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SmartMapPicker(
            initialPoint: _location,
            initialAddress: _addressCtrl.text,
            mapHeight: 220,
            onChanged: (place) {
              setState(() {
                _location = place.point;
                _addressCtrl.text = place.address;
              });
            },
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_rounded),
            label: Text(_saving ? AppStrings.tr('جاري الحفظ...') : AppStrings.tr('حفظ الإعدادات')),
          ),
          const SizedBox(height: 22),
          Text(
            AppStrings.tr('التقييمات الموثقة للزبناء'),
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          if (state.reviews.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.star_outline_rounded,
                        color: AppTheme.textSecondary(context)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AppStrings.tr('لا توجد تقييمات حقيقية بعد. تظهر التقييمات فقط بعد إتمام وتسليم الطلبات.'),
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...state.reviews.map(
              (rev) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  rev.reviewerName ?? AppStrings.tr('زبون'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                if (rev.isVerified) ...[
                                  const SizedBox(width: 6),
                                  const Icon(Icons.verified_rounded,
                                      size: 14, color: AppTheme.success),
                                ],
                              ],
                            ),
                            RatingPill(rating: rev.rating.toDouble()),
                          ],
                        ),
                        if (rev.comment.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(rev.comment),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          if (state.user != null)
            Builder(
              builder: (context) {
                final refCode = state.user!.referralCode.isNotEmpty
                    ? state.user!.referralCode
                    : 'YE-${state.user!.id.replaceAll('-', '').substring(0, 6).toUpperCase()}';
                return Card(
                  color: AppTheme.softSuccess(context),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PartnerReferralScreen(),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.card_giftcard_rounded,
                                  color: AppTheme.success),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  AppStrings.t('partner_referral_title'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () async {
                                  await Clipboard.setData(
                                      ClipboardData(text: refCode));
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${AppStrings.t('copied')}: $refCode',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 17),
                                label: Text(AppStrings.t('copy')),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            '${AppStrings.pick(ar: 'رمزك', darija: 'الكود ديالك', fr: 'Code')}: ${refCode}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.success,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppStrings.pick(
                              ar: 'اضغط لفتح صفحة الدعوات الكاملة • مكافأة ${AppConfig.formatPrice(state.platformSettings.referralRewardAmount)} بعد أول مبيعة موثّقة.',
                              darija: 'برك باش تفتح صفحة الدعوات • كتربح ${AppConfig.formatPrice(state.platformSettings.referralRewardAmount)} من بعد أول بيعة.',
                              fr: 'Ouvrir l’espace parrainage • ${AppConfig.formatPrice(state.platformSettings.referralRewardAmount)} après 1re vente vérifiée.',
                            ),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(Icons.gavel_rounded, color: AppTheme.primary),
              title: Text(
                AppStrings.pick(
                  ar: 'القوانين والشروط',
                  darija: 'القوانين والشروط',
                  fr: 'Conditions & Règles',
                ),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                AppStrings.pick(
                  ar: 'سياسة استرجاع الرصيد (والمدة)، العمولة، والإلغاءات',
                  darija: 'واش الصولد كيترجع وفشحال دالوقت، العمولة، والإلغاءات',
                  fr: 'Remboursement du solde, commission et annulations',
                ),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TermsAndRulesScreen(
                    role: UserRole.restaurant,
                    commissionPercent:
                        state.platformSettings.commissionPercent,
                    minDeliveryFee: state.platformSettings.minDeliveryFee,
                    lowBalanceAlert: state.platformSettings.minActiveBalance,
                    minTopUpAmount: state.platformSettings.minTopUpAmount,
                    maxCancellations:
                        state.platformSettings.maxRestaurantCancellations,
                    supportWhatsApp: state.platformSettings.supportWhatsApp,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.history_rounded, color: AppTheme.info),
              title: Text(
                AppStrings.tr('سجل الطلبات المرجعي'),
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                AppStrings.tr('عرض كل الطلبات السابقة والملغاة والاعتراضات كمرجع كامل'),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const PartnerOrderHistoryScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppTheme.accent.withAlpha(AppTheme.isDark(context) ? 35 : 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: AppTheme.accent.withAlpha(90)),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withAlpha(32),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.flag_rounded, color: AppTheme.accent),
              ),
              title: Text(
                AppStrings.tr('إبلاغ'),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.accent,
                ),
              ),
              subtitle: Text(
                AppStrings.tr('بلّغ عن أي مشكلة أو ملاحظة مباشرة للمطور'),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: AppTheme.accent),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ReportIssueScreen(
                      initialPhone: r?.phone ?? '',
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: AppTheme.primary),
                      SizedBox(width: 8),
                      Text(
                        AppStrings.tr('عن التطبيق'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppConfig.partnerAppRole,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary(context),
                      height: 1.5,
                    ),
                  ),
                  const Divider(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppStrings.tr('الإصدار'), style: TextStyle(fontSize: 13)),
                      Text('v${AppConfig.appVersion}',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppStrings.tr('المطور الرئيسي'), style: TextStyle(fontSize: 13)),
                      Text(AppConfig.developerName,
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.accent,
              side: const BorderSide(color: AppTheme.accent),
            ),
            onPressed: () async {
              await state.signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const PartnerAuthScreen()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout_rounded),
            label: Text(AppStrings.tr('تسجيل الخروج')),
          ),
          const SizedBox(height: 20),
        ],
      ),
    ),
        if (_saving)
          Positioned.fill(
            child: Container(
              color: Colors.black.withAlpha(140),
              child: Center(
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 36),
                  child: Padding(
                    padding: const EdgeInsets.all(26),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppTheme.softPrimary(context),
                            shape: BoxShape.circle,
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(14),
                            child: CircularProgressIndicator(
                              strokeWidth: 3.2,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          AppStrings.tr('جاري حفظ بيانات وصور المتجر...'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppStrings.tr('يرجى الانتظار لحظات حتى يكتمل الرفع بنجاح.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
