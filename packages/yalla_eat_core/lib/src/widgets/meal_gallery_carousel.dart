import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import 'network_meal_image.dart';
import '../services/locale_controller.dart';

/// Swipeable multi-photo gallery carousel with page counter and dot indicators.
class MealGalleryCarousel extends StatefulWidget {
  const MealGalleryCarousel({
    super.key,
    required this.imageUrls,
    this.discountPercent = 0,
  });

  final List<String> imageUrls;
  final int discountPercent;

  @override
  State<MealGalleryCarousel> createState() => _MealGalleryCarouselState();
}

class _MealGalleryCarouselState extends State<MealGalleryCarousel> {
  final _ctrl = PageController();
  int _current = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.imageUrls.where((e) => e.trim().isNotEmpty).toList();
    if (images.isEmpty) {
      return const NetworkMealImage(imageUrl: null, borderRadius: 0);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _ctrl,
          itemCount: images.length,
          onPageChanged: (i) => setState(() => _current = i),
          itemBuilder: (_, idx) => NetworkMealImage(
            imageUrl: images[idx],
            borderRadius: 0,
          ),
        ),
        // Subtle gradient at bottom for indicators
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  Colors.black.withAlpha(110),
                ],
                begin: Alignment.center,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
        if (widget.discountPercent > 0)
          Positioned(
            bottom: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                AppStrings.tr('خصم {0}%', [widget.discountPercent]),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        if (images.length > 1) ...[
          Positioned(
            bottom: 18,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(155),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.photo_library_rounded,
                      size: 13, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    '${_current + 1}/${images.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(images.length, (i) {
                final active = i == _current;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 20 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: active ? Colors.white : Colors.white.withAlpha(140),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
        ],
      ],
    );
  }
}
