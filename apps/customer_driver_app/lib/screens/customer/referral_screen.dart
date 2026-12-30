import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../../app_state.dart';

class ReferralScreen extends StatelessWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    final code = (user?.referralCode.trim().isNotEmpty ?? false)
        ? user!.referralCode.trim()
        : 'YE-${(user?.id ?? '000000').replaceAll('-', '').substring(0, 6).toUpperCase()}';
    final reward = state.platformSettings.referralRewardAmount;
    final credit = user?.referralCredit ?? 0.0;
    final referrals = state.referrals;

    return Scaffold(
      appBar: AppBar(title: const Text('دعوة صديق (اربح رصيداً)')),
      body: RefreshIndicator(
        onRefresh: state.refreshUserData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Hero Card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryDark, AppTheme.primary],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withAlpha(70),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.card_giftcard_rounded,
                    color: Colors.white,
                    size: 46,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'اربح ${AppConfig.formatPrice(reward)} عن كل محل!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'شارك رمز دعوتك مع أصحاب المطاعم أو السناكات أو المقاهي. تُراجع الدعوة من الإدارة وتُضاف المكافأة فقط بعد أن يُنجز المحل المدعو أول مبيعة مُسلَّمة بنجاح.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withAlpha(235),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Code box
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'رمز الدعوة الخاص بك',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: AppTheme.softPrimary(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.primary.withAlpha(110),
                        ),
                      ),
                      child: SelectableText(
                        code,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: code),
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${AppStrings.t('copied')}: $code',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            label: const Text('نسخ الرمز'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              final comm = state
                                  .platformSettings.commissionPercent
                                  .toStringAsFixed(0);
                              Share.share(
                                'انضم بمتجرك إلى منصة ${AppConfig.brandName} بأسبوع مجاني، وعمولة $comm% على الوجبات فقط (ثمن التوصيل 100% للسائق)!\nاستخدم رمز الدعوة: $code\nhttps://yallaeat.app/invite/$code',
                                subject: 'دعوة للانضمام إلى ${AppConfig.brandName}',
                              );
                            },
                            icon: const Icon(Icons.share_rounded, size: 18),
                            label: const Text('مشاركة'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Earned Credit
            Card(
              color: AppTheme.softSuccess(context),
              child: ListTile(
                leading: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: AppTheme.success,
                  size: 30,
                ),
                title: const Text(
                  'مكافآت الدعوات المكتسبة',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                trailing: Text(
                  AppConfig.formatPrice(credit),
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.success,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),

            const Text(
              'شروط احتساب المكافأة',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    _StepLine(
                      numText: '1',
                      text: 'يسجّل صاحب المحل الجديد باستخدام رمز دعوتك.',
                    ),
                    SizedBox(height: 8),
                    _StepLine(
                      numText: '2',
                      text: 'لا تُحتسب المكافأة عند التحميل أو التسجيل فقط.',
                    ),
                    SizedBox(height: 8),
                    _StepLine(
                      numText: '3',
                      text:
                          'فور إنجاز المحل وتسليم أول طلبية بنجاح، تنتقل الدعوة لمراجعة الإدارة للتحقق ومنع التلاعب ثم تُضاف المكافأة لرصيدك!',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            Text(
              'المتاجر المدعوة (${referrals.length})',
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (referrals.isEmpty)
              const EmptyStateView(
                icon: Icons.group_add_outlined,
                title: 'لم تدعُ أي متجر بعد',
                subtitle: 'شارك رمزك مع أصدقائك من أصحاب المطاعم للبدء في الربح.',
              )
            else
              ...referrals.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: r.isRewarded
                            ? AppTheme.softSuccess(context)
                            : (r.isRejected
                                ? AppTheme.softAccent(context)
                                : AppTheme.softAmber(context)),
                        child: Icon(
                          r.isRewarded
                              ? Icons.check_circle_rounded
                              : (r.isRejected
                                  ? Icons.cancel_rounded
                                  : (r.isAwaitingReview
                                      ? Icons.verified_user_outlined
                                      : Icons.hourglass_top_rounded)),
                          color: r.isRewarded
                              ? AppTheme.success
                              : (r.isRejected
                                  ? AppTheme.accent
                                  : AppTheme.amber),
                        ),
                      ),
                      title: Text(
                        r.restaurantName ?? 'متجر جديد',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.arabicStatus,
                            style: TextStyle(
                              fontSize: 12,
                              color: r.isRewarded
                                  ? AppTheme.success
                                  : (r.isRejected
                                      ? AppTheme.accent
                                      : AppTheme.amber),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (r.adminNote.isNotEmpty)
                            Text(
                              r.adminNote,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary(context),
                              ),
                            ),
                        ],
                      ),
                      trailing: Text(
                        AppConfig.formatPrice(r.rewardAmount),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StepLine extends StatelessWidget {
  const _StepLine({required this.numText, required this.text});

  final String numText;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: AppTheme.primary,
          child: Text(
            numText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
