import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../services/locale_controller.dart';

/// Shows real rating ONLY when actual verified reviews exist.
/// Displays a clean "جديد" badge instead of fake defaults when count == 0.
class RatingPill extends StatelessWidget {
  const RatingPill({
    super.key,
    required this.rating,
    this.count,
  });

  final double rating;
  final int? count;

  bool get _hasRealRating {
    if (rating <= 0) return false;
    if (count != null && count! <= 0) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasRealRating) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppTheme.mutedSurface(context),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.fiber_new_rounded,
              color: AppTheme.textSecondary(context),
              size: 15,
            ),
            const SizedBox(width: 3),
            Text(
              AppStrings.tr('جديد'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.amber.withAlpha(32),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: AppTheme.amber, size: 15),
          const SizedBox(width: 3),
          Text(
            rating.toStringAsFixed(1),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary(context),
            ),
          ),
          if (count != null && count! > 0) ...[
            const SizedBox(width: 3),
            Text(
              '($count)',
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class StarRatingPicker extends StatelessWidget {
  const StarRatingPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 34,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final star = index + 1;
        return IconButton(
          onPressed: () => onChanged(star),
          icon: Icon(
            star <= value ? Icons.star_rounded : Icons.star_outline_rounded,
            color: AppTheme.amber,
            size: size,
          ),
          visualDensity: VisualDensity.compact,
        );
      }),
    );
  }
}
