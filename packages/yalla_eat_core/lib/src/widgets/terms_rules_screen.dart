import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../models/user_profile.dart';
import '../services/locale_controller.dart';

/// Dedicated "القوانين" (Rules, Terms & Usage Policy) screen shown from Settings.
/// Tailors rules cleanly per account type (Customer, Driver, Restaurant Partner)
/// and states the wallet refund policy & timeframe upfront from rule #1.
class TermsAndRulesScreen extends StatelessWidget {
  const TermsAndRulesScreen({
    super.key,
    required this.role,
    this.commissionPercent = AppConfig.defaultCommissionPercent,
    this.minDeliveryFee = AppConfig.minDeliveryFee,
    this.lowBalanceAlert = AppConfig.minRestaurantActiveBalance,
    this.minTopUpAmount = AppConfig.minTopUpAmount,
    this.maxCancellations = 5,
    this.supportWhatsApp = AppConfig.defaultSupportWhatsApp,
  });

  final UserRole role;
  final double commissionPercent;
  final double minDeliveryFee;
  final double lowBalanceAlert;
  final double minTopUpAmount;
  final int maxCancellations;
  final String supportWhatsApp;

  String get _roleBadge => switch (role) {
        UserRole.customer => AppStrings.pick(
            ar: 'حساب زبون',
            darija: 'كونط كليان',
            fr: 'Compte client',
          ),
        UserRole.driver => AppStrings.pick(
            ar: 'حساب عامل توصيل',
            darija: 'كونط ليفرور',
            fr: 'Compte livreur',
          ),
        UserRole.restaurant => AppStrings.pick(
            ar: 'حساب مطعم / شريك',
            darija: 'كونط ريستو / شريك',
            fr: 'Compte restaurant',
          ),
      };

  @override
  Widget build(BuildContext context) {
    final comm = commissionPercent.toStringAsFixed(0);
    final minDel = minDeliveryFee.toStringAsFixed(0);
    final alertAmt = lowBalanceAlert.toStringAsFixed(0);
    final topUp = minTopUpAmount.toStringAsFixed(0);

    final sections = _buildSections(
      comm: comm,
      minDel: minDel,
      alertAmt: alertAmt,
      topUp: topUp,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.pick(
            ar: 'القوانين والشروط',
            darija: 'القوانين والشروط',
            fr: 'Conditions & Règles',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.cardColor(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.borderColor(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.softPrimary(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.gavel_rounded,
                        color: AppTheme.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.pick(
                              ar: 'شروط استخدام ${AppConfig.brandName}',
                              darija: 'قوانين استعمال ${AppConfig.brandName}',
                              fr: 'Règles d’utilisation ${AppConfig.brandName}',
                            ),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _roleBadge,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  AppStrings.pick(
                    ar: 'باستخدامك للتطبيق فإنك توافق بوضوح على القوانين المنظمة لنوع حسابك لحماية حقوق الزبون، عامل التوصيل، وصاحب المطعم.',
                    darija: 'فاش كتستعمل التطبيق، كتكون موافق على هاد القوانين اللي كتحمي الحق ديال الكليان، الليفرور، وصاحب المحل.',
                    fr: 'En utilisant l’application, vous acceptez les règles applicables à votre type de compte afin de protéger toutes les parties.',
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.55,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Rule #1 UPFRONT: Wallet Refund Policy & Timeframe
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.softAmber(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.amber.withAlpha(110)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: AppTheme.amber,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.pick(
                          ar: 'القاعدة الأولى: سياسة استرجاع الرصيد والمدة',
                          darija: 'القاعدة الأولى: واش الصولد كيترجع وفشحال ديال الوقت؟',
                          fr: 'Règle n°1 : Remboursement du solde et délai',
                        ),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.amber,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  AppStrings.pick(
                    ar: '• الرصيد المودَع في المحفظة مخصص حصرياً لاقتطاع عمولات الطلبات ولا يُسحب نقداً أثناء استمرار النشاط العادي.\n'
                        '• نعم، يُسترجع الرصيد المتبقي في حالتين فقط: (1) إغلاق حساب المطعم نهائياً بعد تسوية جميع الطلبات المعلقة، أو (2) تحويل مكرر / خطأ بنكي مُثبَت بوصل رسمي.\n'
                        '• المدة الزمنية للاسترجاع: يتم تحويل المبلغ المستحق بنكياً خلال 7 إلى 14 يوم عمل من تاريخ قبول الطلب والتحقق من الهوية والوصل البنكي.\n'
                        '• الرصيد الترويجي، الأسبوع المجاني، ومكافآت الدعوات غير قابلة للاسترجاع نقداً تحت أي ظرف.',
                    darija: '• الصولد اللي كيتشارجا فالمحفظة مخصص غير لاقتطاع عمولة الكوموندات وما كيتجبدش كاش ونتا باقي خدام.\n'
                        '• واش كيترجع؟ نعم، كيرجع الصولد اللي بقى غير فجوج حالات: (1) يلا سديتي الكونط ديال المحل نهائياً ومن بعد ما يتسواو كاع الكوموندات اللي باقين، ولا (2) يلا وقع تحويل مضوبل / غلط بنكي مبيّن بالوصل.\n'
                        '• فشحال ديال الوقت؟ التحويل البنكي كيوصل فـ 7 حتى 14 يوم عمل من بعد ما كتأكد الإدارة الوصل والهوية.\n'
                        '• الأسبوع المجاني ومكافآت الدعوات والهدايا ما كيترجعوش فلوس كاش نهائياً.',
                    fr: '• Le solde prépayé sert uniquement au prélèvement des commissions et n’est pas retirable en espèces pendant l’activité normale.\n'
                        '• Remboursement possible uniquement en cas de : (1) fermeture définitive du compte après règlement de toutes les commandes en cours, ou (2) double virement / erreur bancaire prouvée par reçu.\n'
                        '• Délai de remboursement : 7 à 14 jours ouvrables par virement bancaire après validation de la demande et de l’identité.\n'
                        '• Les crédits promotionnels, l’essai gratuit et les bonus de parrainage ne sont jamais remboursables en espèces.',
                  ),
                  style: TextStyle(
                    fontSize: 12.8,
                    height: 1.65,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          ...sections.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(s.icon, color: s.color, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.title,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...s.points.map(
                        (p) => Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                margin:
                                    const EdgeInsets.only(top: 7, left: 8, right: 2),
                                decoration: BoxDecoration(
                                  color: s.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  p,
                                  style: TextStyle(
                                    fontSize: 12.8,
                                    height: 1.55,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Support Footer
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.support_agent_rounded, color: AppTheme.info),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppStrings.pick(
                        ar: 'لأي استفسار قانوني أو طلب استرجاع رصيد، تواصل معنا عبر واتساب الدعم: $supportWhatsApp',
                        darija: 'يلا عندك شي سؤال ولا بغيتي تطلب استرجاع الصولد، تواصل معنا فواتساب الدعم: $supportWhatsApp',
                        fr: 'Pour toute question ou demande de remboursement : WhatsApp support $supportWhatsApp',
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary(context),
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            AppStrings.pick(
              ar: 'الإصدار v${AppConfig.appVersion} • جميع الحقوق محفوظة لـ ${AppConfig.brandName}',
              darija: 'الإصدار v${AppConfig.appVersion} • ${AppConfig.brandName}',
              fr: 'Version v${AppConfig.appVersion} • ${AppConfig.brandName}',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  List<_RuleSection> _buildSections({
    required String comm,
    required String minDel,
    required String alertAmt,
    required String topUp,
  }) {
    if (role == UserRole.restaurant) {
      return [
        _RuleSection(
          icon: Icons.percent_rounded,
          color: AppTheme.primary,
          title: AppStrings.pick(
            ar: 'العمولة والفترة المجانية والرصيد',
            darija: 'العمولة والأسبوع المجاني والصولد',
            fr: 'Commission, essai gratuit et solde',
          ),
          points: [
            AppStrings.pick(
              ar: 'أسبوع مجاني (7 أيام) لاستقبال الطلبات لجميع المطاعم الجديدة.',
              darija: 'عندك سيمانة فابور (7 أيام) باش تجرب التطبيق وتستقبل الكوموندات.',
              fr: '7 jours d’essai gratuit pour recevoir des commandes.',
            ),
            AppStrings.pick(
              ar: 'نسبة العمولة $comm% تُحتسب على ثمن الوجبات فقط (بعد الخصم)، ولا تشمل ثمن التوصيل إطلاقاً.',
              darija: 'العمولة $comm% كتحسب غير على ثمن الماكلة (من بعد البرومو)، وما كتقيسش ثمن الليفريزون.',
              fr: 'Commission de $comm% appliquée uniquement au sous-total des plats, jamais sur la livraison.',
            ),
            AppStrings.pick(
              ar: 'ثمن التوصيل لا يقل عن $minDel د.م ويذهب بالكامل (100%) لعامل التوصيل.',
              darija: 'أقل ثمن لليفريزون هو $minDel د.م وكيمشي كامل 100% لليفرور بلا نقصان.',
              fr: 'Frais de livraison minimum de $minDel MAD reversés intégralement (100%) au livreur.',
            ),
            AppStrings.pick(
              ar: 'أقل مبلغ لتعبئة الرصيد هو $topUp د.م مع إرفاق صورة وصل التحويل البنكي (إجباري).',
              darija: 'أقل شارج ديال الصولد هو $topUp د.م ولازم تصوّر ولا ترفق الوصل البنكي.',
              fr: 'Montant minimum de recharge : $topUp MAD avec justificatif obligatoire.',
            ),
            AppStrings.pick(
              ar: 'يصلك تنبيه عند وصول رصيدك إلى $alertAmt د.م أو أقل. لا تُقبل طلبات جديدة إذا كان رصيدك أقل من عمولة الطلب، مع بقاء إضافة وتعديل الوجبات مفعّلاً.',
              darija: 'كيجيك تنبيه ملي الصولد كيوصل لـ $alertAmt د.م ولا قل، وما كتقبلش كوموند جديدة يلا كان الصولد قل من العمولة ديالها.',
              fr: 'Alerte dès $alertAmt MAD. Aucune nouvelle commande n’est acceptée si le solde est inférieur à la commission due.',
            ),
            AppStrings.pick(
              ar: 'يظهر لك سجل اقتطاعات شفاف يتضمن رقم الطلب، ثمن الوجبات، نسبة العمولة، والمبلغ المخصوم بالضبط.',
              darija: 'سجل الصولد كيبين ليك بوضوح رقم الكوموند، ثمن الماكلة، النسبة $comm%، وشحال تقطع.',
              fr: 'Journal transparent affichant numéro de commande, sous-total, taux ($comm%) et montant prélevé.',
            ),
          ],
        ),
        _RuleSection(
          icon: Icons.gavel_rounded,
          color: AppTheme.accent,
          title: AppStrings.pick(
            ar: 'سياسة الإلغاء والحظر وحماية المنصة',
            darija: 'قوانين الإلغاء والبلوك',
            fr: 'Politique d’annulation et suspension',
          ),
          points: [
            AppStrings.pick(
              ar: 'يجب ذكر سبب واضح عند إلغاء أي طلب، وتُسجّل جميع الإلغاءات لمراجعة الإدارة.',
              darija: 'أي كوموند تلغات خاصك تحدد السبب، وكيتسجل باش تشوفو الإدارة.',
              fr: 'Un motif clair est obligatoire pour toute annulation de commande.',
            ),
            AppStrings.pick(
              ar: 'الحد الأقصى هو $maxCancellations إلغاءات خلال آخر 30 يوماً؛ تجاوز الحد يؤدي إلى حظر الحساب تلقائياً حمايةً للمنصة من التلاعب.',
              darija: 'الحد الأقصى هو $maxCancellations إلغاءات فآخر 30 يوم، ومن بعد كيتبلوكا الكونط تلقائياً.',
              fr: 'Maximum $maxCancellations annulations sur 30 jours glissants avant suspension automatique.',
            ),
            AppStrings.pick(
              ar: 'الالتزام بصور حقيقية للوجبات، أسعار واضحة مطابقة للمحل، وتحديث حالة «نفد / غير متاح» عند انتهاء أي وجبة.',
              darija: 'خاص تصاور الماكلة والأثمنة يكونو حقيقيين، وتدير «سالات / ما بقاتش» لأي وجبة تقاضات.',
              fr: 'Les photos et prix doivent être exacts ; masquez immédiatement tout plat épuisé.',
            ),
          ],
        ),
        _RuleSection(
          icon: Icons.verified_user_outlined,
          color: AppTheme.success,
          title: AppStrings.pick(
            ar: 'الدعوات والمكافآت والخصوصية',
            darija: 'الدعوات والخصوصية',
            fr: 'Parrainage et confidentialité',
          ),
          points: [
            AppStrings.pick(
              ar: 'لا تُحتسب مكافأة الدعوة بمجرد التسجيل؛ بل بعد أن ينجز المتجر المدعو أول مبيعة مُسلَّمة وتتحقق منها الإدارة ضد التلاعب.',
              darija: 'مكافأة الدعوة ما كتعطاش غير بالتسجيل، خاص المحل يسالي أول بيعة وتراجعها الإدارة باش ما يكونش نصب.',
              fr: 'La prime de parrainage est versée uniquement après validation par l’admin de la première commande livrée.',
            ),
            AppStrings.pick(
              ar: 'يُمنع إنشاء حسابات وهمية أو دعوة النفس أو استغلال بيانات الزبناء خارج إطار تنفيذ الطلب.',
              darija: 'ممنوع الكونطات الوهمية ولا تستعمل أرقام الكليان خارج الخدمة ديال الكوموند.',
              fr: 'Les comptes fictifs, l’auto-parrainage et tout usage détourné des données clients sont interdits.',
            ),
          ],
        ),
      ];
    }

    if (role == UserRole.driver) {
      return [
        _RuleSection(
          icon: Icons.payments_outlined,
          color: AppTheme.success,
          title: AppStrings.pick(
            ar: 'أجرة التوصيل والمستحقات المالية',
            darija: 'ثمن الليفريزون والفلوس ديالك',
            fr: 'Revenus et frais de livraison',
          ),
          points: [
            AppStrings.pick(
              ar: 'تحصل على 100% من ثمن التوصيل دون أي اقتطاع أو عمولة، ولا يقل ثمن التوصيل عن $minDel د.م.',
              darija: 'ثمن الليفريزون كيبقى لك كامل 100% بلا حتى اقتطاع، وما كيقلش على $minDel د.م.',
              fr: 'Vous conservez 100% des frais de livraison (minimum $minDel MAD), sans aucune commission.',
            ),
            AppStrings.pick(
              ar: 'يتم تحصيل مبلغ الطلب نقداً عند الاستلام (COD) ومطابقته بدقة مع الفاتورة داخل التطبيق.',
              darija: 'كتخلص الكوموند كاش عند التسليم وتأكد ديما من المجموع اللي فالتطبيق.',
              fr: 'Encaissez le montant exact indiqué dans l’application (paiement à la livraison).',
            ),
          ],
        ),
        _RuleSection(
          icon: Icons.delivery_dining_rounded,
          color: AppTheme.primary,
          title: AppStrings.pick(
            ar: 'قواعد استلام وتسليم الطلبات',
            darija: 'قوانين التوصيل ورمز OTP',
            fr: 'Règles de livraison et code OTP',
          ),
          points: [
            AppStrings.pick(
              ar: 'عند قبول أي طلب يصبح حصرياً لك ولا يمكن لسائق آخر التعامل معه.',
              darija: 'ملي كتقبل شي كوموند كتولي ديالك بوحدك وما كيقدرش شي ليفرور آخر ياخدها.',
              fr: 'Toute commande acceptée vous est exclusivement réservée.',
            ),
            AppStrings.pick(
              ar: 'يجب تأكيد التسليم عبر رمز OTP من الزبون (4 أرقام) أو التأكيد المشترك؛ وفي حال عدم التأكيد يُغلق الطلب تلقائياً بعد 24 ساعة ما لم يعترض الزبون.',
              darija: 'باش تسالي التوصيل، خذ كود OTP من الكليان (4 أرقام) ولا أكّدو بجوج؛ إلا ما أكدش كتتسد تلقائياً بعد 24 ساعة يلا ما دارش اعتراض.',
              fr: 'Confirmez la livraison par le code OTP du client ou confirmation mutuelle (clôture auto après 24h sans litige).',
            ),
            AppStrings.pick(
              ar: 'يُمنع إلغاء الطلبات بعد الاستلام إلا لظرف قاهر مع تحديد السبب والتبليغ الفوري.',
              darija: 'ما تلغيش الكوموند من بعد ما تهزها إلا لظرف طارئ ومع توضيح السبب.',
              fr: 'Ne pas annuler une commande récupérée sauf urgence justifiée.',
            ),
          ],
        ),
        _RuleSection(
          icon: Icons.shield_outlined,
          color: AppTheme.info,
          title: AppStrings.pick(
            ar: 'السلامة والأخلاق وحسابات الشركاء',
            darija: 'الاحترام والسلامة والخصوصية',
            fr: 'Sécurité et respect',
          ),
          points: [
            AppStrings.pick(
              ar: 'التعامل باحترافية مع الزبناء والمطاعم والحفاظ على سلامة ونظافة الوجبات أثناء النقل.',
              darija: 'تعامل مزيان وبأدب مع الكليان وأصحاب المحلات وحافظ على الماكلة سخونة ونقية.',
              fr: 'Adoptez une attitude respectueuse et préservez l’état des plats.',
            ),
            AppStrings.pick(
              ar: 'عدم مشاركة أرقام أو عناوين الزبناء مع أي جهة خارجية؛ أي مخالفة أو تلاعب قد يؤدي لإيقاف الحساب نهائياً.',
              darija: 'ممنوع تشارك نمرة ولا عنوان الكليان مع شي حد؛ وأي تلاعب كيأدي لتوقيف الكونط.',
              fr: 'Les coordonnées des clients sont confidentielles. Toute fraude entraîne une suspension définitive.',
            ),
          ],
        ),
      ];
    }

    // Customer
    return [
      _RuleSection(
        icon: Icons.shopping_bag_outlined,
        color: AppTheme.primary,
        title: AppStrings.pick(
          ar: 'الطلبات والدفع عند الاستلام',
          darija: 'الكوموندات والخلاص عند التسليم',
          fr: 'Commandes et paiement',
        ),
        points: [
          AppStrings.pick(
            ar: 'جميع الطلبات تُدفع نقداً عند الاستلام (COD)، ويُعرض السعر النهائي شاملاً أجرة التوصيل (الحد الأدنى $minDel د.م) قبل التأكيد.',
            darija: 'الخلاص كيكون كاش فاش كتوصلك الماكلة، والمجموع كامل مع الليفريزون (أقل ثمن $minDel د.م) كيبان لك قبل ما تأكّد.',
            fr: 'Paiement en espèces à la livraison. Le total incluant la livraison (min. $minDel MAD) est affiché avant validation.',
          ),
          AppStrings.pick(
            ar: 'يرجى تحديد العنوان بدقة وإبقاء رقم هاتفك متاحاً بعد تأكيد الطلب لضمان وصول المندوب بسرعة.',
            darija: 'حدد العنوان مزيان وخلي التليفون ديالك شاعل باش الليفرور يوصلك دغيا.',
            fr: 'Indiquez une adresse précise et restez joignable par téléphone après la commande.',
          ),
          AppStrings.pick(
            ar: 'الطلب المسبق في رمضان يُحضر ويُسلّم حسب الفترة الزمنية التي اخترتها.',
            darija: 'الكوموند المسبق ديال رمضان كيتوجد وكيوصل فالوقت اللي ختاريتي.',
            fr: 'Les précommandes Ramadan sont livrées selon le créneau choisi.',
          ),
        ],
      ),
      _RuleSection(
        icon: Icons.verified_outlined,
        color: AppTheme.success,
        title: AppStrings.pick(
          ar: 'الاستلام ورمز الأمان OTP والاعتراض',
          darija: 'الاستلام وكود OTP والاعتراض',
          fr: 'Réception, code OTP et litiges',
        ),
        points: [
          AppStrings.pick(
            ar: 'احتفظ برمز التسليم (OTP) المكون من 4 أرقام ولا تعطه للسائق إلا بعد استلام كامل طلبك ومطابقته.',
            darija: 'خلي كود OTP (4 أرقام) عندك وما تعطيه لليفرور حتى توصل ليك الماكلة كاملة وتأكد منها.',
            fr: 'Ne communiquez votre code OTP qu’après réception complète de votre commande.',
          ),
          AppStrings.pick(
            ar: 'إذا لم تستلم طلبك، يمكنك الضغط على «لم أستلم طلبي — اعتراض» قبل مرور 24 ساعة لإيقاف الإغلاق التلقائي وإحالة الحالة للإدارة.',
            darija: 'يلا ما وصلاتكش الكوموند، دير «اعتراض» قبل 24 ساعة باش الإدارة توقف التأكيد وتراجع المشكل.',
            fr: 'En cas de non-réception, signalez un litige sous 24h pour bloquer la validation automatique.',
          ),
        ],
      ),
      _RuleSection(
        icon: Icons.gavel_rounded,
        color: AppTheme.accent,
        title: AppStrings.pick(
          ar: 'الإلغاء والتقييمات وحماية الحساب',
          darija: 'الإلغاء والتقييمات واستعمال الحساب',
          fr: 'Annulations, avis et bonne conduite',
        ),
        points: [
          AppStrings.pick(
            ar: 'يمكنك إلغاء الطلب مع ذكر السبب قبل بدء التحضير أو التوصيل؛ الإلغاءات المتكررة الوهمية قد تؤدي لتقييد الحساب.',
            darija: 'تقدر تلغي الكوموند قبل ما تبدا توجد مع ذكر السبب؛ الإلغاء الوهمي المتكرر يقدر يوقّف الكونط.',
            fr: 'Toute annulation abusivement répétée peut entraîner une restriction du compte.',
          ),
          AppStrings.pick(
            ar: 'التقييمات متاحة فقط بعد استلام الطلب ويجب أن تكون صادقة وبعيدة عن الإساءة.',
            darija: 'التقييم كيكون غير من بعد الاستلام وخاصو يكون صادق وباحترام.',
            fr: 'Les avis ne sont possibles qu’après livraison et doivent rester respectueux.',
          ),
          AppStrings.pick(
            ar: 'تخضع مكافآت دعوة الأصدقاء لمراجعة الإدارة ولا تُمنح إلا بعد أول مبيعة حقيقية للمتجر المدعو.',
            darija: 'مكافآت الدعوة كتراجعها الإدارة وما كتعطاش حتى يسالي المحل المدعو أول بيعة حقيقية.',
            fr: 'Les bonus de parrainage sont soumis à vérification après la première vente livrée.',
          ),
        ],
      ),
    ];
  }
}

class _RuleSection {
  const _RuleSection({
    required this.icon,
    required this.color,
    required this.title,
    required this.points,
  });

  final IconData icon;
  final Color color;
  final String title;
  final List<String> points;
}
