import '../services/locale_controller.dart';

class AppConfig {
  AppConfig._();

  /// Fixed brand name across all languages.
  static const String brandName = 'YALLA EAT';
  static const String partnerAppName = 'YALLA EAT Partner';
  static String get partnerSubtitle =>
      AppStrings.tr('إدارة مطعمك بذكاء وسرعة');
  static String get customerSubtitle =>
      AppStrings.tr('كل نكهات مدينتك... إلى باب بيتك');
  /// Injected at build time from pubspec version via --dart-define=APP_VERSION,
  /// so the in-app About screen and Android package info always match.
  static const String appVersion =
      String.fromEnvironment('APP_VERSION', defaultValue: '2.5.0');
  static const String appBuild =
      String.fromEnvironment('APP_BUILD', defaultValue: '25');
  static const String developerName = 'حمزة سعدي';
  static const String developerNameEn = 'Hamza Saadi';
  static const String websiteUrl = 'https://theday01.github.io/fooddeliveryApp/';
  static const String developerUrl = 'https://theday01.github.io/hsdi019/';
  static const String supportWhatsAppDisplay = '+212 623 422 858';
  static const String minAndroidLabel = 'Android 7.0+';
  static String get customerAppRole => AppStrings.tr(
      'تطبيق لطلب الوجبات من المطاعم وتوصيلها بسرعة مع تتبع مباشر للطلبية.');
  static String get partnerAppRole => AppStrings.tr(
      'تطبيق مخصص لأصحاب المطاعم لإدارة قوائم الطعام واستقبال الطلبات وتتبع التوصيل.');
  static String get driverAppRole => AppStrings.pick(
        ar:
            'واجهة خاصة بعاملي التوصيل لاستقبال الطلبات، تتبع المسار، وتأكيد التسليم برمز OTP مع الاحتفاظ بـ 100% من ثمن التوصيل.',
        darija:
            'واجهة خاصة بالليفرورين لاستقبال الكوموندات، تتبع الطريق، وتأكيد التسليم بكود OTP مع الاحتفاظ بـ 100% من ثمن الليفريزون.',
        fr:
            'Interface dédiée aux livreurs : réception des commandes, suivi d’itinéraire et confirmation par code OTP, avec 100% des frais de livraison.',
      );

  /// Currency & formatting (Moroccan Dirham).
  static String get currency => AppStrings.tr('د.م');

  /// Restaurant wallet / balance policy.
  /// 15% commission on meal subtotal ONLY (delivery fee is 100% for the driver).
  static const double defaultCommissionPercent = 15.0;
  static const double minRestaurantActiveBalance = 20.0; // Low-balance alert threshold
  static const double minTopUpAmount = 100.0;
  static const double minDeliveryFee = 15.0; // 100% goes to the driver
  static const int freeTrialDays = 7;
  static const int maxRestaurantCancellations = 5;

  /// Polite Arabic message shown to customers when a store cannot accept orders
  /// because its wallet balance has dropped to or below the minimum threshold.
  static String get unavailableRestaurantMessage => AppStrings.tr(
      'عذراً، هذا المتجر غير متاح حالياً، من فضلك جرّب مطعماً آخر.');

  /// Supported Moroccan banks for manual bank transfer top-ups.
  static const List<String> moroccanBanks = [
    'CIH Bank',
    'Attijariwafa Bank',
    'Bank of Africa (BMCE)',
    'Banque Populaire',
    'Crédit du Maroc',
    'Société Générale Maroc',
    'Al Barid Bank',
    'CFG Bank',
    'بنك مغربي آخر',
  ];

  /// Business / store types available for partners during signup & settings.
  static const List<String> businessTypes = [
    'مطعم (Restaurant)',
    'ريستورون (Resto)',
    'سناك / وجبات سريعة (Snack / Fast Food)',
    'بيتزيريا (Pizzeria)',
    'تاكوس / برجر (Tacos / Burger)',
    'مشاوي / شواية (Grill / Rôtisserie)',
    'أطباق مغربية تقليدية',
    'سوشي / مطبخ آسيوي (Sushi / Asian)',
    'أسماك ومأكولات بحرية (Poissonnerie)',
    'مقهى (Café)',
    'مخبزة وحلويات (Boulangerie / Pâtisserie)',
    'عصائر ومثلجات (Glacier / Jus)',
    'طباخ منزلي / كاترينغ (Traiteur)',
    'بقالة / سوبرماركت (Épicerie)',
    'نوع محل آخر',
  ];

  /// Real CIH Bank transfer details (also synced via Supabase platform_settings).
  static const String defaultBankAccountHolder = 'MONSIEUR HAMZA SAADI';
  static const String defaultBankName = 'CIH Bank';
  static const String defaultBankAccountNumber = '3684002211024200';
  static const String defaultBankRib = '230 374 3684002211024200 25';
  static const String defaultBankIban = 'MA64 2303 7436 8400 2211 0242 0025';
  static const String defaultBankSwift = 'CIHMMAMC';
  static const String defaultSupportWhatsApp = '+212623422858';

  /// Default map center: Casablanca, Morocco.
  static const double defaultLat = 33.5731;
  static const double defaultLng = -7.5898;
  static String get defaultCityName => AppStrings.tr('الدار البيضاء');

  /// Supabase credentials injected at build time via --dart-define.
  /// If empty, both apps run automatically in interactive Demo Mode so APKs
  /// can be tested immediately before configuring GitHub Secrets.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  static String formatPrice(double value) {
    final fixed = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    return '$fixed $currency';
  }
}
