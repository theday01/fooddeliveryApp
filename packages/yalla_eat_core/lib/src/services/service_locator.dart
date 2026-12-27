import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import 'backend_service.dart';
import 'demo_service.dart';
import 'supabase_service.dart';

class ServiceLocator {
  ServiceLocator._();

  static BackendService? _instance;

  static BackendService get backend {
    if (_instance == null) {
      throw StateError('ServiceLocator.initialize() must be called first.');
    }
    return _instance!;
  }

  static Future<void> initialize() async {
    if (AppConfig.isSupabaseConfigured) {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        anonKey: AppConfig.supabaseAnonKey,
      );
      _instance = SupabaseBackendService(Supabase.instance.client);
    } else {
      _instance = DemoBackendService();
    }
  }
}
