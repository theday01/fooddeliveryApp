import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';
import 'auth_screen.dart';
import 'partner_shell.dart';

class PartnerSplashScreen extends StatefulWidget {
  const PartnerSplashScreen({super.key});

  @override
  State<PartnerSplashScreen> createState() => _PartnerSplashScreenState();
}

class _PartnerSplashScreenState extends State<PartnerSplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final state = context.read<RestaurantState>();
    bool hasSession = false;
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 1700));

    try {
      hasSession =
          await state.bootstrap().timeout(const Duration(seconds: 6));
    } catch (_) {
      hasSession = false;
    }

    await minDelay;
    if (!mounted) return;

    final WidgetBuilder nextBuilder = (_) =>
        hasSession ? const PartnerShell() : const PartnerAuthScreen();
    // First-run onboarding: language → location → theme → create account.
    final WidgetBuilder signUpBuilder = (_) => hasSession
        ? nextBuilder(_)
        : const PartnerAuthScreen(startWithSignUp: true);
    final WidgetBuilder themeBuilder = (_) => OnboardingThemeScreen(
          nextScreenBuilder: signUpBuilder,
        );
    final WidgetBuilder locationBuilder = (_) => OnboardingLocationScreen(
          nextScreenBuilder: themeBuilder,
        );
    final WidgetBuilder afterLanguage =
        hasSession ? nextBuilder : locationBuilder;

    if (!LocaleController.instance.hasSelectedLanguage) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              LanguagePickerScreen(nextScreenBuilder: afterLanguage),
        ),
      );
      return;
    }

    if (!await OnboardingPrefs.isDone() && !hasSession) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: locationBuilder),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: nextBuilder),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const FoodSplashView(isPartner: true);
  }
}
