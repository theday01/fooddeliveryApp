import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';

class CouponsScreen extends StatelessWidget {
  const CouponsScreen({super.key});

  Future<void> _showCreateCoupon(BuildContext context) async {
    final codeCtrl = TextEditingController();
    final pctCtrl = TextEditingController(text: '15');
    final minCtrl = TextEditingController(text: '80');

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إنشاء كوبون خصم'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'رمز الكوبون (مثال: FEAST15)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pctCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'نسبة الخصم (%)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: minCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'الحد الأدنى للطلب (د.م)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إنشاء'),
          ),
        ],
      ),
    );

    if (created == true && context.mounted && codeCtrl.text.trim().isNotEmpty) {
      await context.read<RestaurantState>().createCoupon(
            code: codeCtrl.text,
            discountPercent: (int.tryParse(pctCtrl.text) ?? 10).clamp(1, 80),
            minOrderAmount: double.tryParse(minCtrl.text) ?? 0,
          );
    }
    codeCtrl.dispose();
    pctCtrl.dispose();
    minCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();
    final coupons = state.coupons;

    return Scaffold(
      appBar: AppBar(title: const Text('كوبونات الخصم والعروض')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showCreateCoupon(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('كوبون جديد',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: coupons.isEmpty
          ? const EmptyStateView(
              icon: Icons.local_offer_outlined,
              title: 'لا توجد كوبونات حالياً',
              subtitle: 'أنشئ كوبون خصم لجذب المزيد من الزبناء.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
              itemCount: coupons.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final c = coupons[idx];
                final isPlatform = c.restaurantId == null;
                return Card(
                  child: SwitchListTile(
                    value: c.isActive,
                    onChanged: isPlatform
                        ? null
                        : (v) => state.toggleCoupon(c.id, v),
                    secondary: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.local_offer_rounded,
                          color: AppTheme.primary),
                    ),
                    title: Text(
                      '${c.code} (-${c.discountPercent}%)',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    subtitle: Text(
                      'الحد الأدنى: ${AppConfig.formatPrice(c.minOrderAmount)}${isPlatform ? ' • كوبون عام للمنصة' : ''}',
                    ),
                  ),
                );
              },
            ),
    );
  }
}
