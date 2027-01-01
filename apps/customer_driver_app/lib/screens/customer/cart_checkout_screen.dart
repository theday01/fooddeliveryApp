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
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  late LatLng _deliveryPoint;
  bool _placing = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _phoneCtrl.text = state.user?.phone ?? '';
    _deliveryPoint = state.activeUserLocation;
    _addressCtrl.text = state.user?.defaultAddress ?? AppConfig.defaultCityName;
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    if (!context.read<ConnectivityService>().ensureOnline(
          context,
          message:
              AppStrings.tr('لا يوجد اتصال بالإنترنت. الاتصال ضروري لإتمام الطلب وإرساله للمطعم.'),
        )) {
      return;
    }

    final state = context.read<AppState>();
    final rest = state.cartRestaurant;
    if (rest != null) {
      final liveRest = state.findRestaurant(rest.id) ?? rest;
      if (!liveRest.canCoverOrderCommission(
        state.cartSubtotal,
        commissionPercent: state.platformSettings.commissionPercent,
      )) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.t('unavailable_store_msg')),
          ),
        );
        return;
      }
      if (!liveRest.isOpen) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(AppStrings.tr('عذراً، هذا المطعم أغلق مؤقتاً ولا يستقبل الطلبات الآن.'))),
        );
        return;
      }
    }

    final unavailable = state.unavailableCartItems;
    if (unavailable.isNotEmpty) {
      final names = unavailable.map((i) => i.meal.name).join('، ');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr(
              'عذراً، هذه الوجبات نفدت: {0}. احذفها من السلة ثم أعد المحاولة.',
              [names],
            ),
          ),
        ),
      );
      return;
    }

    if (_addressCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.tr('يرجى تحديد عنوان التوصيل'))),
      );
      return;
    }
    if (_phoneCtrl.text.trim().length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.tr('يرجى إدخال رقم هاتف للتواصل'))),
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
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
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
        title: Text(AppStrings.tr('السلة وإتمام الطلب')),
        actions: [
          if (state.cartItems.isNotEmpty)
            IconButton(
              onPressed: state.clearCart,
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: AppStrings.tr('إفراغ السلة'),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: state.cartItems.isEmpty
                ? EmptyStateView(
                    icon: Icons.shopping_bag_outlined,
                    title: AppStrings.tr('سلتك فارغة حالياً'),
                    subtitle: AppStrings.tr('تصفح المطاعم وأضف وجباتك المفضلة للطلب.'),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (state.cartRestaurant != null)
                          Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppTheme.softPrimary(context),
                                child: const Icon(Icons.storefront_rounded,
                                    color: AppTheme.primary),
                              ),
                              title: Text(
                                state.cartRestaurant!.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                              subtitle: Text(state.cartRestaurant!.address),
                            ),
                          ),
                        const SizedBox(height: 14),
                        Text(
                          AppStrings.tr('الوجبات المختارة'),
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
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
                                      imageUrl: item.meal.primaryImage,
                                      width: 62,
                                      height: 62,
                                      borderRadius: 12,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.meal.name,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700),
                                          ),
                                          Text(
                                            AppConfig.formatPrice(
                                                item.lineTotal),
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
                                          onPressed: () =>
                                              state.updateCartQuantity(
                                                  item.meal.id, -1),
                                          icon: const Icon(Icons
                                              .remove_circle_outline_rounded),
                                        ),
                                        Text(
                                          '${item.quantity}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800),
                                        ),
                                        IconButton(
                                          onPressed: () =>
                                              state.updateCartQuantity(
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
                        const SizedBox(height: 14),
                        // Smart Map Picker (GPS + Multi-dialect Search + Tap-to-pin)
                        Text(
                          AppStrings.tr('حدد موقع التوصيل بذكاء'),
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.tr('استخدم زر GPS، أو ابحث بالوصف أو المكان القريب بأي لهجة، أو اضغط على الخريطة.'),
                          style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary(context)),
                        ),
                        const SizedBox(height: 8),
                        SmartMapPicker(
                          initialPoint: _deliveryPoint,
                          initialAddress: _addressCtrl.text,
                          mapHeight: 220,
                          onChanged: (place) {
                            setState(() {
                              _deliveryPoint = place.point;
                              _addressCtrl.text = place.address;
                            });
                          },
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _addressCtrl,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('تفاصيل إضافية للعنوان (عمارة / شقة)'),
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('رقم الهاتف للتواصل المباشر'),
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _notesCtrl,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr('ملاحظات للمطعم أو السائق (اختياري)'),
                            prefixIcon: Icon(Icons.note_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          color: AppTheme.softSuccess(context),
                          child: ListTile(
                            leading: Icon(Icons.payments_rounded,
                                color: AppTheme.success),
                            title: Text(
                              AppStrings.tr('الدفع عند الاستلام فقط'),
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle:
                                Text(AppStrings.tr('ادفع نقداً لعامل التوصيل عند وصول طلبك.')),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                _SummaryRow(
                                    label: AppStrings.tr('المجموع الفرعي'),
                                    value: AppConfig.formatPrice(
                                        state.cartSubtotal)),
                                const SizedBox(height: 6),
                                _SummaryRow(
                                    label: AppStrings.tr('رسوم التوصيل'),
                                    value: AppConfig.formatPrice(
                                        state.cartDeliveryFee)),
                                const Divider(height: 20),
                                _SummaryRow(
                                  label: AppStrings.tr('الإجمالي للدفع'),
                                  value: AppConfig.formatPrice(state.cartTotal),
                                  bold: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (state.isRamadanActive) ...[
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.nights_stay_rounded,
                                        color: Color(0xFFD97706),
                                        size: 20,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        AppStrings.tr('طلب مسبق لرمضان (اختياري)'),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: GlobalMealCatalog.ramadanSlots
                                        .map((slot) {
                                      final sel =
                                          state.selectedRamadanSlot == slot;
                                      return ChoiceChip(
                                        selected: sel,
                                        onSelected: (_) =>
                                            state.setRamadanPreorderSlot(
                                          sel ? null : slot,
                                        ),
                                        label: Text(
                                          slot,
                                          style: const TextStyle(fontSize: 11.5),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (state.cartRestaurant != null &&
                            !(state
                                        .findRestaurant(
                                            state.cartRestaurant!.id)
                                        ?.canCoverOrderCommission(
                                          state.cartSubtotal,
                                          commissionPercent: state
                                              .platformSettings
                                              .commissionPercent,
                                        ) ??
                                    state.cartRestaurant!
                                        .canCoverOrderCommission(
                                      state.cartSubtotal,
                                      commissionPercent: state
                                          .platformSettings.commissionPercent,
                                    )))
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.softAccent(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.accent.withAlpha(90),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.info_outline_rounded,
                                  color: AppTheme.accent,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    AppStrings.t('unavailable_store_msg'),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (state.unavailableCartItems.isNotEmpty) ...[
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.softAccent(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.accent.withAlpha(90),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.block_rounded,
                                        color: AppTheme.accent, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        AppStrings.tr(
                                          'بعض الوجبات نفدت من المطعم. احذفها من السلة لإتمام الطلب:',
                                        ),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.accent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ...state.unavailableCartItems.map(
                                  (item) => Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '• ${item.meal.name}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => state
                                            .removeCartItem(item.meal.id),
                                        child: Text(
                                          AppStrings.tr('حذف من السلة'),
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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
                                ? AppStrings.tr('جاري إرسال الطلب...')
                                : AppStrings.tr('تأكيد الطلب • {0}', [AppConfig.formatPrice(state.cartTotal)]),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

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
            color: bold
                ? AppTheme.textPrimary(context)
                : AppTheme.textSecondary(context),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            fontSize: bold ? 16.5 : 14,
            color: bold ? AppTheme.primary : AppTheme.textPrimary(context),
          ),
        ),
      ],
    );
  }
}
