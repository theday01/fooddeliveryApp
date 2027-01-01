import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../services/locale_controller.dart';

/// Appetizing animated food-themed splash screen shared by both apps.
/// Replaces the plain spinner with a glowing plate ring, orbiting food icons,
/// and a smooth warm-dot serving loader.
class FoodSplashView extends StatefulWidget {
  const FoodSplashView({
    super.key,
    this.isPartner = false,
  });

  final bool isPartner;

  @override
  State<FoodSplashView> createState() => _FoodSplashViewState();
}

class _FoodSplashViewState extends State<FoodSplashView>
    with TickerProviderStateMixin {
  late final AnimationController _orbitCtrl;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _orbitCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final bgTop = isDark
        ? const Color(0xFF1A1412)
        : (widget.isPartner
            ? const Color(0xFFFFF8F3)
            : const Color(0xFFFFFFFF));
    final bgBottom = isDark
        ? const Color(0xFF2B1810)
        : (widget.isPartner
            ? const Color(0xFFFFECE0)
            : const Color(0xFFFFE6D6));

    final subtitle = widget.isPartner
        ? AppConfig.partnerSubtitle
        : AppConfig.customerSubtitle;

    final orbitingIcons = const [
      Icons.local_pizza_rounded,
      Icons.lunch_dining_rounded,
      Icons.ramen_dining_rounded,
      Icons.local_cafe_rounded,
    ];

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [bgTop, bgBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 2),
              // Animated Plate Emblem with orbiting food icons
              SizedBox(
                width: 230,
                height: 230,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_orbitCtrl, _pulseCtrl]),
                  builder: (context, _) {
                    final pulse = 0.94 + (_pulseCtrl.value * 0.10);
                    final angleBase = _orbitCtrl.value * 2 * math.pi;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        // Outer soft plate aura
                        Container(
                          width: 196 * pulse,
                          height: 196 * pulse,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.primary.withAlpha(isDark ? 36 : 22),
                            border: Border.all(
                              color: AppTheme.primary.withAlpha(45),
                              width: 1.5,
                            ),
                          ),
                        ),
                        // Orbiting food icons
                        ...List.generate(orbitingIcons.length, (i) {
                          final a = angleBase + (i * math.pi / 2);
                          final dx = math.cos(a) * 86;
                          final dy = math.sin(a) * 86;
                          return Transform.translate(
                            offset: Offset(dx, dy),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppTheme.darkSurface
                                    : Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(24),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Icon(
                                orbitingIcons[i],
                                size: 20,
                                color: widget.isPartner
                                    ? AppTheme.ink
                                    : AppTheme.primary,
                              ),
                            ),
                          );
                        }),
                        // Center Brand Badge
                        Transform.scale(
                          scale: 0.98 + (_pulseCtrl.value * 0.04),
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: widget.isPartner
                                    ? const [
                                        Color(0xFF1F1C1A),
                                        Color(0xFF3A312B),
                                      ]
                                    : const [
                                        AppTheme.primary,
                                        AppTheme.accent,
                                      ],
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                              ),
                              border: widget.isPartner
                                  ? Border.all(
                                      color: AppTheme.amber,
                                      width: 3.2,
                                    )
                                  : Border.all(
                                      color: Colors.white,
                                      width: 3,
                                    ),
                              boxShadow: [
                                BoxShadow(
                                  color: (widget.isPartner
                                          ? AppTheme.amber
                                          : AppTheme.primary)
                                      .withAlpha(90),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: widget.isPartner
                                ? Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      const Icon(
                                        Icons.restaurant_menu_rounded,
                                        color: AppTheme.amber,
                                        size: 54,
                                      ),
                                      Positioned(
                                        bottom: 14,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primary,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: const Text(
                                            'PRO',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : ClipOval(
                                    child: Image.asset(
                                      'assets/images/brand_logo.png',
                                      package: 'yalla_eat_core',
                                      width: 112,
                                      height: 112,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  AppConfig.brandName,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ),
              if (widget.isPartner) ...[
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.amber.withAlpha(42),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'PARTNER',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                      color: Color(0xFFB45309),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ),
              const Spacer(flex: 2),
              // Appetizing Food-Step Animated Loader
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(3, (i) {
                      final phase = (_pulseCtrl.value + i * 0.33) % 1.0;
                      final bounce = math.sin(phase * math.pi);
                      return Transform.translate(
                        offset: Offset(0, -bounce * 8),
                        child: Container(
                          width: 11,
                          height: 11,
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color.lerp(
                              AppTheme.amber,
                              AppTheme.primary,
                              bounce,
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
              const SizedBox(height: 12),
              Text(
                widget.isPartner
                    ? AppStrings.tr('جاري تجهيز لوحة مطعمك...')
                    : AppStrings.tr('جاري تحضير أشهى الخيارات لك...'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary(context),
                ),
              ),
              const SizedBox(height: 34),
            ],
          ),
        ),
      ),
    );
  }
}
