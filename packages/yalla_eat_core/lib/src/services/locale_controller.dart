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
    'about_app': ('عن التطبيق', 'على التطبيق', 'À propos'),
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
