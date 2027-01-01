import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';

/// Shared brand emblem matching the Android launcher icons:
/// - Public app: white serving cloche dome on vibrant orange-to-red gradient
/// - Partner app: orange-gold serving cloche dome with gold ring on charcoal gradient
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 44,
    this.showSubtitle = false,
    this.subtitle,
    this.lightText = false,
    this.isPartner = false,
  });

  final double size;
  final bool showSubtitle;
  final String? subtitle;
  final bool lightText;
  final bool isPartner;

  @override
  Widget build(BuildContext context) {
    final textColor = lightText ? Colors.white : AppTheme.textPrimary(context);
    final subColor = lightText
        ? Colors.white.withAlpha(220)
        : AppTheme.textSecondary(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isPartner)
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1F1C1A), Color(0xFF3A312B)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(size * 0.28),
              border: Border.all(
                color: AppTheme.amber,
                width: size >= 50 ? 2.6 : 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.amber.withAlpha(70),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.room_service_rounded,
              color: AppTheme.amber,
              size: size * 0.60,
            ),
          )
        else
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * 0.24),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withAlpha(70),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(size * 0.24),
              child: Image.asset(
                'assets/images/brand_logo.png',
                package: 'yalla_eat_core',
                width: size,
                height: size,
                fit: BoxFit.cover,
              ),
            ),
          ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                AppConfig.brandName,
                style: TextStyle(
                  fontSize: size * 0.42,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  color: textColor,
                  height: 1.05,
                ),
              ),
            ),
            if (showSubtitle)
              Text(
                subtitle ??
                    (isPartner
                        ? AppConfig.partnerSubtitle
                        : AppConfig.customerSubtitle),
                style: TextStyle(
                  fontSize: size * 0.24,
                  fontWeight: FontWeight.w600,
                  color: subColor,
                  height: 1.25,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
