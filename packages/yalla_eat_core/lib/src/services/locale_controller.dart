import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      'لتطبيق اللغة الجديدة بالكامل، يرجى إغلاق التطبيق وإعادة فتحه من جديد.',
      'باش تتبدل اللغة فالتطبيق كامل مزيان، خاصك تسد التطبيق وتعاود تحلّو.',
      'Pour appliquer entièrement la nouvelle langue, veuillez fermer et rouvrir l’application.',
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
