import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../app_state.dart';
import 'customer/customer_shell.dart';
import 'driver/driver_shell.dart';
import 'location_onboarding_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.startWithSignUp = false});

  /// When true the screen opens directly on the "Create account" form.
  /// Used right after the first-run onboarding (language → location → theme).
  final bool startWithSignUp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const String _appKey = 'customer_driver';

  bool _isSignUp = false;
  bool _rememberAccount = true;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.startWithSignUp;
    _loadSavedAccounts();
  }
  UserRole _selectedRole = UserRole.customer;
  bool _obscurePassword = true;
  String? _errorMessage;
  List<SavedAccount> _savedAccounts = [];

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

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
        _selectedRole = recent.role == UserRole.driver
            ? UserRole.driver
            : UserRole.customer;
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _pickSavedAccount(SavedAccount acc) {
    setState(() {
      _isSignUp = false;
      _errorMessage = null;
      _emailCtrl.text = acc.identifier;
      _passwordCtrl.text = acc.password ?? '';
      _selectedRole = acc.role == UserRole.driver
          ? UserRole.driver
          : UserRole.customer;
    });
  }

  Future<void> _removeSavedAccount(SavedAccount acc) async {
    await SavedAccountsService.remove(
      appKey: _appKey,
      identifier: acc.identifier,
    );
    await _loadSavedAccounts();
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!context.read<ConnectivityService>().ensureOnline(context)) return;
    final state = context.read<AppState>();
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
          role: _selectedRole,
        );
      } else {
        await state.signIn(
          identifier: identifier,
          password: _passwordCtrl.text,
          role: _selectedRole,
        );
      }
      if (_rememberAccount && state.user != null) {
        await SavedAccountsService.save(
          appKey: _appKey,
          identifier: identifier,
          displayName: state.user!.fullName,
          role: state.activeMode,
          password: _passwordCtrl.text,
        );
      }
      if (!mounted) return;
      if (_isSignUp &&
          state.activeMode == UserRole.customer &&
          !(state.user?.hasSavedLocation ?? false)) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const LocationOnboardingScreen(),
          ),
        );
      } else {
        _goHome(state.activeMode);
      }
    } catch (e) {
      if (!mounted) return;
      final friendly = ErrorTranslator.toArabic(e);
      setState(() => _errorMessage = friendly);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendly)),
      );
    }
  }

  Future<void> _quickDemo(UserRole role) async {
    final state = context.read<AppState>();
    await state.signIn(
      identifier: role == UserRole.driver
          ? 'driver@yallaeat.ma'
          : 'customer@yallaeat.ma',
      password: 'demo',
      role: role,
    );
    if (!mounted) return;
    _goHome(role);
  }

  void _goHome(UserRole role) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => role == UserRole.driver
            ? const DriverShell()
            : const CustomerShell(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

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
                      const SizedBox(height: 14),
                      const Center(
                        child: BrandLogo(size: 56, showSubtitle: true),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _isSignUp
                            ? AppStrings.tr('إنشاء حساب جديد')
                            : AppStrings.tr('تسجيل الدخول إلى حسابك'),
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isSignUp
                            ? AppStrings.tr('اختر نوع حسابك للبدء في الطلب أو التوصيل')
                            : AppStrings.tr('سجل الدخول بالبريد الإلكتروني أو رقم الهاتف'),
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),

                      // Remembered Accounts (Quick Pick)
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
                                onTap: () => _pickSavedAccount(acc),
                                leading: CircleAvatar(
                                  radius: 18,
                                  backgroundColor:
                                      AppTheme.softPrimary(context),
                                  child: Icon(
                                    acc.role == UserRole.driver
                                        ? Icons.delivery_dining_rounded
                                        : Icons.person_rounded,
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
                                  '${acc.identifier} • ${acc.role.arabicLabel}${acc.hasPassword ? AppStrings.tr(' • كلمة المرور محفوظة') : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                trailing: IconButton(
                                  onPressed: () => _removeSavedAccount(acc),
                                  icon: const Icon(Icons.close_rounded,
                                      size: 18),
                                  tooltip: AppStrings.tr('إزالة الحساب المحفوظ'),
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
                      Row(
                        children: [
                          Expanded(
                            child: _RoleOptionCard(
                              title: AppStrings.tr('زبون'),
                              subtitle: AppStrings.tr('اطلب وجباتك'),
                              icon: Icons.shopping_bag_rounded,
                              selected: _selectedRole == UserRole.customer,
                              onTap: () => setState(
                                  () => _selectedRole = UserRole.customer),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _RoleOptionCard(
                              title: AppStrings.tr('عامل توصيل'),
                              subtitle: AppStrings.tr('وصّل الطلبات'),
                              icon: Icons.delivery_dining_rounded,
                              selected: _selectedRole == UserRole.driver,
                              onTap: () => setState(
                                  () => _selectedRole = UserRole.driver),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_isSignUp) ...[
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('الاسم الكامل'),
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
                            labelText: AppStrings.tr('رقم الهاتف'),
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().length < 8)
                              ? AppStrings.tr('يرجى إدخال رقم هاتف صحيح')
                              : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: _isSignUp
                              ? AppStrings.tr('البريد الإلكتروني (اختياري إن أدخلت الهاتف)')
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
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: AppStrings.tr('كلمة المرور'),
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                            icon: Icon(
                              _obscurePassword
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
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_isSignUp ? AppStrings.tr('إنشاء الحساب') : AppStrings.tr('تسجيل الدخول')),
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
                              ? AppStrings.tr('لديك حساب بالفعل؟ سجل الدخول')
                              : AppStrings.tr('ليس لديك حساب؟ أنشئ حساباً الآن'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (state.isDemoMode) ...[
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 10),
                        Text(
                          AppStrings.tr('تجربة سريعة بدون كلمة مرور'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _quickDemo(UserRole.customer),
                                icon: const Icon(Icons.shopping_bag_outlined,
                                    size: 18),
                                label: Text(AppStrings.tr('دخول كزبون')),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _quickDemo(UserRole.driver),
                                icon: const Icon(Icons.delivery_dining_outlined,
                                    size: 18),
                                label: Text(AppStrings.tr('دخول كسائق')),
                              ),
                            ),
                          ],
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

class _RoleOptionCard extends StatelessWidget {
  const _RoleOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.softPrimary(context)
              : AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppTheme.primary
                : AppTheme.borderColor(context),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 28,
              color: selected
                  ? AppTheme.primary
                  : AppTheme.textSecondary(context),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: selected
                    ? AppTheme.primary
                    : AppTheme.textPrimary(context),
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
