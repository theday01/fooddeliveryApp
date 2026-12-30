import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../models/user_profile.dart';
import '../services/locale_controller.dart';

/// Dedicated "القوانين والشروط" screen shown from Settings.
/// STRICTLY scoped per account role:
/// - Restaurant partners see restaurant commission, balance, refund (7–14 business days),
///   cancellation limit, and referral anti-fraud rules.
/// - Drivers see ONLY driver rules (100% delivery fee, atomic claim, OTP, COD, safety).
/// - Customers see ONLY customer rules (COD, OTP, 24h dispute, cancellations, honest reviews).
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
            ar: 'القوانين الخاصة بحساب الزبون فقط',
            darija: 'القوانين الخاصة بكونط الكليان فقط',
            fr: 'Règles réservées au compte client',
          ),
        UserRole.driver => AppStrings.pick(
            ar: 'القوانين الخاصة بحساب عامل التوصيل فقط',
            darija: 'القوانين الخاصة بكونط الليفرور فقط',
            fr: 'Règles réservées au compte livreur',
          ),
        UserRole.restaurant => AppStrings.pick(
            ar: 'القوانين الخاصة بحساب المطعم / الشريك فقط',
            darija: 'القوانين الخاصة بكونط الريستو / المحل فقط',
            fr: 'Règles réservées au compte restaurant',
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
        title: Text(AppStrings.t('terms_title')),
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
                              fr: 'Conditions ${AppConfig.brandName}',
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
                    ar: 'توضح هذه الصفحة حقوقك وواجباتك بدقة حسب نوع حسابك فقط دون خلطها بقوانين الأطراف الأخرى.',
                    darija: 'هاد الصفحة كتبين غير القوانين والواجبات اللي كتخص نوع الكونط ديالك بوحدو، بلا خلط مع الآخرين.',
                    fr: 'Cette page présente uniquement les droits et obligations liés à votre type de compte.',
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

          // Rule #1 UPFRONT: Wallet Refund Policy & Timeframe — ONLY for Restaurant Partner!
          if (role == UserRole.restaurant) ...[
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
                          '• واش كيترجع؟ نعم، كيرجع الصولد اللي بقى غير فجوج حالات: (1) يلا سديتي الكونط ديال المحل نهائياً ومن بعد ما يتسواو كاع الكوموندات، ولا (2) يلا وقع تحويل مضوبل / غلط بنكي مبيّن بالوصل.\n'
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
          ],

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
                                margin: const EdgeInsets.only(
                                  top: 7,
                                  left: 8,
                                  right: 2,
                                ),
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

          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.support_agent_rounded, color: AppTheme.info),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      role == UserRole.restaurant
                          ? AppStrings.pick(
                              ar: 'لأي استفسار أو طلب استرجاع رصيد، تواصل معنا عبر واتساب الدعم: $supportWhatsApp',
                              darija: 'يلا عندك شي سؤال ولا بغيتي تطلب استرجاع الصولد، تواصل معنا فواتساب الدعم: $supportWhatsApp',
                              fr: 'Pour toute question ou demande de remboursement : WhatsApp $supportWhatsApp',
                            )
                          : AppStrings.pick(
                              ar: 'لأي استفسار أو مساعدة، تواصل معنا عبر واتساب الدعم: $supportWhatsApp',
                              darija: 'يلا عندك شي سؤال ولا احتاجيتي مساعدة، تواصل معنا فواتساب الدعم: $supportWhatsApp',
                              fr: 'Pour toute question ou assistance : WhatsApp $supportWhatsApp',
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
            'v${AppConfig.appVersion} • ${AppConfig.brandName}',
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
              ar: 'أقل ثمن للتوصيل هو $minDel د.م ويذهب بالكامل (100%) لعامل التوصيل.',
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
            ar: 'سياسة الإلغاء والحظر وجودة القائمة',
            darija: 'قوانين الإلغاء والبلوك وجودة المينيو',
            fr: 'Annulations, suspension et qualité du menu',
          ),
          points: [
            AppStrings.pick(
              ar: 'يجب ذكر سبب واضح عند إلغاء أي طلب، وتُسجّل جميع الإلغاءات لمراجعة الإدارة.',
              darija: 'أي كوموند تلغات خاصك تحدد السبب، وكيتسجل باش تشوفو الإدارة.',
              fr: 'Un motif clair est obligatoire pour toute annulation de commande.',
            ),
            AppStrings.pick(
              ar: 'الحد الأقصى هو $maxCancellations إلغاءات خلال آخر 30 يوماً؛ تجاوز الحد يؤدي إلى حظر الحساب تلقائياً.',
              darija: 'الحد الأقصى هو $maxCancellations إلغاءات فآخر 30 يوم، ومن بعد كيتبلوكا الكونط تلقائياً.',
              fr: 'Maximum $maxCancellations annulations sur 30 jours glissants avant suspension automatique.',
            ),
            AppStrings.pick(
              ar: 'الالتزام بصور حقيقية للوجبات، أسعار واضحة، وتفعيل «نفد / غير متاح» فور انتهاء أي وجبة.',
              darija: 'خاص تصاور الماكلة والأثمنة يكونو حقيقيين، وتدير «سالات / ما بقاتش» لأي وجبة تقاضات.',
              fr: 'Photos et prix doivent être exacts ; masquez immédiatement tout plat épuisé.',
            ),
          ],
        ),
        _RuleSection(
          icon: Icons.verified_user_outlined,
          color: AppTheme.success,
          title: AppStrings.pick(
            ar: 'نظام دعوة المطاعم (حصري للشركاء)',
            darija: 'نظام الدعوة (حصري لأصحاب المحلات)',
            fr: 'Parrainage (réservé aux restaurants)',
          ),
          points: [
            AppStrings.pick(
              ar: 'لا تُحتسب مكافأة الدعوة بمجرد التسجيل؛ بل بعد أن ينجز المتجر المدعو أول مبيعة مُسلَّمة وتتحقق منها الإدارة ضد التلاعب.',
              darija: 'مكافأة الدعوة ما كتعطاش غير بالتسجيل، خاص المحل يسالي أول بيعة وتراجعها الإدارة باش ما يكونش نصب.',
              fr: 'La prime est versée uniquement après validation par l’admin de la première commande livrée.',
            ),
            AppStrings.pick(
              ar: 'يُمنع إنشاء حسابات وهمية أو دعوة النفس أو استغلال بيانات الزبناء خارج إطار تنفيذ الطلب.',
              darija: 'ممنوع الكونطات الوهمية ولا تستعمل أرقام الكليان خارج الخدمة ديال الكوموند.',
              fr: 'Les comptes fictifs, l’auto-parrainage et tout usage détourné des données sont interdits.',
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
            ar: 'أجرة التوصيل والتحصيل النقدي',
            darija: 'ثمن الليفريزون والخلاص كاش',
            fr: 'Revenus et encaissement',
          ),
          points: [
            AppStrings.pick(
              ar: 'تحصل على 100% من ثمن التوصيل دون أي اقتطاع، ولا يقل ثمن التوصيل عن $minDel د.م.',
              darija: 'ثمن الليفريزون كيبقى لك كامل 100% بلا حتى اقتطاع، وما كيقلش على $minDel د.م.',
              fr: 'Vous conservez 100% des frais de livraison (minimum $minDel MAD), sans commission.',
            ),
            AppStrings.pick(
              ar: 'يتم تحصيل مبلغ الطلب نقداً عند الاستلام (COD) ومطابقته بدقة مع الفاتورة داخل التطبيق.',
              darija: 'كتخلص الكوموند كاش عند التسليم وتأكد ديما من المجموع اللي فالتطبيق.',
              fr: 'Encaissez le montant exact affiché dans l’application (paiement à la livraison).',
            ),
          ],
        ),
        _RuleSection(
          icon: Icons.delivery_dining_rounded,
          color: AppTheme.primary,
          title: AppStrings.pick(
            ar: 'استلام الطلب ورمز الأمان OTP',
            darija: 'قوانين التوصيل وكود OTP',
            fr: 'Livraison et code OTP',
          ),
          points: [
            AppStrings.pick(
              ar: 'عند قبول أي طلب يصبح حصرياً لك ولا يمكن لأي عامل توصيل آخر التعامل معه.',
              darija: 'ملي كتقبل شي كوموند كتولي ديالك بوحدك وما كيقدرش شي ليفرور آخر ياخدها.',
              fr: 'Toute commande acceptée vous est exclusivement réservée.',
            ),
            AppStrings.pick(
              ar: 'رمز OTP محفوظ بسرية تامة لدى الزبون؛ يُمنع محاولة تخمينه أو تزويره. إدخال رمز خاطئ 5 مرات يقفل التحقق مؤقتاً ويُخطر الإدارة والزبون.',
              darija: 'كود OTP سري عند الكليان وممنوع تخمينو ولا تزويرو. 5 محاولات غلط كتقفل التحقق 15 دقيقة وكتعلم الإدارة والكليان.',
              fr: 'Le code OTP est confidentiel chez le client. 5 essais erronés bloquent la vérification 15 min et alertent l’admin.',
            ),
            AppStrings.pick(
              ar: 'لا يُلغى الطلب بعد الاستلام إلا لظرف قاهر مع كتابة السبب الواضح.',
              darija: 'ما تلغيش الكوموند من بعد ما تهزها إلا لظرف طارئ ومع توضيح السبب.',
              fr: 'Ne pas annuler une commande récupérée sauf urgence justifiée.',
            ),
          ],
        ),
        _RuleSection(
          icon: Icons.shield_outlined,
          color: AppTheme.info,
          title: AppStrings.pick(
            ar: 'السلامة والخصوصية والأخلاق المهنية',
            darija: 'الاحترام والسلامة والخصوصية',
            fr: 'Sécurité et confidentialité',
          ),
          points: [
            AppStrings.pick(
              ar: 'التعامل باحترافية مع الزبناء والمطاعم والحفاظ على سلامة ونظافة الوجبات أثناء التوصيل.',
              darija: 'تعامل مزيان وبأدب مع الكليان وأصحاب المحلات وحافظ على الماكلة سخونة ونقية.',
              fr: 'Adoptez une attitude respectueuse et préservez l’état des plats.',
            ),
            AppStrings.pick(
              ar: 'يُمنع حفظ أو مشاركة أرقام أو عناوين الزبناء مع أي جهة خارجية؛ أي مخالفة تعرض الحساب للإيقاف النهائي.',
              darija: 'ممنوع تحفظ ولا تشارك نمرة ولا عنوان الكليان مع شي حد؛ وأي تلاعب كيأدي لتوقيف الكونط.',
              fr: 'Les coordonnées des clients sont strictement confidentielles.',
            ),
          ],
        ),
      ];
    }

    // Customer ONLY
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
            ar: 'الدفع نقداً عند الاستلام (COD)، ويظهر المجموع النهائي شاملاً التوصيل قبل تأكيد الطلب.',
            darija: 'الخلاص كيكون كاش فاش كتوصلك الماكلة، والمجموع كامل مع الليفريزون كيبان لك قبل ما تأكّد.',
            fr: 'Paiement en espèces à la livraison. Le total TTC incluant la livraison est affiché avant validation.',
          ),
          AppStrings.pick(
            ar: 'حدد موقعك بدقة وأبقِ هاتفك متاحاً بعد التأكيد ليصلك طلبك في أسرع وقت.',
            darija: 'حدد العنوان مزيان وخلي التليفون ديالك شاعل باش الليفرور يوصلك دغيا.',
            fr: 'Indiquez une adresse précise et restez joignable après confirmation.',
          ),
          AppStrings.pick(
            ar: 'الطلبات المسبقة لرمضان تُحضر وتُسلّم وفق الفترة الزمنية التي اخترتها.',
            darija: 'الكوموند المسبق ديال رمضان كيتوجد وكيوصل فالوقت اللي ختاريتي.',
            fr: 'Les précommandes Ramadan sont livrées selon le créneau choisi.',
          ),
        ],
      ),
      _RuleSection(
        icon: Icons.verified_outlined,
        color: AppTheme.success,
        title: AppStrings.pick(
          ar: 'رمز الاستلام OTP وحماية حقك',
          darija: 'كود OTP وحماية الحق ديالك',
          fr: 'Code OTP et protection',
        ),
        points: [
          AppStrings.pick(
            ar: 'رمز التسليم (OTP) المكون من 4 أرقام يظهر لك وحدك؛ لا تعطه للمندوب إلا بعد استلام كامل طلبك ومطابقته.',
            darija: 'كود OTP (4 أرقام) كيبان غير لك بوحدك؛ ما تعطيه لليفرور حتى توصل ليك الماكلة كاملة وتأكد منها.',
            fr: 'Votre code OTP à 4 chiffres n’est visible que par vous ; donnez-le uniquement après réception.',
          ),
          AppStrings.pick(
            ar: 'إذا لم تستلم طلبك، اضغط «لم أستلم طلبي — اعتراض» قبل مرور 24 ساعة لإيقاف الإغلاق التلقائي ومراجعة الإدارة.',
            darija: 'يلا ما وصلاتكش الكوموند، دير «اعتراض» قبل 24 ساعة باش توقف التأكيد وتراجع الإدارة المشكل.',
            fr: 'En cas de non-réception, signalez un litige sous 24h pour bloquer la clôture automatique.',
          ),
        ],
      ),
      _RuleSection(
        icon: Icons.gavel_rounded,
        color: AppTheme.accent,
        title: AppStrings.pick(
          ar: 'الإلغاء والتقييمات وحسن الاستخدام',
          darija: 'الإلغاء والتقييمات',
          fr: 'Annulations et avis',
        ),
        points: [
          AppStrings.pick(
            ar: 'يمكنك إلغاء الطلب مع ذكر السبب قبل بدء التحضير؛ الإلغاءات الوهمية المتكررة قد تؤدي لتقييد الحساب.',
            darija: 'تقدر تلغي الكوموند قبل ما تبدا توجد مع ذكر السبب؛ الإلغاء الوهمي المتكرر يقدر يوقّف الكونط.',
            fr: 'Des annulations abusives répétées peuvent entraîner une restriction du compte.',
          ),
          AppStrings.pick(
            ar: 'التقييمات متاحة فقط للطلبات المستلمة ويجب أن تكون صادقة ومحترمة.',
            darija: 'التقييم كيكون غير من بعد الاستلام وخاصو يكون صادق وباحترام.',
            fr: 'Les avis ne sont possibles qu’après réception et doivent rester respectueux.',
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
