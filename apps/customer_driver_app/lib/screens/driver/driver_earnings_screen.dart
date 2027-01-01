import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';

/// Driver earnings, rating, loyalty tier and payout requests (min 200 MAD).
class DriverEarningsScreen extends StatefulWidget {
  const DriverEarningsScreen({super.key});

  @override
  State<DriverEarningsScreen> createState() => _DriverEarningsScreenState();
}

class _DriverEarningsScreenState extends State<DriverEarningsScreen> {
  bool _requesting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppState>().refreshDriverFinance();
    });
  }

  String _fmtDate(DateTime? dt) {
    if (dt == null) return '';
    final l = dt.toLocal();
    return '${l.year}/${l.month.toString().padLeft(2, '0')}/${l.day.toString().padLeft(2, '0')} • ${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _requestPayout(DriverFinance finance) async {
    if (_requesting) return;
    if (!context.read<ConnectivityService>().ensureOnline(context)) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.tr('طلب تسليم الأرباح')),
        content: Text(
          AppStrings.tr(
            'سيتم إرسال طلب لتسليم كل أرباحك المتاحة ({0}) إلى الإدارة. سيتم التواصل معك لتسليم المبلغ نقداً أو تحويلاً بنكياً.',
            [AppConfig.formatPrice(finance.available)],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.tr('ليس الآن')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppStrings.tr('تأكيد الطلب')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _requesting = true);
    try {
      await context.read<AppState>().requestDriverPayout();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr('تم إرسال طلب تسليم الأرباح بنجاح. سيتم مراجعته من طرف الإدارة.'),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final finance = state.driverFinance ?? const DriverFinance();
    final payouts = state.driverPayouts;
    final reviews = state.driverReviews;
    final hasPending = finance.pendingPayout > 0;
    final canRequest = finance.eligible && !hasPending && !_requesting;

    final nextTarget = finance.nextTierDeliveries;
    final progress = nextTarget <= 0
        ? 1.0
        : (finance.completedDeliveries / nextTarget).clamp(0.0, 1.0);
    final isTopTier = finance.completedDeliveries >= 100;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr('أرباحي وتقييمي')),
        actions: [
          IconButton(
            onPressed: state.refreshDriverFinance,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshDriverFinance,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Available balance hero
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0E7A4B), AppTheme.success],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_rounded,
                          color: Colors.white, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        AppStrings.tr('الرصيد المتاح للتسليم'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppConfig.formatPrice(finance.available),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 30,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasPending
                        ? AppStrings.tr('يوجد طلب تسليم قيد المراجعة ({0}).', [
                            AppConfig.formatPrice(finance.pendingPayout),
                          ])
                        : (finance.available >= finance.minPayout
                            ? AppStrings.tr(
                                'وصلت للحد الأدنى ({0}). يمكنك طلب تسليم أرباحك الآن.',
                                [AppConfig.formatPrice(finance.minPayout)],
                              )
                            : AppStrings.tr(
                                'يمكنك طلب تسليم أرباحك عند بلوغ {0}. المتبقي: {1}.',
                                [
                                  AppConfig.formatPrice(finance.minPayout),
                                  AppConfig.formatPrice(finance.remainingToPayout),
                                ],
                              )),
                    style: TextStyle(
                      color: Colors.white.withAlpha(235),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0E7A4B),
                        disabledBackgroundColor: Colors.white.withAlpha(120),
                      ),
                      onPressed: canRequest
                          ? () => _requestPayout(finance)
                          : null,
                      icon: _requesting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.payments_rounded),
                      label: Text(
                        hasPending
                            ? AppStrings.tr('طلب تسليم الأرباح قيد المراجعة')
                            : (finance.eligible
                                ? AppStrings.tr('طلب تسليم الأرباح ({0})', [
                                    AppConfig.formatPrice(finance.available),
                                  ])
                                : AppStrings.tr('يتطلب {0} على الأقل', [
                                    AppConfig.formatPrice(finance.minPayout),
                                  ])),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Stats grid
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.payments_rounded,
                    color: AppTheme.primary,
                    value: AppConfig.formatPrice(finance.totalEarned),
                    label: AppStrings.tr('إجمالي الأرباح'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    icon: Icons.local_shipping_rounded,
                    color: AppTheme.info,
                    value: '${finance.completedDeliveries}',
                    label: AppStrings.tr('توصيلات مكتملة'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.hourglass_top_rounded,
                    color: AppTheme.amber,
                    value: AppConfig.formatPrice(finance.pendingPayout),
                    label: AppStrings.tr('قيد التسليم'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    icon: Icons.verified_rounded,
                    color: AppTheme.success,
                    value: AppConfig.formatPrice(finance.paidOut),
                    label: AppStrings.tr('تم تسليمها'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Rating & loyalty rewards
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            color: AppTheme.amber, size: 22),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            AppStrings.tr('تقييمك ومكافآت الالتزام'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        RatingPill(
                          rating: finance.ratingAvg,
                          count: finance.ratingCount,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppTheme.softAmber(context),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            AppStrings.tr('المستوى: {0}', [finance.tierLabel]),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.amber,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (!isTopTier)
                          Text(
                            AppStrings.tr('{0} توصيلة للمستوى {1}', [
                              nextTarget,
                              finance.nextTierLabel,
                            ]),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: AppTheme.mutedSurface(context),
                        color: AppTheme.amber,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.tr(
                        'كلما زادت توصيلاتك وتقييماتك، ارتفع مستواك وحصلت على أولوية أكبر في الطلبات والمكافآت.',
                      ),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Payouts history
            Text(
              AppStrings.tr('سجل طلبات تسليم الأرباح'),
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (payouts.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    AppStrings.tr(
                      'لا توجد طلبات تسليم بعد. أرباحك تتراكم في رصيدك تلقائياً بعد كل توصيل مكتمل.',
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ),
              )
            else
              ...payouts.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: Icon(
                        p.isPaid
                            ? Icons.verified_rounded
                            : (p.isRejected
                                ? Icons.cancel_rounded
                                : Icons.hourglass_top_rounded),
                        color: p.isPaid
                            ? AppTheme.success
                            : (p.isRejected
                                ? AppTheme.accent
                                : AppTheme.amber),
                      ),
                      title: Text(
                        AppConfig.formatPrice(p.amount),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: Text(
                        [
                          p.statusLabel,
                          if (p.requestedAt != null) _fmtDate(p.requestedAt),
                          if (p.adminNote.trim().isNotEmpty)
                            AppStrings.tr('ملاحظة: {0}', [p.adminNote]),
                        ].join(' • '),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 14),
            // Recent reviews
            Text(
              AppStrings.tr('آخر تقييمات الزبناء'),
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (reviews.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    AppStrings.tr(
                      'لا توجد تقييمات بعد. التوصيل السريع والتعامل الحسن يرفعان تقييمك.',
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ),
              )
            else
              ...reviews.take(10).map(
                    (rev) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: RatingPill(rating: rev.rating.toDouble()),
                          title: Text(
                            rev.comment.trim().isEmpty
                                ? AppStrings.tr('تقييم بدون تعليق')
                                : rev.comment,
                            style: const TextStyle(fontSize: 13),
                          ),
                          subtitle: Text(
                            _fmtDate(rev.createdAt),
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                    ),
                  ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
