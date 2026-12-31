import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';
import 'partner_shell.dart';

class PartnerAuthScreen extends StatefulWidget {
  const PartnerAuthScreen({super.key, this.startWithSignUp = false});

  /// When true the screen opens directly on the restaurant sign-up form.
  /// Used right after the first-run onboarding (language → location → theme).
  final bool startWithSignUp;

  @override
  State<PartnerAuthScreen> createState() => _PartnerAuthScreenState();
}

class _PartnerAuthScreenState extends State<PartnerAuthScreen> {
  static const String _appKey = 'partner';

  bool _isSignUp = false;
  bool _rememberAccount = true;
  bool _obscure = true;
  String? _errorMessage;
  List<SavedAccount> _savedAccounts = [];
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _restNameCtrl = TextEditingController();
  final _restAddressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _referralCtrl = TextEditingController();
  String _businessType = AppConfig.businessTypes.first;
  LatLng _restaurantPoint =
      const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.startWithSignUp;
    _loadSavedAccounts();
    _loadOnboardingLocation();
  }

  Future<void> _loadOnboardingLocation() async {
    final saved = await OnboardingPrefs.pendingLocation();
    if (!mounted || saved == null) return;
    setState(() {
      _restaurantPoint = LatLng(saved.lat, saved.lng);
      if (_restAddressCtrl.text.trim().isEmpty &&
          saved.address.trim().isNotEmpty) {
        _restAddressCtrl.text = saved.address;
      }
    });
  }

  Future<void> _loadSavedAccounts() async {
    final list = await SavedAccountsService.load(appKey: _appKey);
    if (!mounted) return;
    setState(() {
      _savedAccounts = list;
      if (!_isSignUp &&
          list.isNotEmpty &&
          _emailCtrl.text.trim().isEmpty &&
          _passwordCtrl.text.isEmpty) {
        final recent = list.first;
        _emailCtrl.text = recent.identifier;
        if (recent.hasPassword) {
          _passwordCtrl.text = recent.password!;
        }
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _restNameCtrl.dispose();
    _restAddressCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _referralCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<RestaurantState>();
    if (!context.read<ConnectivityService>().ensureOnline(context)) return;

    final identifier = _emailCtrl.text.trim().isNotEmpty
        ? _emailCtrl.text.trim()
        : _phoneCtrl.text.trim();

    try {
      if (_isSignUp) {
        await state.signUp(
          fullName: _nameCtrl.text,
          phone: _phoneCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          restaurantName: _restNameCtrl.text,
          restaurantAddress: _restAddressCtrl.text.trim().isNotEmpty
              ? _restAddressCtrl.text.trim()
              : AppConfig.defaultCityName,
          businessType: _businessType,
          referralCode: _referralCtrl.text.trim(),
          restaurantLat: _restaurantPoint.latitude,
          restaurantLng: _restaurantPoint.longitude,
        );
      } else {
        await state.signIn(
          identifier: identifier,
          password: _passwordCtrl.text,
        );
      }
      if (_rememberAccount && state.user != null) {
        await SavedAccountsService.save(
          appKey: _appKey,
          identifier: identifier,
          displayName: state.restaurant?.name ?? state.user!.fullName,
          role: UserRole.restaurant,
          password: _passwordCtrl.text,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PartnerShell()),
      );
    } catch (e) {
      if (!mounted) return;
      final friendly = ErrorTranslator.toArabic(e);
      setState(() => _errorMessage = friendly);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendly)),
      );
    }
  }

  Future<void> _quickDemo() async {
    await context.read<RestaurantState>().signIn(
          identifier: 'owner@yallaeat.ma',
          password: 'demo',
        );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const PartnerShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            DemoModeBanner(isDemo: state.isDemoMode),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),
                      Center(
                        child: BrandLogo(
                          size: 58,
                          showSubtitle: true,
                          isPartner: true,
                          subtitle: AppConfig.partnerSubtitle,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _isSignUp
                            ? AppStrings.tr('تسجيل مطعم جديد')
                            : AppStrings.tr('بوابة إدارة المطاعم'),
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isSignUp
                            ? AppStrings.tr('أدخل بيانات مطعمك وحدد موقعه بدقة ليصل الزبناء والسائقون بسهولة.')
                            : AppStrings.tr('سجّل الدخول لمتابعة طلباتك وإدارة قائمة الوجبات.'),
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),

                      if (!_isSignUp && _savedAccounts.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          AppStrings.tr('حساباتك المحفوظة'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ..._savedAccounts.map(
                          (acc) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Card(
                              child: ListTile(
                                dense: true,
                                onTap: () => setState(() {
                                  _isSignUp = false;
                                  _errorMessage = null;
                                  _emailCtrl.text = acc.identifier;
                                  _passwordCtrl.text = acc.password ?? '';
                                }),
                                leading: CircleAvatar(
                                  radius: 18,
                                  backgroundColor:
                                      AppTheme.softPrimary(context),
                                  child: const Icon(
                                    Icons.storefront_rounded,
                                    size: 18,
                                    color: AppTheme.primary,
                                  ),
                                ),
                                title: Text(
                                  acc.displayName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5),
                                ),
                                subtitle: Text(
                                  '${acc.identifier}${acc.hasPassword ? AppStrings.tr(' • كلمة المرور محفوظة') : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                trailing: IconButton(
                                  onPressed: () async {
                                    await SavedAccountsService.remove(
                                      appKey: _appKey,
                                      identifier: acc.identifier,
                                    );
                                    await _loadSavedAccounts();
                                  },
                                  icon: const Icon(Icons.close_rounded,
                                      size: 18),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],

                      if (_errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.accent.withAlpha(24),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.accent.withAlpha(110),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded,
                                  color: AppTheme.accent, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    color: AppTheme.accent,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      if (_isSignUp) ...[
                        TextFormField(
                          controller: _restNameCtrl,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('اسم المحل / المطعم'),
                            prefixIcon: Icon(Icons.storefront_rounded),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? AppStrings.tr('يرجى إدخال اسم المطعم')
                              : null,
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
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('اسم المدير / المالك'),
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? AppStrings.tr('يرجى إدخال الاسم')
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('هاتف المطعم'),
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().length < 8)
                              ? AppStrings.tr('يرجى إدخال رقم هاتف صحيح')
                              : null,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          AppStrings.tr('عنوان المطعم وموقعه على الخريطة'),
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.tr('اكتب العنوان يدوياً أو حدد موقع المطعم بدقة على الخريطة / عبر GPS.'),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _restAddressCtrl,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('عنوان المطعم (كتابة)'),
                            hintText: AppStrings.tr('مثال: شارع أنفا، المعاريف، الدار البيضاء'),
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? AppStrings.tr('يرجى إدخال عنوان المطعم')
                              : null,
                        ),
                        const SizedBox(height: 10),
                        SmartMapPicker(
                          initialPoint: _restaurantPoint,
                          initialAddress: _restAddressCtrl.text,
                          mapHeight: 220,
                          onChanged: (place) {
                            setState(() {
                              _restaurantPoint = place.point;
                              if (place.address.trim().isNotEmpty) {
                                _restAddressCtrl.text = place.address;
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _referralCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('رمز دعوة صديق (اختياري)'),
                            hintText: AppStrings.tr('مثال: YE-A1B2C3'),
                            prefixIcon: Icon(Icons.card_giftcard_rounded),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: _isSignUp
                              ? AppStrings.tr('البريد الإلكتروني (اختياري)')
                              : AppStrings.tr('البريد الإلكتروني أو رقم الهاتف'),
                          prefixIcon: const Icon(Icons.mail_outline_rounded),
                        ),
                        validator: (v) {
                          if (!_isSignUp &&
                              (v == null || v.trim().isEmpty) &&
                              _phoneCtrl.text.trim().isEmpty) {
                            return AppStrings.tr('يرجى إدخال البريد أو رقم الهاتف');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: AppStrings.tr('كلمة المرور'),
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (v) => (v == null || v.length < 6)
                            ? AppStrings.tr('كلمة المرور يجب أن تكون 6 أحرف على الأقل')
                            : null,
                      ),
                      CheckboxListTile(
                        value: _rememberAccount,
                        onChanged: (v) =>
                            setState(() => _rememberAccount = v ?? true),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          AppStrings.tr('تذكر الحساب وكلمة المرور للدخول السريع'),
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: state.isLoading ? null : _submit,
                        child: state.isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white),
                              )
                            : Text(
                                _isSignUp ? AppStrings.tr('إنشاء حساب المطعم') : AppStrings.tr('دخول الإدارة')),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              AppStrings.tr('أو'),
                              style: TextStyle(
                                color: AppTheme.textSecondary(context),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SocialAuthButtons(isDemoMode: state.isDemoMode),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => setState(() {
                          _isSignUp = !_isSignUp;
                          _errorMessage = null;
                        }),
                        child: Text(
                          _isSignUp
                              ? AppStrings.tr('لديك حساب مطعم؟ سجل الدخول')
                              : AppStrings.tr('مطعم جديد؟ سجل الآن'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (state.isDemoMode) ...[
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _quickDemo,
                          icon: const Icon(Icons.storefront_rounded),
                          label: Text(AppStrings.tr('دخول تجريبي كصاحب مطعم')),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
