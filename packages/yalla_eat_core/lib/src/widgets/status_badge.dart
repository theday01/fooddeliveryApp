import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/order_model.dart';
import '../services/locale_controller.dart';

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    Color bg;
    Color fg;
    IconData icon;

    switch (status) {
      case OrderStatus.pending:
        bg = AppTheme.amber.withAlpha(isDark ? 45 : 32);
        fg = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
        icon = Icons.schedule_rounded;
        break;
      case OrderStatus.confirmed:
      case OrderStatus.preparing:
        bg = AppTheme.softPrimary(context);
        fg = isDark ? const Color(0xFFFF8A5B) : AppTheme.primaryDark;
        icon = Icons.restaurant_rounded;
        break;
      case OrderStatus.readyForPickup:
        bg = AppTheme.softInfo(context);
        fg = isDark ? const Color(0xFF60A5FA) : AppTheme.info;
        icon = Icons.inventory_2_rounded;
        break;
      case OrderStatus.assigned:
      case OrderStatus.onTheWay:
      case OrderStatus.arrived:
        bg = AppTheme.softInfo(context);
        fg = isDark ? const Color(0xFF60A5FA) : AppTheme.info;
        icon = Icons.delivery_dining_rounded;
        break;
      case OrderStatus.delivered:
        bg = AppTheme.softSuccess(context);
        fg = isDark ? const Color(0xFF34D399) : AppTheme.success;
        icon = Icons.check_circle_rounded;
        break;
      case OrderStatus.cancelled:
        bg = AppTheme.accent.withAlpha(isDark ? 42 : 24);
        fg = isDark ? const Color(0xFFF87171) : AppTheme.accent;
        icon = Icons.cancel_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            AppStrings.tr(status.arabicLabel),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
