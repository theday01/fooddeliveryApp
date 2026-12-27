import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 44,
    this.showSubtitle = false,
    this.subtitle,
    this.lightText = false,
  });

  final double size;
  final bool showSubtitle;
  final String? subtitle;
  final bool lightText;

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
            gradient: const LinearGradient(
              colors: [AppTheme.primary, AppTheme.accent],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(size * 0.3),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withAlpha(70),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            Icons.delivery_dining_rounded,
            color: Colors.white,
            size: size * 0.58,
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
                subtitle ?? AppConfig.customerSubtitle,
                style: TextStyle(
                  fontSize: size * 0.25,
                  fontWeight: FontWeight.w600,
                  color: subColor,
                  height: 1.2,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
