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
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isPartner
                  ? const [Color(0xFF1F1C1A), Color(0xFF3A312B)]
                  : const [AppTheme.primary, AppTheme.accent],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(size * 0.28),
            border: isPartner
                ? Border.all(
                    color: AppTheme.amber,
                    width: size >= 50 ? 2.6 : 1.8,
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: (isPartner ? AppTheme.amber : AppTheme.primary)
                    .withAlpha(70),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            Icons.room_service_rounded,
            color: isPartner ? AppTheme.amber : Colors.white,
            size: size * 0.60,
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
