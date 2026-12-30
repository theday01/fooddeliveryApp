import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';
import 'add_edit_meal_screen.dart';

class MenuManagementScreen extends StatelessWidget {
  const MenuManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();
    final meals = state.meals;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('partner_menu_title')),
        actions: [
          IconButton(
            onPressed: state.loadPartnerData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddEditMealScreen()),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(
          AppStrings.t('partner_add_meal'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: meals.isEmpty
          ? EmptyStateView(
              icon: Icons.restaurant_menu_rounded,
              title: AppStrings.tr('قائمة وجباتك فارغة'),
              subtitle: AppStrings.tr('أضف أول وجبة لتظهر فوراً في تطبيق الزبناء.'),
              actionLabel: AppStrings.tr('إضافة وجبة الآن'),
              onAction: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddEditMealScreen()),
                );
              },
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
              itemCount: meals.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, idx) {
                final meal = meals[idx];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Stack(
                          children: [
                            NetworkMealImage(
                              imageUrl: meal.primaryImage,
                              width: 78,
                              height: 78,
                              borderRadius: 12,
                            ),
                            if (meal.allImages.length > 1)
                              Positioned(
                                bottom: 4,
                                left: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 5, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withAlpha(160),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    AppStrings.tr('{0} صور', [meal.allImages.length]),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                meal.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Text(
                                    AppConfig.formatPrice(meal.finalPrice),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                  if (meal.isRamadanMeal) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0E1B3D)
                                            .withAlpha(24),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: const Color(0xFFF5B841)
                                              .withAlpha(150),
                                        ),
                                      ),
                                      child: Text(
                                        AppStrings.tr('🌙 رمضان'),
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFFB45309),
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (meal.hasDiscount) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: AppTheme.accent.withAlpha(25),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '-${meal.discountPercent}%',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.accent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 36),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          foregroundColor: meal.isAvailable
                                              ? AppTheme.accent
                                              : AppTheme.success,
                                          side: BorderSide(
                                            color: meal.isAvailable
                                                ? AppTheme.accent
                                                : AppTheme.success,
                                          ),
                                          backgroundColor: meal.isAvailable
                                              ? AppTheme.softAccent(context)
                                              : AppTheme.softSuccess(context),
                                        ),
                                        onPressed: () async {
                                          if (!context
                                              .read<ConnectivityService>()
                                              .ensureOnline(context)) return;
                                          try {
                                            final next = !meal.isAvailable;
                                            await state.toggleMealAvailability(
                                              meal,
                                              next,
                                            );
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  next
                                                      ? AppStrings.tr('أصبحت "{0}" متاحة للطلب الآن', [meal.name])
                                                      : AppStrings.tr('تم تحديد "{0}" كـ غير متاح / نفد', [meal.name]),
                                                ),
                                              ),
                                            );
                                          } catch (e) {
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  ErrorTranslator.toArabic(e),
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                        icon: Icon(
                                          meal.isAvailable
                                              ? Icons.remove_shopping_cart_outlined
                                              : Icons.check_circle_outline_rounded,
                                          size: 16,
                                        ),
                                        label: Text(
                                          meal.isAvailable
                                              ? AppStrings.tr('نفد / غير متاح')
                                              : AppStrings.tr('إعادة التوفر الآن'),
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            IconButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AddEditMealScreen(existingMeal: meal),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.edit_outlined,
                                  color: AppTheme.info),
                            ),
                            IconButton(
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(AppStrings.tr('حذف الوجبة')),
                                    content: Text(
                                        AppStrings.tr('هل تريد حذف "{0}" نهائياً؟', [meal.name])),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: Text(AppStrings.tr('إلغاء')),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                            backgroundColor: AppTheme.accent),
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        child: Text(AppStrings.tr('حذف')),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true && context.mounted) {
                                  if (!context
                                      .read<ConnectivityService>()
                                      .ensureOnline(context)) return;
                                  try {
                                    await state.deleteMeal(meal.id);
                                  } catch (e) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(
                                              ErrorTranslator.toArabic(e))),
                                    );
                                  }
                                }
                              },
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: AppTheme.accent),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
