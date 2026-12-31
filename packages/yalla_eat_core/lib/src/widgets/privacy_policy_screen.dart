import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../services/call_service.dart';
import '../services/locale_controller.dart';

/// Clear, honest privacy policy matching what YALLA EAT actually stores and uses.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sections = _sections();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.pick(
            ar: 'سياسة الخصوصية',
            darija: 'سياسة الخصوصية',
            fr: 'Politique de confidentialité',
          ),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0E1722), Color(0xFF1C2833)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.primary.withAlpha(110)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withAlpha(42),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.shield_rounded,
                        color: Colors.white,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        AppStrings.pick(
                          ar: 'خصوصيتك تهمنا',
                          darija: 'الخصوصية ديالك مهمة عندنا',
                          fr: 'Votre vie privée compte',
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  AppStrings.pick(
                    ar: 'توضح هذه الصفحة البيانات التي يجمعها تطبيق YALLA EAT فقط، وكيف نستخدمها لحماية تجربتك وتوصيل طلباتك بأمان.',
                    darija: 'هاد الصفحة كتبين البيانات اللي كيجمعها تطبيق YALLA EAT بوحدو، وكيفاش كنستعملوها باش نأمنو التجربة ديالك ونوصلو الكوموندات ديالك.',
                    fr: 'Cette page explique les données utilisées par YALLA EAT, et comment nous les protégeons pour assurer la livraison de vos commandes.',
                  ),
                  style: TextStyle(
                    color: Colors.white.withAlpha(215),
                    fontSize: 12.8,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(20),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    AppStrings.pick(
                      ar: 'آخر تحديث: ديسمبر 2026 • v${AppConfig.appVersion}',
                      darija: 'آخر تحديث: دجنبر 2026 • v${AppConfig.appVersion}',
                      fr: 'Dernière mise à jour : décembre 2026 • v${AppConfig.appVersion}',
                    ),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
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
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: s.color.withAlpha(28),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(s.icon, color: s.color, size: 19),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.title,
                              style: const TextStyle(
                                fontSize: 14,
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
            child: ListTile(
              leading: const Icon(
                Icons.support_agent_rounded,
                color: AppTheme.success,
              ),
              title: Text(
                AppStrings.pick(
                  ar: 'لطلب حذف حسابك أو بياناتك',
                  darija: 'باش تطلب حذف الكونط ولا البيانات ديالك',
                  fr: 'Supprimer votre compte ou vos données',
                ),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
              subtitle: Text(
                AppStrings.pick(
                  ar: 'تواصل معنا عبر واتساب: ${AppConfig.supportWhatsAppDisplay}',
                  darija: 'تواصل معانا فواتساب: ${AppConfig.supportWhatsAppDisplay}',
                  fr: 'Contactez-nous sur WhatsApp : ${AppConfig.supportWhatsAppDisplay}',
                ),
              ),
              trailing: const Icon(Icons.chat_rounded, color: AppTheme.success),
              onTap: () => CallService.openWhatsApp(
                context,
                AppConfig.defaultSupportWhatsApp,
                message: AppStrings.pick(
                  ar: 'السلام عليكم، أريد طلب حذف حسابي وبياناتي من تطبيق YALLA EAT.',
                  darija: 'السلام، بغيت نطلب حذف الكونط والبيانات ديالي من تطبيق YALLA EAT.',
                  fr: 'Bonjour, je souhaite supprimer mon compte et mes données de YALLA EAT.',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<_PolicySection> _sections() {
    String p({
      required String ar,
      required String darija,
      required String fr,
    }) =>
        AppStrings.pick(ar: ar, darija: darija, fr: fr);
    return [
      _PolicySection(
        icon: Icons.person_rounded,
        color: AppTheme.primary,
        title: p(
          ar: 'البيانات التي نجمعها',
          darija: 'البيانات اللي كنجمعو',
          fr: 'Données collectées',
        ),
        points: [
          p(
            ar: 'بيانات الحساب: الاسم الكامل، رقم الهاتف، البريد الإلكتروني (اختياري)، ونوع الحساب (زبون، عامل توصيل، أو مطعم شريك).',
            darija: 'معلومات الكونط: السمية الكاملة، رقم التيليفون، الإيميل (اختياري)، ونوع الكونط (كليان، ليفرور، ولا مطعم).',
            fr: 'Compte : nom complet, téléphone, e-mail (facultatif) et type de compte (client, livreur ou restaurant).',
          ),
          p(
            ar: 'بيانات الطلب: الوجبات المختارة، المطعم، عنوان التوصيل، الموقع الجغرافي، رمز التسليم OTP، وسجل الطلبات.',
            darija: 'معلومات الكوموند: الماكلة، المحل، العنوان، الموقع الجغرافي، كود OTP، وسجل الكوموندات.',
            fr: 'Commandes : plats, restaurant, adresse, position GPS, code OTP et historique.',
          ),
          p(
            ar: 'بالنسبة للمطاعم الشريكة: بيانات المتجر، صور الوجبات والشعار، معلومات التحويل البنكي والوصل المرفق عند تعبئة الرصيد.',
            darija: 'بالنسبة للمطاعم: معلومات المحل، تصاور الماكلة والشعار، معلومات التحويل البنكي والوصل.',
            fr: 'Restaurants partenaires : informations du commerce, photos, reçus et coordonnées de virement.',
          ),
          p(
            ar: 'لا نخزن بيانات البطاقات البنكية مطلقاً؛ الدفع في التطبيق نقداً عند الاستلام.',
            darija: 'ما كنخزنو حتى معلومات ديال الكارط البنكي؛ الخلاص كاش عند التسليم.',
            fr: 'Aucune donnée bancaire n’est stockée : le paiement se fait en espèces à la livraison.',
          ),
        ],
      ),
      _PolicySection(
        icon: Icons.location_on_rounded,
        color: AppTheme.info,
        title: p(
          ar: 'لماذا نستخدم موقعك وبياناتك',
          darija: 'علاش كنستعملو الموقع والبيانات ديالك',
          fr: 'Utilisation des données et de la localisation',
        ),
        points: [
          p(
            ar: 'لتحديد المطاعم القريبة منك، حساب ثمن التوصيل، وإرسال العنوان الدقيق لعامل التوصيل.',
            darija: 'باش نحددو المطاعم القريبة، نحسبو ثمن الليفريزون، ونوصلو العنوان للليفرور.',
            fr: 'Afficher les restaurants proches, calculer les frais et transmettre l’adresse au livreur.',
          ),
          p(
            ar: 'لعرض موقع عامل التوصيل وتتبع الطلب لحظياً، ولتأكيد استلام الطلب برمز OTP.',
            darija: 'باش نبينو موقع الليفرور وتتبع الكوموند، ولتأكيد الاستلام بكود OTP.',
            fr: 'Suivre le livreur en temps réel et confirmer la réception avec le code OTP.',
          ),
          p(
            ar: 'لدعمك عند الإبلاغ عن مشكلة أو الاعتراض على طلب، ولمراجعة النزاعات.',
            darija: 'باش نعاونوك إلا بلغتي على مشكل ولا اعتراض.',
            fr: 'Assurer le support et traiter les litiges ou réclamations.',
          ),
        ],
      ),
      _PolicySection(
        icon: Icons.group_rounded,
        color: AppTheme.amber,
        title: p(
          ar: 'مشاركة البيانات مع أطراف الطلب',
          darija: 'مشاركة البيانات مع أطراف الكوموند',
          fr: 'Partage avec les acteurs de la commande',
        ),
        points: [
          p(
            ar: 'يستلم المطعم تفاصيل الطلب اللازمة للتحضير فقط، ويستلم عامل التوصيل الاسم والعنوان والهاتف لإتمام التوصيل.',
            darija: 'المطعم كيوصلو غير تفاصيل الكوموند اللي خاصة بالتحضير، والليفرور كيوصلو الاسم والعنوان والتيليفون باش يوصل.',
            fr: 'Le restaurant reçoit uniquement les détails de préparation ; le livreur reçoit nom, adresse et téléphone pour livrer.',
          ),
          p(
            ar: 'لا نبيع بياناتك ولا نشاركها مع جهات إعلانية أو خارجية.',
            darija: 'ما كنبيعوش البيانات ديالك وما كنشاركوهمش مع حتى جهة إعلانية.',
            fr: 'Vos données ne sont jamais vendues ni partagées à des fins publicitaires.',
          ),
        ],
      ),
      _PolicySection(
        icon: Icons.lock_rounded,
        color: AppTheme.success,
        title: p(
          ar: 'الحماية والاحتفاظ بالبيانات',
          darija: 'الحماية والاحتفاظ بالبيانات',
          fr: 'Sécurité et conservation',
        ),
        points: [
          p(
            ar: 'تُحفظ البيانات في قاعدة بيانات آمنة مع صلاحيات وصول محكمة واتصال مشفّر.',
            darija: 'البيانات كيتحفظو فقاعدة بيانات آمنة مع صلاحيات محكمة واتصال مشفر.',
            fr: 'Les données sont hébergées dans une base sécurisée avec accès restreint et connexion chiffrée.',
          ),
          p(
            ar: 'نحتفظ ببيانات الطلبات للمحاسبة والدعم وحل النزاعات خلال المدة القانونية اللازمة.',
            darija: 'كنحافظو على معلومات الكوموندات للمحاسبة والدعم خلال المدة اللازمة.',
            fr: 'Les historiques sont conservés pour la comptabilité, le support et les litiges.',
          ),
          p(
            ar: 'بعض البيانات تُخزّن محلياً على هاتفك (الجلسة والطلبات الأخيرة) لدعم العمل دون اتصال.',
            darija: 'بعض البيانات كيتحفظو فالتليفون ديالك (الجلسة وآخر الكوموندات) باش يخدم بلا إنترنت.',
            fr: 'Certaines données (session, dernières commandes) sont mises en cache sur votre appareil.',
          ),
        ],
      ),
      _PolicySection(
        icon: Icons.tune_rounded,
        color: AppTheme.accent,
        title: p(
          ar: 'الأذونات وحقوقك',
          darija: 'الأذونات والحقوق ديالك',
          fr: 'Autorisations et vos droits',
        ),
        points: [
          p(
            ar: 'الموقع: لعرض المطاعم القريبة والتوصيل. الكاميرا/الصور (تطبيق المطاعم فقط): لرفع صور الوجبات والشعار ووصل التحويل.',
            darija: 'الموقع: لعرض المحلات القريبة والتوصيل. الكاميرا/التصاور (تطبيق المطاعم فقط): لرفع التصاور والوصل.',
            fr: 'Localisation : restaurants proches et livraison. Caméra/galerie (restaurants uniquement) : photos et justificatifs.',
          ),
          p(
            ar: 'يمكنك تعطيل الأذونات من إعدادات الهاتف، مع تعطل بعض الميزات المرتبطة بها.',
            darija: 'تقدر تطفي الأذونات من إعدادات التليفون، ولكن شي خصائص غيتوقف.',
            fr: 'Vous pouvez révoquer les autorisations dans les réglages du téléphone (certaines fonctions seront limitées).',
          ),
          p(
            ar: 'يمكنك طلب نسخة من بياناتك أو حذف حسابك عبر واتساب الدعم بعد تسوية الطلبات المعلقة.',
            darija: 'تقدر تطلب نسخة من البيانات ديالك ولا تحذف الكونط عبر واتساب الدعم من بعد ما تتسوى الكوموندات.',
            fr: 'Vous pouvez demander une copie de vos données ou la suppression de votre compte via le support WhatsApp.',
          ),
        ],
      ),
    ];
  }
}

class _PolicySection {
  const _PolicySection({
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
