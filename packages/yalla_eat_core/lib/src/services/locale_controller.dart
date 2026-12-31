import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ui_translations.dart';

enum AppLanguage {
  ar('ar', 'العربية', '🇲🇦', TextDirection.rtl),
  darija('ary', 'الدارجة المغربية', '🇲🇦', TextDirection.rtl),
  fr('fr', 'Français', '🇫🇷', TextDirection.ltr);

  const AppLanguage(
    this.code,
    this.nativeLabel,
    this.flag,
    this.direction,
  );

  final String code;
  final String nativeLabel;
  final String flag;
  final TextDirection direction;

  Locale get flutterLocale => code == 'fr' ? const Locale('fr') : const Locale('ar');

  static AppLanguage fromCode(String? code) {
    switch (code) {
      case 'ary':
      case 'darija':
        return AppLanguage.darija;
      case 'fr':
        return AppLanguage.fr;
      default:
        return AppLanguage.ar;
    }
  }
}

/// Persists the chosen language (Arabic, Authentic Moroccan Darija, or French)
/// and tracks whether the user has already picked a language after splash.
class LocaleController extends ChangeNotifier {
  LocaleController._();

  static final LocaleController instance = LocaleController._();

  static const String _prefKey = 'yalla_eat_app_language_v1';
  static const String _selectedKey = 'yalla_eat_language_selected_v1';

  AppLanguage _language = AppLanguage.ar;
  bool _hasSelectedLanguage = false;

  AppLanguage get language => _language;
  bool get hasSelectedLanguage => _hasSelectedLanguage;
  Locale get flutterLocale => _language.flutterLocale;
  TextDirection get textDirection => _language.direction;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      _hasSelectedLanguage = prefs.getBool(_selectedKey) ?? false;
      _language = AppLanguage.fromCode(saved);
    } catch (_) {
      _language = AppLanguage.ar;
      _hasSelectedLanguage = false;
    }
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage next) async {
    _language = next;
    _hasSelectedLanguage = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, next.code);
      await prefs.setBool(_selectedKey, true);
    } catch (_) {}
  }
}

/// Curated dictionary with authentic Moroccan Darija (real everyday Moroccan
/// food & delivery phrasing — NOT stiff literal translation), Arabic, and French.
class AppStrings {
  AppStrings._();

  static AppLanguage get _lang => LocaleController.instance.language;

  static String t(String key) {
    final entry = _dict[key];
    if (entry == null) return key;
    switch (_lang) {
      case AppLanguage.darija:
        return entry.$2;
      case AppLanguage.fr:
        return entry.$3;
      case AppLanguage.ar:
        return entry.$1;
    }
  }

  /// Convenience inline picker for any text not yet in the dictionary.
  static String pick({
    required String ar,
    required String darija,
    required String fr,
  }) {
    switch (_lang) {
      case AppLanguage.darija:
        return darija;
      case AppLanguage.fr:
        return fr;
      case AppLanguage.ar:
        return ar;
    }
  }

  /// Translates an Arabic UI template into the active language.
  ///
  /// [template] is the Arabic source text with optional `{0}`, `{1}`
  /// placeholders. [args] replace those placeholders in order.
  /// For Arabic the template is returned with its placeholders replaced.
  static String tr(String template, [List<Object?> args = const []]) {
    var text = template;
    if (_lang != AppLanguage.ar) {
      final entry = UiTranslations.map[template];
      if (entry != null) {
        text = _lang == AppLanguage.darija ? entry.$1 : entry.$2;
      }
    }
    if (args.isEmpty) return text;
    for (var i = 0; i < args.length; i++) {
      text = text.replaceAll('{$i}', '${args[i]}');
    }
    return text;
  }

  static final List<({RegExp pattern, String template})> _serverTextRules = [
    (pattern: RegExp(r'^الطلب في الطريق إليك (.+)$'), template: 'الطلب في الطريق إليك {0}'),
    (pattern: RegExp(r'^السائق (.+) في طريقه إليك الآن\. يمكنك تتبع الموقع على الخريطة أو الاتصال مباشرة\.$'), template: 'السائق {0} في طريقه إليك الآن. يمكنك تتبع الموقع على الخريطة أو الاتصال مباشرة.'),
    (pattern: RegExp(r'^طلب جديد (.+)$'), template: 'طلب جديد {0}'),
    (pattern: RegExp(r'^تم استلام طلب جديد من (.+) بقيمة (.+) د\.م$'), template: 'تم استلام طلب جديد من {0} بقيمة {1} د.م'),
    (pattern: RegExp(r'^تم إرسال طلبك (.+)$'), template: 'تم إرسال طلبك {0}'),
    (pattern: RegExp(r'^طلبك الآن بانتظار تأكيد المطعم\.$'), template: 'طلبك الآن بانتظار تأكيد المطعم.'),
    (pattern: RegExp(r'^تم استلام طلب جديد بقيمة (.+) د\.م$'), template: 'تم استلام طلب جديد بقيمة {0} د.م'),
    (pattern: RegExp(r'^تحديث الطلب (.+)$'), template: 'تحديث الطلب {0}'),
    (pattern: RegExp(r'^الحالة الجديدة: (.+)$'), template: 'الحالة الجديدة: {0}'),
    (pattern: RegExp(r'^تم تعيين عامل توصيل (.+)$'), template: 'تم تعيين عامل توصيل {0}'),
    (pattern: RegExp(r'^السائق (.+) في طريقه إليك الآن\.$'), template: 'السائق {0} في طريقه إليك الآن.'),
    (pattern: RegExp(r'^اكتمل تسليم الطلب (.+)$'), template: 'اكتمل تسليم الطلب {0}'),
    (pattern: RegExp(r'^تم تأكيد التسليم من الطرفين \(الزبون وعامل التوصيل\)\. بالصحة والعافية!$'), template: 'تم تأكيد التسليم من الطرفين (الزبون وعامل التوصيل). بالصحة والعافية!'),
    (pattern: RegExp(r'^أكد الزبون استلام الطلب (.+)$'), template: 'أكد الزبون استلام الطلب {0}'),
    (pattern: RegExp(r'^يرجى تأكيد التسليم لإغلاق الطلب نهائياً\.$'), template: 'يرجى تأكيد التسليم لإغلاق الطلب نهائياً.'),
    (pattern: RegExp(r'^أكد عامل التوصيل تسليم الطلب (.+)$'), template: 'أكد عامل التوصيل تسليم الطلب {0}'),
    (pattern: RegExp(r'^يرجى تأكيد استلامك للطلبية لإغلاق الطلب نهائياً\.$'), template: 'يرجى تأكيد استلامك للطلبية لإغلاق الطلب نهائياً.'),
    (pattern: RegExp(r'^تنبيه: رصيد متجرك منخفض \((.+)\)$'), template: 'تنبيه: رصيد متجرك منخفض ({0})'),
    (pattern: RegExp(r'^وصل رصيد متجرك إلى (.+) \(أقل من أو يساوي 20 د\.م\)\. يرجى تعبئة الرصيد \(100 د\.م على الأقل\)\.$'), template: 'وصل رصيد متجرك إلى {0} (أقل من أو يساوي 20 د.م). يرجى تعبئة الرصيد (100 د.م على الأقل).'),
    (pattern: RegExp(r'^تنبيه أمني: محاولات خاطئة لإدخال رمز OTP$'), template: 'تنبيه أمني: محاولات خاطئة لإدخال رمز OTP'),
    (pattern: RegExp(r'^حاول عامل التوصيل إدخال رمز التسليم للطلب (.+) بشكل خاطئ 5 مرات\. تم قفل التحقق مؤقتاً 15 دقيقة لحماية طلبك\.$'), template: 'حاول عامل التوصيل إدخال رمز التسليم للطلب {0} بشكل خاطئ 5 مرات. تم قفل التحقق مؤقتاً 15 دقيقة لحماية طلبك.'),
    (pattern: RegExp(r'^تم تسليم الطلب (.+)$'), template: 'تم تسليم الطلب {0}'),
    (pattern: RegExp(r'^تم التحقق من رمز التسليم \(OTP\) وإغلاق الطلب بنجاح\. بالصحة والعافية!$'), template: 'تم التحقق من رمز التسليم (OTP) وإغلاق الطلب بنجاح. بالصحة والعافية!'),
    (pattern: RegExp(r'^تم تأكيد التسليم بنجاح\. بالصحة والعافية!$'), template: 'تم تأكيد التسليم بنجاح. بالصحة والعافية!'),
    (pattern: RegExp(r'^أكد السائق تسليم الطلب (.+)$'), template: 'أكد السائق تسليم الطلب {0}'),
    (pattern: RegExp(r'^إذا لم تستلم طلبك يمكنك الاعتراض خلال 24 ساعة، وإلا سيُؤكد التسليم تلقائياً\.$'), template: 'إذا لم تستلم طلبك يمكنك الاعتراض خلال 24 ساعة، وإلا سيُؤكد التسليم تلقائياً.'),
    (pattern: RegExp(r'^تم إلغاء الطلب (.+)$'), template: 'تم إلغاء الطلب {0}'),
    (pattern: RegExp(r'^ألغى المطعم طلبك\. السبب: (.+)$'), template: 'ألغى المطعم طلبك. السبب: {0}'),
    (pattern: RegExp(r'^ألغى الزبون الطلب (.+)$'), template: 'ألغى الزبون الطلب {0}'),
    (pattern: RegExp(r'^السبب: (.+)$'), template: 'السبب: {0}'),
    (pattern: RegExp(r'^ألغى السائق الطلب (.+)$'), template: 'ألغى السائق الطلب {0}'),
    (pattern: RegExp(r'^إلغاء التوصيل للطلب (.+)$'), template: 'إلغاء التوصيل للطلب {0}'),
    (pattern: RegExp(r'^ألغى عامل التوصيل الطلب\. السبب: (.+)$'), template: 'ألغى عامل التوصيل الطلب. السبب: {0}'),
    (pattern: RegExp(r'^تم تسجيل متجر جديد عبر رمز دعوتك$'), template: 'تم تسجيل متجر جديد عبر رمز دعوتك'),
    (pattern: RegExp(r'^سجّل المتجر "(.+)" باستخدام رمزك\. بعد إنجاز أول طلبية مُسلَّمة بنجاح، ستتم مراجعة الدعوة من طرف الإدارة وصرف المكافأة \((.+) د\.م\)\.$'), template: 'سجّل المتجر "{0}" باستخدام رمزك. بعد إنجاز أول طلبية مُسلَّمة بنجاح، ستتم مراجعة الدعوة من طرف الإدارة وصرف المكافأة ({1} د.م).'),
    (pattern: RegExp(r'^تم قبول طلب تعبئة الرصيد$'), template: 'تم قبول طلب تعبئة الرصيد'),
    (pattern: RegExp(r'^تمت إضافة (.+) إلى رصيد متجرك\. رصيدك الحالي: (.+)\.$'), template: 'تمت إضافة {0} إلى رصيد متجرك. رصيدك الحالي: {1}.'),
    (pattern: RegExp(r'^تم رفض طلب تعبئة الرصيد$'), template: 'تم رفض طلب تعبئة الرصيد'),
    (pattern: RegExp(r'^لم يُعتمد طلب التعبئة بمبلغ (.+)\. السبب: (.+)$'), template: 'لم يُعتمد طلب التعبئة بمبلغ {0}. السبب: {1}'),
    (pattern: RegExp(r'^تنبيه: يجب تعبئة رصيد متجرك$'), template: 'تنبيه: يجب تعبئة رصيد متجرك'),
    (pattern: RegExp(r'^وصل رصيد متجرك إلى (.+) \(الحد الأدنى (.+)\)\. تم إيقاف استقبال الطلبات الجديدة مؤقتاً حتى تعبئة الرصيد \(100 د\.م على الأقل\)\.$'), template: 'وصل رصيد متجرك إلى {0} (الحد الأدنى {1}). تم إيقاف استقبال الطلبات الجديدة مؤقتاً حتى تعبئة الرصيد (100 د.م على الأقل).'),
    (pattern: RegExp(r'^تحديث رصيد متجرك$'), template: 'تحديث رصيد متجرك'),
    (pattern: RegExp(r'^تمت إضافة (.+) إلى رصيد متجرك \((.+)\)\. رصيدك الحالي: (.+)\.$'), template: 'تمت إضافة {0} إلى رصيد متجرك ({1}). رصيدك الحالي: {2}.'),
    (pattern: RegExp(r'^تم خصم (.+) من رصيد متجرك \((.+)\)\. رصيدك الحالي: (.+)\.$'), template: 'تم خصم {0} من رصيد متجرك ({1}). رصيدك الحالي: {2}.'),
    (pattern: RegExp(r'^تم حظر حساب متجرك$'), template: 'تم حظر حساب متجرك'),
    (pattern: RegExp(r'^تم فك الحظر عن متجرك$'), template: 'تم فك الحظر عن متجرك'),
    (pattern: RegExp(r'^تم فك الحظر عن متجرك\. يمكنك الآن العودة للعمل واستقبال الطلبات\.$'), template: 'تم فك الحظر عن متجرك. يمكنك الآن العودة للعمل واستقبال الطلبات.'),
    (pattern: RegExp(r'^تم حظر حساب متجرك\. السبب: (.+)$'), template: 'تم حظر حساب متجرك. السبب: {0}'),
    (pattern: RegExp(r'^تم حظر حساب متجرك تلقائياً بعد إلغاء (.+) طلبات\. يرجى التواصل مع الدعم عبر واتساب \(\+212623422858\) لمراجعة الحساب\.$'), template: 'تم حظر حساب متجرك تلقائياً بعد إلغاء {0} طلبات. يرجى التواصل مع الدعم عبر واتساب (+212623422858) لمراجعة الحساب.'),
    (pattern: RegExp(r'^تم حظر حساب متجرك لتجاوز (.+) إلغاءات خلال آخر 30 يوماً\. يرجى التواصل مع الدعم \(\+212623422858\)\.$'), template: 'تم حظر حساب متجرك لتجاوز {0} إلغاءات خلال آخر 30 يوماً. يرجى التواصل مع الدعم (+212623422858).'),
    (pattern: RegExp(r'^تحذير بشأن إلغاء الطلبات \((.+)\)$'), template: 'تحذير بشأن إلغاء الطلبات ({0})'),
    (pattern: RegExp(r'^لقد ألغيت (.+) من أصل (.+) طلبات مسموح بها\. عند بلوغ (.+) إلغاءات سيتم حظر حساب متجرك تلقائياً\.$'), template: 'لقد ألغيت {0} من أصل {1} طلبات مسموح بها. عند بلوغ {2} إلغاءات سيتم حظر حساب متجرك تلقائياً.'),
    (pattern: RegExp(r'^تحذير إلغاءات آخر 30 يوماً \((.+)\)$'), template: 'تحذير إلغاءات آخر 30 يوماً ({0})'),
    (pattern: RegExp(r'^بلغت إلغاءاتك (.+) من أصل (.+) مسموح بها خلال 30 يوماً\.$'), template: 'بلغت إلغاءاتك {0} من أصل {1} مسموح بها خلال 30 يوماً.'),
    (pattern: RegExp(r'^دعوتك قيد التحقق والمراجعة$'), template: 'دعوتك قيد التحقق والمراجعة'),
    (pattern: RegExp(r'^أنجز المتجر "(.+)" أول مبيعة مُسلَّمة\. تتم الآن مراجعة الدعوة للتحقق من صحتها وصرف المكافأة\.$'), template: 'أنجز المتجر "{0}" أول مبيعة مُسلَّمة. تتم الآن مراجعة الدعوة للتحقق من صحتها وصرف المكافأة.'),
    (pattern: RegExp(r'^مبروك! ربحت مكافأة دعوة صديق \((.+)\)$'), template: 'مبروك! ربحت مكافأة دعوة صديق ({0})'),
    (pattern: RegExp(r'^أنجز المتجر "(.+)" أول مبيعة مُسلَّمة بنجاح، وتمت إضافة (.+) إلى رصيدك\.$'), template: 'أنجز المتجر "{0}" أول مبيعة مُسلَّمة بنجاح، وتمت إضافة {1} إلى رصيدك.'),
    (pattern: RegExp(r'^مبروك! تم اعتماد مكافأة الدعوة \((.+)\)$'), template: 'مبروك! تم اعتماد مكافأة الدعوة ({0})'),
    (pattern: RegExp(r'^تم التحقق من دعوة المتجر "(.+)" وإضافة (.+) إلى رصيدك\.$'), template: 'تم التحقق من دعوة المتجر "{0}" وإضافة {1} إلى رصيدك.'),
    (pattern: RegExp(r'^تم رفض مكافأة الدعوة$'), template: 'تم رفض مكافأة الدعوة'),
    (pattern: RegExp(r'^تم تعيين عامل توصيل للطلب (.+)$'), template: 'تم تعيين عامل توصيل للطلب {0}'),
    (pattern: RegExp(r'^المندوب (.+) استلم طلبك وهو يتعامل معه الآن\.$'), template: 'المندوب {0} استلم طلبك وهو يتعامل معه الآن.'),
    (pattern: RegExp(r'^تم قبول التوصيل للطلب (.+)$'), template: 'تم قبول التوصيل للطلب {0}'),
    (pattern: RegExp(r'^المندوب (.+) في طريقه لاستلام الطلب\.$'), template: 'المندوب {0} في طريقه لاستلام الطلب.'),
  ];

  /// Translates known server-generated texts (notifications, etc.) into the
  /// active language. Falls back to the original text when nothing matches.
  static String trText(String input) {
    final text = input.trim();
    if (text.isEmpty) return input;
    final direct = tr(text);
    if (direct != text) return direct;
    for (final rule in _serverTextRules) {
      final match = rule.pattern.firstMatch(text);
      if (match == null) continue;
      final args = <String>[
        for (var i = 1; i <= match.groupCount; i++) match.group(i) ?? '',
      ];
      return tr(rule.template, args);
    }
    return input;
  }

  // (Arabic, Authentic Moroccan Darija, French)
  static const Map<String, (String, String, String)> _dict = {
    // Navigation
    'nav_home': ('الرئيسية', 'الرئيسية', 'Accueil'),
    'nav_favorites': ('المفضلات', 'اللي عاجبيني', 'Favoris'),
    'nav_orders': ('طلباتي', 'الكوموندات ديالي', 'Commandes'),
    'nav_notifications': ('الإشعارات', 'التنبيهات', 'Alertes'),
    'nav_profile': ('حسابي', 'البروفيل ديالي', 'Compte'),
    'nav_menu': ('الوجبات', 'الماكلة', 'Menu'),
    'nav_wallet': ('الرصيد', 'الصولد', 'Solde'),
    'nav_store': ('المطعم', 'المحل', 'Restaurant'),
    'nav_available': ('المتاحة', 'اللي كاينين', 'Disponibles'),
    'nav_active_delivery': ('التوصيل الحالي', 'الليفريزون دابا', 'Livraison'),
    'nav_history': ('السجل', 'التاريخ', 'Historique'),

    // Common Actions & Status
    'cart': ('السلة', 'القفة', 'Panier'),
    'open_now': ('مفتوح الآن', 'حالّ دابا', 'Ouvert'),
    'open': ('مفتوح', 'حالّ', 'Ouvert'),
    'closed': ('مغلق', 'سادّ', 'Fermé'),
    'closed_now': ('مغلق حالياً', 'سادّ دابا', 'Fermé'),
    'unavailable': ('غير متاح', 'ما خدامش دابا', 'Indisponible'),
    'unavailable_now': ('غير متاح حالياً', 'ما خدامش دابا', 'Indisponible'),
    'unavailable_store_msg': (
      'عذراً، هذا المتجر غير متاح حالياً، من فضلك جرّب مطعماً آخر.',
      'سمح لينا، هاد المحل ما خدامش دابا، جرّب شي محل آخر عافاك.',
      'Désolé, ce restaurant est indisponible pour le moment. Essayez-en un autre.',
    ),
    'add_to_cart': ('أضف إلى السلة', 'زيد فالقفة', 'Ajouter au panier'),
    'confirm_order': ('تأكيد الطلب', 'أكّد الكوموند', 'Confirmer la commande'),
    'reorder': ('إعادة الطلب', 'عاود كوموندي', 'Recommander'),
    'sold_out_btn': ('نفد / غير متاح', 'سالات / ما بقاتش', 'Épuisé / Masquer'),
    're_enable_btn': ('إعادة التوفر الآن', 'رجّعها متوفرة', 'Rendre disponible'),
    'save': ('حفظ', 'سجّل', 'Enregistrer'),
    'cancel': ('إلغاء', 'ألغي', 'Annuler'),
    'close': ('إغلاق', 'سدّ', 'Fermer'),
    'copy': ('نسخ', 'كوبي', 'Copier'),
    'copied': ('تم النسخ بنجاح', 'تكوبات مزيان', 'Copié avec succès'),
    'share': ('مشاركة', 'بارطاجي', 'Partager'),
    'refresh': ('تحديث', 'حدّث', 'Actualiser'),
    'driver': ('عامل توصيل', 'الليفرور', 'Livreur'),
    'customer': ('زبون', 'كليان', 'Client'),
    'restaurant': ('مطعم', 'ريستو / محل', 'Restaurant'),

    // Language settings
    'language_title': ('لغة التطبيق', 'اللغة ديال التطبيق', 'Langue de l’application'),
    'language_subtitle': (
      'اختر لغتك المفضلة (العربية، الدارجة المغربية، أو الفرنسية)',
      'ختار اللغة اللي كتريحك (العربية، الدارجة، ولا الفرنسية)',
      'Choisissez votre langue préférée',
    ),
    'language_continue': ('متابعة', 'كمّل', 'Continuer'),
    'language_restart_title': (
      'تم حفظ اللغة الجديدة',
      'تسجّلات اللغة الجديدة',
      'Langue enregistrée',
    ),
    'language_restart_msg': (
      'لتطبيق اللغة الجديدة واتجاه العرض بالكامل، يجب إغلاق التطبيق الآن وإعادة فتحه من جديد.',
      'باش تتبدل اللغة فالابليكاسيون كامل مزيان، خاص التطبيق يتسد دابا وتعاود تحلّو.',
      'Pour appliquer entièrement la nouvelle langue et le sens d’affichage, l’application doit se fermer maintenant.',
    ),
    'language_close_now': (
      'حسناً — إغلاق التطبيق',
      'صافي — سدّ التطبيق',
      'OK — Fermer l’application',
    ),
    'terms_title': ('القوانين والشروط', 'القوانين والشروط', 'Conditions & Règles'),
    'terms_subtitle_customer': (
      'القوانين الخاصة بحساب الزبون فقط',
      'القوانين الخاصة بكونط الكليان فقط',
      'Règles réservées au compte client',
    ),
    'terms_subtitle_driver': (
      'القوانين الخاصة بحساب عامل التوصيل فقط',
      'القوانين الخاصة بكونط الليفرور فقط',
      'Règles réservées au compte livreur',
    ),
    'terms_subtitle_restaurant': (
      'سياسة استرجاع الرصيد والعمولة والإلغاءات',
      'استرجاع الصولد والعمولة والإلغاءات',
      'Remboursement, commission et annulations',
    ),
    'profile_title': ('حسابي والإعدادات', 'البروفيل والإعدادات', 'Compte & Paramètres'),
    'default_address': ('موقعي الافتراضي للتوصيل', 'العنوان ديالي للتوصيل', 'Adresse de livraison'),
    'payment_cod': ('طريقة الدفع المعتمدة', 'طريقة الخلاص', 'Mode de paiement'),
    'payment_cod_sub': (
      'الدفع نقداً عند الاستلام (د.م)',
      'الخلاص كاش ملي توصلك الماكلة (د.م)',
      'Paiement en espèces à la livraison (MAD)',
    ),
    'report_title': ('إبلاغ', 'تبلّيغ عن مشكل', 'Signaler un problème'),
    'report_sub': (
      'بلّغ عن أي مشكلة تقنية أو طلبية أو ملاحظة للمطور',
      'بلّغ على شي مشكل فالتطبيق ولا فالكوموند',
      'Signalez un problème technique ou de commande',
    ),
    'about_app': ('حول التطبيق', 'على التطبيق', 'À propos'),
    'logout': ('تسجيل الخروج', 'خروج من الحساب', 'Se déconnecter'),
    'login': ('تسجيل الدخول', 'دخول', 'Se connecter'),
    'signup': ('إنشاء حساب جديد', 'فتح كونط جديد', 'Créer un compte'),
    'email': ('البريد الإلكتروني', 'الإيميل', 'Adresse e-mail'),
    'password': ('كلمة المرور', 'المودباس', 'Mot de passe'),
    'full_name': ('الاسم الكامل', 'السمية الكاملة', 'Nom complet'),
    'phone': ('رقم الهاتف', 'نمرة التليفون', 'Téléphone'),
    'search_meals_hint': (
      'ابحث بأي لهجة أو لغة (بيتزا، pizza، طاجين، burger...)',
      'قلّب على أي ماكلة (بيتزا، طاجين، تاكوس، سوشي...)',
      'Rechercher un plat ou restaurant (pizza, tajine, burger...)',
    ),
    'restaurants_title': ('المطاعم المتاحة', 'المحلات اللي كاينين', 'Restaurants disponibles'),
    'meals_title': ('أشهى الوجبات', 'الماكلة اللي كتشهي', 'Plats populaires'),
    'offers_only': ('عروض وخصومات', 'البرومويات', 'Promotions'),
    'all': ('الكل', 'الكل', 'Tout'),
    'empty_orders': ('لا توجد طلبات بعد', 'مازال ما كاين حتى كوموند', 'Aucune commande'),
    'empty_favorites': ('لا توجد مفضلات بعد', 'مازال ما عجبك حتى شي حاجة', 'Aucun favori'),
    'fav_stores': ('المتاجر المفضلة', 'المحلات المفضلة', 'Restaurants favoris'),
    'fav_meals': ('الوجبات المفضلة', 'الماكلة المفضلة', 'Plats favoris'),
    'delivery_fee': ('ثمن التوصيل', 'ثمن الليفريزون', 'Frais de livraison'),
    'subtotal': ('المجموع الفرعي', 'مجموع الماكلة', 'Sous-total'),
    'total': ('الإجمالي للدفع', 'المجموع كامل', 'Total à payer'),
    'my_orders_title': ('طلباتي', 'الكوموندات ديالي', 'Mes commandes'),
    'notifications_title': ('الإشعارات', 'التنبيهات', 'Notifications'),
    'mark_all_read': ('تحديد الكل كمقروء', 'قرا كلشي', 'Tout marquer lu'),
    'partner_orders_title': ('إدارة الطلبات', 'الكوموندات ديال المحل', 'Gestion des commandes'),
    'partner_menu_title': ('إدارة الوجبات', 'المينيو والماكلة', 'Gestion du menu'),
    'partner_settings_title': ('إعدادات المطعم والتقييمات', 'إعدادات المحل', 'Paramètres du restaurant'),
    'partner_add_meal': ('إضافة وجبة', 'زيد وجبة', 'Ajouter un plat'),
    'partner_accept_order': ('قبول وبدء التحضير', 'قبل وبدا توجد', 'Accepter & préparer'),
    'partner_reject_order': ('رفض', 'رفض', 'Refuser'),
    'partner_ready_order': ('جاهز — إرسال لعمال التوصيل', 'واجد — صيفط لليفرور', 'Prêt — notifier livreurs'),
    'partner_open_label': ('المطعم مفتوح للطلبات', 'المحل حالّ دابا', 'Restaurant ouvert'),
    'partner_closed_label': ('المطعم مغلق مؤقتاً', 'المحل سادّ دابا', 'Restaurant fermé'),
    'partner_topup_now': ('تعبئة الرصيد الآن', 'شارجي الصولد دابا', 'Recharger le solde'),
    'partner_referral_title': (
      'دعوة مطعم أو صديق (حصري للشركاء)',
      'دعي شي محل آخر (حصري لأصحاب المحلات)',
      'Parrainer un restaurant (partenaires)',
    ),
    'driver_available_title': ('الطلبات المتاحة', 'الكوموندات اللي كاينين', 'Commandes disponibles'),
    'driver_active_title': ('التوصيل الحالي', 'الليفريزون ديال دابا', 'Livraison en cours'),
    'driver_history_title': ('سجل التوصيلات', 'تاريخ الليفريزون', 'Historique livraisons'),
    'driver_online': ('متصل لاستقبال الطلبات', 'أونلاين وواجد للخدمة', 'En ligne'),
    'driver_offline': ('غير متصل', 'أوفلاين', 'Hors ligne'),
    'driver_accept': ('قبول التوصيل', 'قبل الليفريزون', 'Accepter la livraison'),
    'driver_confirm_otp': ('تحقق وإغلاق فوري', 'أكّد بالكود وسدّ', 'Valider OTP'),
    'driver_enter_otp': ('رمز OTP من الزبون', 'كود OTP من الكليان', 'Code OTP client'),
    'winter_season_badge': (
      '❄️ أجواء شتوية دافئة — اطلب وجبتك ساخنة الآن!',
      '❄️ البرد والشتا — كوموندي ماكلة سخونة توصل لدارك!',
      '❄️ Ambiance d’hiver — Commandez bien chaud !',
    ),

    // Hero & Ramadan
    'hero_badge': ('🔥 طازج وساخن الآن', '🔥 سخون وطري دابا', '🔥 Chaud & Frais'),
    'hero_title': (
      'جائع الآن؟\nأشهى وجبتك في الطريق!',
      'فيك الجوع؟\nالماكلة اللي كتشهي جاية فطريق!',
      'Une petite faim ?\nVos plats arrivent vite !',
    ),
    'hero_sub': (
      'عروض وخصومات يومية حتى 40% • توصيل سريع لباب بيتك',
      'برومويات يومية حتى 40% • ليفريزون بالزربة حتى لباب الدار',
      'Promos jusqu’à -40% • Livraison rapide à domicile',
    ),
    'ramadan_banner_title': (
      'ركن رمضان كريم — احجز إفطارك الآن 🌙',
      'رمضان مبارك — ريزيرفي الفطور ديالك دابا 🌙',
      'Spécial Ramadan — Précommandez votre Ftour 🌙',
    ),
    'ramadan_banner_sub': (
      'عدّاد الإفطار • طلب مسبق • حريرة، شباكية، وبوكسات عائلية',
      'العداد ديال المغرب • كوموند قبل الوقت • حريرة، شباكية، وبوكسات',
      'Compte à rebours • Précommande • Harira, Chebakia & Box',
    ),

    // Wallet / Commission / Referral
    'wallet_title': ('الرصيد والتعبئة', 'الصولد والشارج', 'Solde & Recharge'),
    'wallet_low_alert': (
      'تنبيه: رصيد متجرك منخفض (20 د.م أو أقل)',
      'رد البال: الصولد ديال المحل طاح (20 د.م ولا قل)',
      'Alerte : solde faible (20 MAD ou moins)',
    ),
    'wallet_commission_ledger': (
      'سجل الاقتطاعات الشفاف',
      'سجل الاقتطاعات ديال كل كوموند',
      'Historique détaillé des commissions',
    ),
    'referral_title': (
      'دعوة صديق (اربح رصيداً)',
      'دعي صاحبك (ربح الصولد)',
      'Parrainer un ami',
    ),
    'referral_copy_code': ('نسخ رمز الدعوة', 'كوبي الكود ديالك', 'Copier le code'),
    'order_history_full': (
      'سجل الطلبات الكامل',
      'تاريخ الكوموندات كامل',
      'Historique complet des commandes',
    ),
    'gps_scan_title': (
      'اكتشف المطاعم القريبة منك',
      'قلب على المحلات اللي قراب ليك',
      'Restaurants proches de vous',
    ),
    'gps_scan_sub': (
      'امسح محيطك الآن عبر GPS واطلب من أقرب مطعم',
      'دير سكان بالـ GPS وكوموندي من أقرب محل',
      'Scannez votre zone par GPS et commandez vite',
    ),
    'gps_btn': ('بحث GPS', 'GPS دابا', 'Scan GPS'),
  };
}
