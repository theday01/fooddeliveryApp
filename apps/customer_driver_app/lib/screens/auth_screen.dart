import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../app_state.dart';
import 'customer/customer_shell.dart';
import 'driver/driver_shell.dart';
import 'location_onboarding_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isSignUp = false;
  UserRole _selectedRole = UserRole.customer;
  bool _obscurePassword = true;
  String? _errorMessage;

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!context.read<ConnectivityService>().ensureOnline(context)) return;
    final state = context.read<AppState>();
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
          identifier: _emailCtrl.text.trim().isNotEmpty
              ? _emailCtrl.text
              : _phoneCtrl.text,
          password: _passwordCtrl.text,
          role: _selectedRole,
        );
      }
      if (!mounted) return;
      if (_isSignUp && state.activeMode == UserRole.customer) {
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
                      const SizedBox(height: 16),
                      const Center(
                        child: BrandLogo(size: 56, showSubtitle: true),
                      ),
                      const SizedBox(height: 26),
                      Text(
                        _isSignUp
                            ? 'إنشاء حساب جديد'
                            : 'تسجيل الدخول إلى حسابك',
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isSignUp
                            ? 'اختر نوع حسابك للبدء في الطلب أو التوصيل'
                            : 'سجل الدخول بالبريد الإلكتروني أو رقم الهاتف',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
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
                      // Role selector: Customer or Driver
                      Row(
                        children: [
                          Expanded(
                            child: _RoleOptionCard(
                              title: 'زبون',
                              subtitle: 'اطلب وجباتك',
                              icon: Icons.shopping_bag_rounded,
                              selected: _selectedRole == UserRole.customer,
                              onTap: () => setState(
                                  () => _selectedRole = UserRole.customer),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _RoleOptionCard(
                              title: 'عامل توصيل',
                              subtitle: 'وصّل الطلبات',
                              icon: Icons.delivery_dining_rounded,
                              selected: _selectedRole == UserRole.driver,
                              onTap: () => setState(
                                  () => _selectedRole = UserRole.driver),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (_isSignUp) ...[
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'الاسم الكامل',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'يرجى إدخال الاسم'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'رقم الهاتف',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().length < 8)
                              ? 'يرجى إدخال رقم هاتف صحيح'
                              : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: _isSignUp
                              ? 'البريد الإلكتروني (اختياري إن أدخلت الهاتف)'
                              : 'البريد الإلكتروني أو رقم الهاتف',
                          prefixIcon: const Icon(Icons.mail_outline_rounded),
                        ),
                        validator: (v) {
                          if (!_isSignUp &&
                              (v == null || v.trim().isEmpty) &&
                              _phoneCtrl.text.trim().isEmpty) {
                            return 'يرجى إدخال البريد أو رقم الهاتف';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'كلمة المرور',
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
                            ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل'
                            : null,
                      ),
                      const SizedBox(height: 20),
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
                            : Text(_isSignUp ? 'إنشاء الحساب' : 'تسجيل الدخول'),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => setState(() {
                          _isSignUp = !_isSignUp;
                          _errorMessage = null;
                        }),
                        child: Text(
                          _isSignUp
                              ? 'لديك حساب بالفعل؟ سجل الدخول'
                              : 'ليس لديك حساب؟ أنشئ حساباً الآن',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (state.isDemoMode) ...[
                        const SizedBox(height: 18),
                        const Divider(),
                        const SizedBox(height: 10),
                        const Text(
                          'تجربة سريعة بدون كلمة مرور',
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
                                label: const Text('دخول كزبون'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _quickDemo(UserRole.driver),
                                icon: const Icon(Icons.delivery_dining_outlined,
                                    size: 18),
                                label: const Text('دخول كسائق'),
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
