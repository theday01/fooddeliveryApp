import 'package:flutter/material.dart';

import '../config/app_theme.dart';

class NetworkMealImage extends StatelessWidget {
  const NetworkMealImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = 14,
    this.fallbackIcon = Icons.restaurant_rounded,
  });

  final String? imageUrl;
  final double? width;
  final double? height;
  final double borderRadius;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    Widget fallback() => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: AppTheme.softPrimary(context),
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: Icon(
            fallbackIcon,
            color: AppTheme.primary,
            size: 32,
          ),
        );

    if (imageUrl == null || imageUrl!.trim().isEmpty) {
      return fallback();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.network(
        imageUrl!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: AppTheme.mutedSurface(context),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.primary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
