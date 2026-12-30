import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_theme.dart';
import '../services/error_translator.dart';
import '../services/locale_controller.dart';

/// Real Supabase OAuth buttons (Google + Apple) with deep-link callback
/// `io.yallaeat.app://login-callback/`.
class SocialAuthButtons extends StatefulWidget {
  const SocialAuthButtons({
    super.key,
    this.isDemoMode = false,
  });

  final bool isDemoMode;

  @override
  State<SocialAuthButtons> createState() => _SocialAuthButtonsState();
}

class _SocialAuthButtonsState extends State<SocialAuthButtons> {
  String? _loadingProvider;

  Future<void> _signInOAuth(OAuthProvider provider, String label) async {
    if (widget.isDemoMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.pick(
              ar: 'الدخول عبر $label غير مفعّل في الوضع التجريبي.',
              darija: 'الدخول بـ $label ما خدامش فالمود التجريبي.',
              fr: 'La connexion via $label est désactivée en mode démo.',
            ),
          ),
        ),
      );
      return;
    }

    setState(() => _loadingProvider = label);
    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        provider,
        redirectTo: 'io.yallaeat.app://login-callback/',
      );
    } catch (e) {
      if (!mounted) return;
      final lower = e.toString().toLowerCase();
      final msg = (lower.contains('unsupported provider') ||
              lower.contains('provider is not enabled') ||
              lower.contains('validation_failed'))
          ? AppStrings.pick(
              ar: 'الدخول عبر $label غير مفعّل حالياً. يرجى تسجيل الدخول بالبريد الإلكتروني وكلمة المرور.',
              darija: 'الدخول بـ $label ما مفعّلش دابا. دخل بالإيميل والمودباس ديالك عافاك.',
              fr: 'La connexion avec $label n’est pas encore activée. Utilisez votre e-mail et mot de passe.',
            )
          : ErrorTranslator.toArabic(e);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _loadingProvider = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _loadingProvider != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.textPrimary(context),
            backgroundColor: AppTheme.cardColor(context),
            side: BorderSide(color: AppTheme.borderColor(context), width: 1.2),
            minimumSize: const Size(double.infinity, 50),
          ),
          onPressed:
              busy ? null : () => _signInOAuth(OAuthProvider.google, 'Google'),
          icon: _loadingProvider == 'Google'
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppTheme.mutedSurface(context),
                    shape: BoxShape.circle,
                  ),
                  child: const Text(
                    'G',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFEA4335),
                    ),
                  ),
                ),
          label: Text(
            AppStrings.pick(
              ar: 'المتابعة باستخدام Google',
              darija: 'كمّل بـ Google',
              fr: 'Continuer avec Google',
            ),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: const Color(0xFF141414),
            side: const BorderSide(color: Color(0xFF2B2B2B), width: 1.2),
            minimumSize: const Size(double.infinity, 50),
          ),
          onPressed:
              busy ? null : () => _signInOAuth(OAuthProvider.apple, 'Apple'),
          icon: _loadingProvider == 'Apple'
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.apple_rounded, size: 22, color: Colors.white),
          label: Text(
            AppStrings.pick(
              ar: 'المتابعة باستخدام Apple',
              darija: 'كمّل بـ Apple',
              fr: 'Continuer avec Apple',
            ),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Kept for backward compatibility with any existing import references.
class GoogleSignInPlaceholderButton extends StatelessWidget {
  const GoogleSignInPlaceholderButton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SocialAuthButtons();
  }
}
