import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import 'backend_service.dart';
import 'connectivity_service.dart';
import 'demo_service.dart';
import 'locale_controller.dart';
import 'supabase_service.dart';
import 'theme_controller.dart';

class ServiceLocator {
  ServiceLocator._();

  static BackendService? _instance;
  static ConnectivityService? _connectivity;

  static BackendService get backend {
    if (_instance == null) {
      throw StateError('ServiceLocator.initialize() must be called first.');
    }
    return _instance!;
  }

  static ConnectivityService get connectivity {
    _connectivity ??= ConnectivityService();
    return _connectivity!;
  }

  static Future<void> initialize() async {
    try {
      await ThemeController.instance.load().timeout(const Duration(seconds: 2));
    } catch (_) {}
    try {
      await LocaleController.instance.load().timeout(const Duration(seconds: 2));
    } catch (_) {}
    _connectivity = ConnectivityService();
    if (AppConfig.isSupabaseConfigured) {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        anonKey: AppConfig.supabaseAnonKey,
      ).timeout(const Duration(seconds: 8));
      _instance = SupabaseBackendService(Supabase.instance.client);
    } else {
      _instance = DemoBackendService();
    }
  }
}
