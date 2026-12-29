import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_theme.dart';
import '../services/error_translator.dart';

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
            'الدخول عبر $label يعمل بعد ربط Supabase وتفعيل المزود في لوحة التحكم.',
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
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
          label: const Text(
            'المتابعة باستخدام Google',
            style: TextStyle(fontWeight: FontWeight.w700),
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
          label: const Text(
            'المتابعة باستخدام Apple',
            style: TextStyle(fontWeight: FontWeight.w700),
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
