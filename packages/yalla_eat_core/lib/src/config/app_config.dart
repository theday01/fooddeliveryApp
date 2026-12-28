class AppConfig {
  AppConfig._();

  /// Fixed brand name across all languages.
  static const String brandName = 'YALLA EAT';
  static const String partnerAppName = 'YALLA EAT Partner';
  static const String partnerSubtitle = 'إدارة مطعمك بذكاء وسرعة';
  static const String customerSubtitle = 'كل نكهات مدينتك... إلى باب بيتك';
  static const String appVersion = '2.1.0';
  static const String developerName = 'حمزة سعدي';
  static const String customerAppRole =
      'تطبيق لطلب الوجبات من المطاعم وتوصيلها بسرعة مع تتبع مباشر للطلبية.';
  static const String partnerAppRole =
      'تطبيق مخصص لأصحاب المطاعم لإدارة قوائم الطعام واستقبال الطلبات وتتبع التوصيل.';

  /// Currency & formatting (Moroccan Dirham).
  static const String currency = 'د.م';

  /// Default map center: Casablanca, Morocco.
  static const double defaultLat = 33.5731;
  static const double defaultLng = -7.5898;
  static const String defaultCityName = 'الدار البيضاء';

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
