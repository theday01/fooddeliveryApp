import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';
import 'auth_screen.dart';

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
  LatLng _location = const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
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
        _keywordsCtrl.text = r.searchKeywords.join('، ');
        _location = LatLng(r.latitude, r.longitude);
        _initialized = true;
      }
    }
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
    final r = state.restaurant;
    if (r == null) return;
    setState(() => _saving = true);
    try {
      final keywords = _keywordsCtrl.text
          .split(RegExp(r'[,،]'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      await state.saveRestaurant(
        r.copyWith(
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          searchKeywords: keywords,
          deliveryFee: double.tryParse(_feeCtrl.text.trim()) ?? r.deliveryFee,
          avgPrepMinutes:
              int.tryParse(_prepCtrl.text.trim()) ?? r.avgPrepMinutes,
          latitude: _location.latitude,
          longitude: _location.longitude,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ بيانات المطعم بنجاح')),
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

    return Scaffold(
      appBar: AppBar(title: const Text('إعدادات المطعم والتقييمات')),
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
                  r.isOpen ? 'المطعم مفتوح للطلبات' : 'المطعم مغلق مؤقتاً',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: RatingPill(rating: r.ratingAvg, count: r.ratingCount),
              ),
            ),
          const SizedBox(height: 12),

          // Theme Mode Setting (Light / Dark / System)
          const ThemeModeSettingsCard(),
          const SizedBox(height: 14),

          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'اسم المطعم',
              prefixIcon: Icon(Icons.storefront_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'نبذة عن المطعم',
              prefixIcon: Icon(Icons.description_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _keywordsCtrl,
            decoration: const InputDecoration(
              labelText: 'كلمات البحث للمطعم (بكل اللغات واللهجات)',
              hintText: 'مثال: مشاوي، grill، بيتزا، pizza، المعاريف',
              prefixIcon: Icon(Icons.translate_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'هاتف المطعم للاتصال المباشر',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressCtrl,
            decoration: const InputDecoration(
              labelText: 'العنوان',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _feeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'رسوم التوصيل (د.م)',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _prepCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'متوسط التحضير (د)',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'موقع المطعم على الخريطة الذكية',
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
            label: Text(_saving ? 'جاري الحفظ...' : 'حفظ الإعدادات'),
          ),
          const SizedBox(height: 22),
          const Text(
            'التقييمات الموثقة للزبناء',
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
                        'لا توجد تقييمات حقيقية بعد. تظهر التقييمات فقط بعد إتمام وتسليم الطلبات.',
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
                                  rev.reviewerName ?? 'زبون',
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
              title: const Text(
                'إبلاغ',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.accent,
                ),
              ),
              subtitle: const Text(
                'بلّغ عن أي مشكلة أو ملاحظة مباشرة للمطور',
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
                  const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: AppTheme.primary),
                      SizedBox(width: 8),
                      Text(
                        'عن التطبيق',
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
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('الإصدار', style: TextStyle(fontSize: 13)),
                      Text('v${AppConfig.appVersion}',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('المطور الرئيسي', style: TextStyle(fontSize: 13)),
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
            label: const Text('تسجيل الخروج'),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
