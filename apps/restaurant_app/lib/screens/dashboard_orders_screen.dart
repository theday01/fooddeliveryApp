import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';
import 'order_detail_screen.dart';
import 'partner_order_history_screen.dart';
import 'partner_shell.dart';

class DashboardOrdersScreen extends StatefulWidget {
  const DashboardOrdersScreen({super.key, this.onOpenWallet});

  final VoidCallback? onOpenWallet;

  @override
  State<DashboardOrdersScreen> createState() => _DashboardOrdersScreenState();
}

class _DashboardOrdersScreenState extends State<DashboardOrdersScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();
    final restaurant = state.restaurant;
    final needsTopUp = state.needsTopUp;
    final isBanned = state.isBanned;
    final inTrial = state.isInFreeTrial;
    final isOpen = restaurant?.isOpen ?? true;
    final statusText = isBanned
        ? AppStrings.tr('الحساب محظور — تواصل مع الدعم')
        : (needsTopUp
            ? AppStrings.tr('رصيد منخفض ({0}) — يرجى التعبئة', [AppConfig.formatPrice(state.walletBalance)])
            : (inTrial
                ? AppStrings.tr('فترة تجريبية مجانية ({0} يوم متبقٍ)', [state.trialDaysLeft])
                : (isOpen ? AppStrings.tr('مفتوح ويستقبل الطلبات') : AppStrings.tr('مغلق مؤقتاً'))));
    final statusColor = isBanned || needsTopUp
        ? AppTheme.accent
        : (inTrial
            ? AppTheme.info
            : (isOpen ? AppTheme.success : AppTheme.accent));

    final filtered = state.orders.where((o) {
      if (_filter == 'new') return o.status == OrderStatus.pending;
      if (_filter == 'preparing') {
        return o.status == OrderStatus.confirmed ||
            o.status == OrderStatus.preparing;
      }
      if (_filter == 'delivery') {
        return o.status == OrderStatus.readyForPickup ||
            o.status == OrderStatus.assigned ||
            o.status == OrderStatus.onTheWay ||
            o.status == OrderStatus.arrived;
      }
      if (_filter == 'done') return o.status == OrderStatus.delivered;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              restaurant?.name ?? AppConfig.partnerAppName,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            Text(
              statusText,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const PartnerOrderHistoryScreen(),
              ),
            ),
            icon: const Icon(Icons.history_rounded),
            tooltip: AppStrings.tr('سجل الطلبات المرجعي'),
          ),
          IconButton(
            onPressed: () => PartnerShell.showUsageGuide(context),
            icon: const Icon(Icons.help_outline_rounded),
            tooltip: AppStrings.tr('دليل الاستخدام'),
          ),
          IconButton(
            onPressed: state.loadPartnerData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.loadPartnerData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (state.platformSettings.isRamadanActive) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0A1430), Color(0xFF1E3266)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFF5B841).withAlpha(150),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.nights_stay_rounded,
                        color: Color(0xFFF5B841), size: 28),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.tr('موسم رمضان مفعّل الآن 🌙'),
                            style: TextStyle(
                              color: Color(0xFFF5B841),
                              fontWeight: FontWeight.w900,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            AppStrings.tr('أضف وجبات الإفطار والسحور والبوكسات العائلية من الكاتالوغ لتتصدر الطلب المسبق!'),
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (isBanned) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.softAccent(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.accent),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.block_rounded,
                            color: AppTheme.accent, size: 22),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AppStrings.tr('تم حظر حساب متجرك مؤقتاً'),
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 14.5,
                              color: AppTheme.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      restaurant?.banReason.isNotEmpty == true
                          ? restaurant!.banReason
                          : AppStrings.tr('تم حظر الحساب لتجاوز الحد الأقصى لإلغاء الطلبات ({0}).', [state.platformSettings.maxRestaurantCancellations]),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => CallService.openWhatsApp(
                        context,
                        state.platformSettings.supportWhatsApp,
                        message:
                            AppStrings.tr('السلام عليكم، تم حظر حساب مطعمي "{0}" وأرغب في مراجعة الحالة.', [restaurant?.name ?? '']),
                      ),
                      icon: const Icon(Icons.chat_rounded,
                          color: AppTheme.success),
                      label: Text(
                        AppStrings.tr('تواصل مع الدعم عبر واتساب'),
                        style: TextStyle(color: AppTheme.success),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (inTrial) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.softInfo(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.info.withAlpha(80)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.card_giftcard_rounded,
                        color: AppTheme.info, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AppStrings.tr('أنت تستمتع بالأسبوع المجاني! يتبقى لك {0} يوم. بعد انتهائه يجب تعبئة الرصيد (أقل مبلغ 100 د.م) للاستمرار في استقبال الطلبات.', [state.trialDaysLeft]),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.info,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (needsTopUp) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.softAccent(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.accent.withAlpha(95)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppTheme.accent,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AppStrings.tr('تنبيه: رصيدك منخفض ({0} أو أقل)', [AppConfig.formatPrice(state.platformSettings.minActiveBalance)]),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: AppTheme.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.tr('رصيدك الحالي {0} وصل إلى {1} أو أقل. لن يمكنك قبول أي طلب جديد إذا كان الرصيد أقل من عمولة الطلب ({2}% من ثمن الوجبات). يرجى التعبئة (أقل مبلغ {3}). يمكنك الاستمرار في إضافة وتعديل وجباتك بشكل طبيعي.', [AppConfig.formatPrice(state.walletBalance), AppConfig.formatPrice(state.platformSettings.minActiveBalance), state.platformSettings.commissionPercent.toStringAsFixed(0), AppConfig.formatPrice(state.platformSettings.minTopUpAmount)]),
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    if (widget.onOpenWallet != null) ...[
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accent,
                        ),
                        onPressed: widget.onOpenWallet,
                        icon: const Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 18,
                        ),
                        label: Text(AppStrings.tr('تعبئة الرصيد الآن')),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            // KPI Row
            Row(
              children: [
                Expanded(
                  child: _KpiCard(
                    icon: Icons.notifications_active_rounded,
                    color: AppTheme.amber,
                    label: AppStrings.tr('طلبات جديدة'),
                    value: '${state.pendingOrdersCount}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiCard(
                    icon: Icons.delivery_dining_rounded,
                    color: AppTheme.info,
                    label: AppStrings.tr('قيد التنفيذ'),
                    value: '${state.activeOrdersCount}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiCard(
                    icon: Icons.restaurant_menu_rounded,
                    color: AppTheme.primary,
                    label: AppStrings.tr('الوجبات'),
                    value: '${state.meals.length}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              color: AppTheme.softSuccess(context),
              child: ListTile(
                leading: const Icon(Icons.payments_rounded,
                    color: AppTheme.success, size: 28),
                title: Text(
                  AppStrings.tr('مبيعات الطلبات المسلمة'),
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                trailing: Text(
                  AppConfig.formatPrice(state.deliveredRevenue),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    color: AppTheme.success,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Filters
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterButton(
                    label: AppStrings.tr('الكل'),
                    selected: _filter == 'all',
                    onTap: () => setState(() => _filter = 'all'),
                  ),
                  _FilterButton(
                    label: AppStrings.tr('جديدة'),
                    selected: _filter == 'new',
                    onTap: () => setState(() => _filter = 'new'),
                  ),
                  _FilterButton(
                    label: AppStrings.tr('قيد التحضير'),
                    selected: _filter == 'preparing',
                    onTap: () => setState(() => _filter = 'preparing'),
                  ),
                  _FilterButton(
                    label: AppStrings.tr('في التوصيل'),
                    selected: _filter == 'delivery',
                    onTap: () => setState(() => _filter = 'delivery'),
                  ),
                  _FilterButton(
                    label: AppStrings.tr('مكتملة'),
                    selected: _filter == 'done',
                    onTap: () => setState(() => _filter = 'done'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              EmptyStateView(
                icon: Icons.inbox_outlined,
                title: AppStrings.tr('لا توجد طلبات في هذا القسم'),
                subtitle: AppStrings.tr('ستظهر طلبات الزبناء هنا فور إرسالها.'),
              )
            else
              ...filtered.map(
                (order) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _PartnerOrderCard(order: order),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PartnerOrderCard extends StatelessWidget {
  const _PartnerOrderCard({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final state = context.read<RestaurantState>();

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PartnerOrderDetailScreen(orderId: order.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.orderNumber,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  OrderStatusBadge(status: order.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.tr('{0} • {1} وجبات • {2}', [order.customerName ?? AppStrings.tr('زبون'), order.items.length, AppConfig.formatPrice(order.total)]),
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                order.items.map((i) => '${i.quantity}x ${i.mealName}').join(AppStrings.tr('، ')),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5),
              ),
              if (order.driverId != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.softInfo(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.delivery_dining_rounded,
                          size: 16, color: AppTheme.info),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          AppStrings.tr('السائق: {0}', [order.driverName ?? AppStrings.tr('مندوب التوصيل')]),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.info,
                          ),
                        ),
                      ),
                      if ((order.driverPhone ?? '').isNotEmpty)
                        InkWell(
                          onTap: () => CallService.callPhone(
                              context, order.driverPhone!),
                          child: const Icon(Icons.phone_rounded,
                              size: 18, color: AppTheme.info),
                        ),
                    ],
                  ),
                ),
              ],
              if (order.status == OrderStatus.pending) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () async {
                          if (!context
                              .read<ConnectivityService>()
                              .ensureOnline(context)) return;
                          if (!state.canCoverOrder(order)) {
                            final comm = state.commissionForOrder(order);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppStrings.tr('رصيدك ({0}) أقل من عمولة هذا الطلب ({1}). يرجى تعبئة الرصيد أولاً.', [AppConfig.formatPrice(state.walletBalance), AppConfig.formatPrice(comm)]),
                                ),
                              ),
                            );
                            return;
                          }
                          try {
                            await state.updateOrderStatus(
                              order.id,
                              OrderStatus.preparing,
                            );
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(ErrorTranslator.toArabic(e))),
                            );
                          }
                        },
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: Text(AppStrings.tr('قبول وبدء التحضير')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.accent,
                        side: const BorderSide(color: AppTheme.accent),
                        minimumSize: const Size(84, 44),
                      ),
                      onPressed: () async {
                        if (!context
                            .read<ConnectivityService>()
                            .ensureOnline(context)) return;
                        final maxCancels = state
                            .platformSettings.maxRestaurantCancellations;
                        final used = state.cancelCount;
                        final remaining =
                            (maxCancels - used).clamp(0, maxCancels);
                        final reason = await CancelOrderDialog.show(
                          context,
                          role: UserRole.restaurant,
                          warningText:
                              AppStrings.tr('تنبيه: لقد ألغيت {0} من أصل {1} طلبات مسموحة (يتبقى {2} قبل حظر الحساب تلقائياً).', [used, maxCancels, remaining]),
                        );
                        if (reason == null || !context.mounted) return;
                        try {
                          await state.cancelOrder(order.id, reason);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(AppStrings.tr('تم إلغاء الطلب وحفظ السبب.')),
                            ),
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(ErrorTranslator.toArabic(e))),
                          );
                        }
                      },
                      child: Text(AppStrings.tr('رفض')),
                    ),
                  ],
                ),
              ] else if (order.status == OrderStatus.confirmed ||
                  order.status == OrderStatus.preparing ||
                  order.status == OrderStatus.assigned) ...[
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.info,
                    minimumSize: const Size(double.infinity, 44),
                  ),
                  onPressed: () async {
                    if (!context
                        .read<ConnectivityService>()
                        .ensureOnline(context)) return;
                    try {
                      await state.updateOrderStatus(
                        order.id,
                        OrderStatus.readyForPickup,
                      );
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
                      );
                    }
                  },
                  icon: const Icon(Icons.delivery_dining_rounded, size: 18),
                  label: Text(
                    order.driverId != null
                        ? AppStrings.tr('الطلب جاهز — أبلغ السائق بالاستلام')
                        : AppStrings.tr('جاهز — إرسال لعمال التوصيل'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        selected: selected,
        onSelected: (_) => onTap(),
        label: Text(label),
      ),
    );
  }
}
