import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/order_model.dart';
import '../services/locale_controller.dart';

class OrderStatusStepper extends StatelessWidget {
  const OrderStatusStepper({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == OrderStatus.cancelled) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.accent.withAlpha(AppTheme.isDark(context) ? 38 : 22),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.accent.withAlpha(90)),
        ),
        child: Row(
          children: [
            Icon(Icons.cancel_rounded, color: AppTheme.accent),
            SizedBox(width: 10),
            Text(
              AppStrings.tr('تم إلغاء هذا الطلب'),
              style: TextStyle(
                color: AppTheme.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    final current = status.stepIndex;
    const steps = [
      (icon: Icons.receipt_long_rounded, label: AppStrings.tr('استلام')),
      (icon: Icons.restaurant_rounded, label: AppStrings.tr('تحضير')),
      (icon: Icons.inventory_2_rounded, label: AppStrings.tr('جاهز')),
      (icon: Icons.delivery_dining_rounded, label: AppStrings.tr('في الطريق')),
      (icon: Icons.check_circle_rounded, label: AppStrings.tr('تم التسليم')),
    ];

    return Row(
      children: List.generate(steps.length, (i) {
        final done = i <= current;
        final isLast = i == steps.length - 1;
        return Expanded(
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: done
                          ? AppTheme.primary
                          : AppTheme.mutedSurface(context),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      steps[i].icon,
                      size: 18,
                      color: done
                          ? Colors.white
                          : AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    steps[i].label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                      color: done
                          ? AppTheme.textPrimary(context)
                          : AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    height: 3,
                    margin: const EdgeInsets.only(bottom: 18, left: 2, right: 2),
                    decoration: BoxDecoration(
                      color: i < current
                          ? AppTheme.primary
                          : AppTheme.borderColor(context),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}
