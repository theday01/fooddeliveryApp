import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';

/// Exclusive Referral Screen for Restaurant Partners (YALLA EAT Partner ONLY).
/// Rewards are never paid on signup; they move to 'awaiting_review' after the
/// invited restaurant completes its first delivered order and require Admin verification.
class PartnerReferralScreen extends StatelessWidget {
  const PartnerReferralScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();
    final user = state.user;
    final code = (user?.referralCode.trim().isNotEmpty ?? false)
        ? user!.referralCode.trim()
        : 'YE-${(user?.id ?? '000000').replaceAll('-', '').substring(0, 6).toUpperCase()}';
    final reward = state.platformSettings.referralRewardAmount;
    final credit = user?.referralCredit ?? 0.0;
    final referrals = state.referrals;

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.t('partner_referral_title'))),
      body: RefreshIndicator(
        onRefresh: state.refreshWallet,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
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
                    color: AppTheme.primary.withAlpha(65),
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
                    AppStrings.pick(
                      ar: 'اربح ${AppConfig.formatPrice(reward)} عن كل مطعم جديد!',
                      darija: 'ربح ${AppConfig.formatPrice(reward)} على كل محل جديد!',
                      fr: 'Gagnez ${AppConfig.formatPrice(reward)} par restaurant !',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.pick(
                      ar: 'هذه الميزة حصرية لأصحاب المطاعم الشركاء. تُراجع الدعوة من الإدارة وتُضاف المكافأة فقط بعد إنجاز المحل المدعو لأول مبيعة مُسلَّمة بنجاح.',
                      darija: 'هاد الميزة خاصة غير بأصحاب المحلات. كتراجع الإدارة الدعوة وكيدخل الصولد غير من بعد ما يسالي المحل المدعو أول بيعة بنجاح.',
                      fr: 'Réservé aux restaurants partenaires. Bonus versé uniquement après validation admin de la première commande livrée.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withAlpha(235),
                      fontSize: 12.8,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Code box + one-tap copy & share
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      AppStrings.pick(
                        ar: 'رمز الدعوة الخاص بمتجرك',
                        darija: 'كود الدعوة ديال المحل ديالك',
                        fr: 'Votre code de parrainage',
                      ),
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
                            label: Text(AppStrings.t('copy')),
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
                                AppStrings.tr('انضم بمتجرك إلى {0} بأسبوع مجاني، وعمولة {1}% على الوجبات فقط (التوصيل 100% للسائق)!\nرمز الدعوة: {2}\nhttps://yallaeat.app/invite/{3}', [AppConfig.partnerAppName, comm, code, code]),
                                subject: AppStrings.tr('دعوة للانضمام إلى {0}', [AppConfig.brandName]),
                              );
                            },
                            icon: const Icon(Icons.share_rounded, size: 18),
                            label: Text(AppStrings.t('share')),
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
                title: Text(
                  AppStrings.pick(
                    ar: 'مكافآت الدعوات المكتسبة',
                    darija: 'الصولد اللي ربحتي من الدعوات',
                    fr: 'Bonus de parrainage gagnés',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w800),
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

            Text(
              AppStrings.pick(
                ar: 'شروط التحقق من الدعوة (ضد التلاعب)',
                darija: 'شروط قبول الدعوة (ضد التلاعب)',
                fr: 'Conditions de validation (anti-fraude)',
              ),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StepLine(
                      numText: '1',
                      text: AppStrings.pick(
                        ar: 'يسجّل صاحب مطعم جديد في تطبيق الشركاء باستخدام رمز دعوتك.',
                        darija: 'يتسجّل صاحب محل جديد فابليكاسيون المطاعم بالكود ديالك.',
                        fr: 'Un nouveau restaurant s’inscrit avec votre code.',
                      ),
                    ),
                    const SizedBox(height: 8),
                    _StepLine(
                      numText: '2',
                      text: AppStrings.pick(
                        ar: 'لا تُحتسب المكافأة عند التحميل أو التسجيل فقط.',
                        darija: 'ما كتاخد والو غير بالتحميل ولا التسجيل.',
                        fr: 'Aucun bonus n’est accordé à la simple inscription.',
                      ),
                    ),
                    const SizedBox(height: 8),
                    _StepLine(
                      numText: '3',
                      text: AppStrings.pick(
                        ar: 'بعد إنجاز وتسليم أول طلبية، تتحقق الإدارة من مصداقية الطلب ثم تضيف المكافأة لرصيدك.',
                        darija: 'من بعد أول كوموند مسلّمة، كتراجعها الإدارة باش تتأكد وتزيدك الصولد.',
                        fr: 'Après la 1re commande livrée, l’admin vérifie et crédite votre solde.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            Text(
              '${AppStrings.pick(ar: 'المتاجر المدعوة', darija: 'المحلات اللي دعيتي', fr: 'Restaurants invités')} (${referrals.length})',
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (referrals.isEmpty)
              EmptyStateView(
                icon: Icons.group_add_outlined,
                title: AppStrings.pick(
                  ar: 'لم تدعُ أي متجر بعد',
                  darija: 'مازال ما دعيتي حتى محل',
                  fr: 'Aucun restaurant invité',
                ),
                subtitle: AppStrings.pick(
                  ar: 'شارك رمزك مع أصحاب المطاعم للبدء في كسب رصيد إضافي.',
                  darija: 'بارطاجي الكود مع أصحاب المحلات وبدا تربح الصولد.',
                  fr: 'Partagez votre code avec d’autres restaurants.',
                ),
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
                        r.restaurantName ?? AppStrings.tr('متجر جديد'),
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
