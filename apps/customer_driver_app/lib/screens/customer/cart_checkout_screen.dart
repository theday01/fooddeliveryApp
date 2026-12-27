import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';
import 'order_tracking_screen.dart';

class CartCheckoutScreen extends StatefulWidget {
  const CartCheckoutScreen({super.key});

  @override
  State<CartCheckoutScreen> createState() => _CartCheckoutScreenState();
}

class _CartCheckoutScreenState extends State<CartCheckoutScreen> {
  final _addressCtrl = TextEditingController(text: 'شارع الزرقطوني، الدار البيضاء');
  final _phoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _couponCtrl = TextEditingController();
  LatLng _deliveryPoint = const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
  bool _placing = false;
  bool _checkingCoupon = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _phoneCtrl.text = state.user?.phone ?? '';
    _loadCurrentLocation();
  }

  Future<void> _loadCurrentLocation() async {
    final loc = await LocationService.getCurrentOrDefault();
    if (mounted) setState(() => _deliveryPoint = loc);
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<void> _applyCoupon() async {
    final code = _couponCtrl.text.trim();
    if (code.isEmpty) return;
    setState(() => _checkingCoupon = true);
    final ok = await context.read<AppState>().applyCoupon(code);
    if (!mounted) return;
    setState(() => _checkingCoupon = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تم تطبيق كوبون الخصم بنجاح'
              : 'الكوبون غير صالح أو لم يبلغ الحد الأدنى للطلب',
        ),
      ),
    );
  }

  Future<void> _submitOrder() async {
    if (_addressCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى كتابة عنوان التوصيل')),
      );
      return;
    }
    if (_phoneCtrl.text.trim().length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال رقم هاتف للتواصل')),
      );
      return;
    }

    setState(() => _placing = true);
    try {
      final order = await context.read<AppState>().placeOrder(
            deliveryAddress: _addressCtrl.text.trim(),
            location: _deliveryPoint,
            phone: _phoneCtrl.text.trim(),
            notes: _notesCtrl.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderTrackingScreen(orderId: order.id),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال الطلب: $e')),
      );
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('السلة وإتمام الطلب'),
        actions: [
          if (state.cartItems.isNotEmpty)
            IconButton(
              onPressed: state.clearCart,
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: 'إفراغ السلة',
            ),
        ],
      ),
      body: state.cartItems.isEmpty
          ? const EmptyStateView(
              icon: Icons.shopping_bag_outlined,
              title: 'سلتك فارغة حالياً',
              subtitle: 'تصفح المطاعم وأضف وجباتك المفضلة للطلب.',
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.cartRestaurant != null)
                    Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppTheme.primarySoft,
                          child: Icon(Icons.storefront_rounded,
                              color: AppTheme.primary),
                        ),
                        title: Text(
                          state.cartRestaurant!.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(state.cartRestaurant!.address),
                      ),
                    ),
                  const SizedBox(height: 14),
                  const Text(
                    'الوجبات المختارة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ...state.cartItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              NetworkMealImage(
                                imageUrl: item.meal.imageUrl,
                                width: 62,
                                height: 62,
                                borderRadius: 12,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.meal.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      AppConfig.formatPrice(item.lineTotal),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: () => state.updateCartQuantity(
                                        item.meal.id, -1),
                                    icon: const Icon(
                                        Icons.remove_circle_outline_rounded),
                                  ),
                                  Text(
                                    '${item.quantity}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800),
                                  ),
                                  IconButton(
                                    onPressed: () => state.updateCartQuantity(
                                        item.meal.id, 1),
                                    icon: const Icon(
                                        Icons.add_circle_outline_rounded,
                                        color: AppTheme.primary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Coupon input
                  const Text(
                    'كوبون الخصم',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _couponCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            hintText: 'مثال: YALLA10',
                            prefixIcon: Icon(Icons.local_offer_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 110,
                        child: ElevatedButton(
                          onPressed: _checkingCoupon ? null : _applyCoupon,
                          child: _checkingCoupon
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('تطبيق'),
                        ),
                      ),
                    ],
                  ),
                  if (state.appliedCoupon != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 16, color: AppTheme.success),
                          const SizedBox(width: 6),
                          Text(
                            'مطبق: ${state.appliedCoupon!.code} (-${state.appliedCoupon!.discountPercent}%)',
                            style: const TextStyle(
                              color: AppTheme.success,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          TextButton(
                            onPressed: state.removeCoupon,
                            child: const Text('إزالة'),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  // Map picker
                  const Text(
                    'حدد موقع التوصيل على الخريطة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'اضغط على الخريطة لتعديل نقطة التسليم بدقة.',
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.inkSecondary),
                  ),
                  const SizedBox(height: 8),
                  TrackingMapWidget(
                    height: 200,
                    pickedPoint: _deliveryPoint,
                    onTapLocation: (point) =>
                        setState(() => _deliveryPoint = point),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _addressCtrl,
                    decoration: const InputDecoration(
                      labelText: 'تفاصيل العنوان',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم الهاتف للتواصل المباشر',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظات للمطعم أو السائق (اختياري)',
                      prefixIcon: Icon(Icons.note_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Payment Method (COD Only)
                  Card(
                    color: AppTheme.successSoft,
                    child: const ListTile(
                      leading: Icon(Icons.payments_rounded,
                          color: AppTheme.success),
                      title: Text(
                        'الدفع عند الاستلام فقط',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text('ادفع نقداً لعامل التوصيل عند وصول طلبك.'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Totals
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          _SummaryRow(
                              label: 'المجموع الفرعي',
                              value: AppConfig.formatPrice(state.cartSubtotal)),
                          const SizedBox(height: 6),
                          _SummaryRow(
                              label: 'رسوم التوصيل',
                              value:
                                  AppConfig.formatPrice(state.cartDeliveryFee)),
                          if (state.cartDiscount > 0) ...[
                            const SizedBox(height: 6),
                            _SummaryRow(
                              label: 'الخصم',
                              value:
                                  '-${AppConfig.formatPrice(state.cartDiscount)}',
                              valueColor: AppTheme.success,
                            ),
                          ],
                          const Divider(height: 20),
                          _SummaryRow(
                            label: 'الإجمالي للدفع',
                            value: AppConfig.formatPrice(state.cartTotal),
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: _placing ? null : _submitOrder,
                    icon: _placing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.check_circle_rounded),
                    label: Text(
                      _placing
                          ? 'جاري إرسال الطلب...'
                          : 'تأكيد الطلب • ${AppConfig.formatPrice(state.cartTotal)}',
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            fontSize: bold ? 15.5 : 13.5,
            color: bold ? AppTheme.ink : AppTheme.inkSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            fontSize: bold ? 16.5 : 14,
            color: valueColor ?? (bold ? AppTheme.primary : AppTheme.ink),
          ),
        ),
      ],
    );
  }
}
