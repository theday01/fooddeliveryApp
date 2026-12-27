import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';
import 'partner_shell.dart';

class PartnerAuthScreen extends StatefulWidget {
  const PartnerAuthScreen({super.key});

  @override
  State<PartnerAuthScreen> createState() => _PartnerAuthScreenState();
}

class _PartnerAuthScreenState extends State<PartnerAuthScreen> {
  bool _isSignUp = false;
  bool _obscure = true;
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _restNameCtrl = TextEditingController();
  final _restAddressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _restNameCtrl.dispose();
    _restAddressCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<RestaurantState>();
    try {
      if (_isSignUp) {
        await state.signUp(
          fullName: _nameCtrl.text,
          phone: _phoneCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          restaurantName: _restNameCtrl.text,
          restaurantAddress: _restAddressCtrl.text,
        );
      } else {
        await state.signIn(
          identifier: _emailCtrl.text.trim().isNotEmpty
              ? _emailCtrl.text
              : _phoneCtrl.text,
          password: _passwordCtrl.text,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PartnerShell()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إتمام العملية: $e')),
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
                      const SizedBox(height: 18),
                      const Center(
                        child: BrandLogo(
                          size: 56,
                          showSubtitle: true,
                          subtitle: AppConfig.partnerSubtitle,
                        ),
                      ),
                      const SizedBox(height: 26),
                      Text(
                        _isSignUp
                            ? 'تسجيل مطعم جديد'
                            : 'بوابة أصحاب المطاعم',
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'أضف وجباتك، استقبل الطلبات، وتابع التوصيل لحظياً.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (_isSignUp) ...[
                        TextFormField(
                          controller: _restNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'اسم المطعم',
                            prefixIcon: Icon(Icons.storefront_rounded),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'يرجى إدخال اسم المطعم'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _restAddressCtrl,
                          decoration: const InputDecoration(
                            labelText: 'عنوان المطعم',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'اسم المدير / المالك',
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
                            labelText: 'هاتف المطعم',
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
                              ? 'البريد الإلكتروني (اختياري)'
                              : 'البريد الإلكتروني أو رقم الهاتف',
                          prefixIcon: const Icon(Icons.mail_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'كلمة المرور',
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
                        validator: (v) => (v == null || v.length < 4)
                            ? 'كلمة المرور قصيرة'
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
                                    strokeWidth: 2.5, color: Colors.white),
                              )
                            : Text(
                                _isSignUp ? 'إنشاء حساب المطعم' : 'دخول الإدارة'),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => setState(() => _isSignUp = !_isSignUp),
                        child: Text(
                          _isSignUp
                              ? 'لديك حساب مطعم؟ سجل الدخول'
                              : 'مطعم جديد؟ سجل الآن',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (state.isDemoMode) ...[
                        const SizedBox(height: 18),
                        const Divider(),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _quickDemo,
                          icon: const Icon(Icons.storefront_rounded),
                          label: const Text('دخول تجريبي كصاحب مطعم'),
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
