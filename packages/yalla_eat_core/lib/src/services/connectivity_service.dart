import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'locale_controller.dart';

/// Real connection state of the app:
/// - [online]: network transport exists and the YALLA EAT backend is reachable.
/// - [offline]: no network transport at all (airplane mode, no SIM/Wi-Fi).
/// - [limited]: transport exists but the backend is unreachable. Common causes:
///   Moroccan "*6" social-media-only passes, captive portals, or blocked data.
enum AppConnectionStatus { online, offline, limited }

class ConnectivityService extends ChangeNotifier with WidgetsBindingObserver {
  ConnectivityService() {
    try {
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {}
    _init();
  }

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _timer;
  AppConnectionStatus _status = AppConnectionStatus.online;
  bool _checking = false;
  bool _disposed = false;

  AppConnectionStatus get status => _status;
  bool get isOnline => _status == AppConnectionStatus.online;
  bool get isOffline => _status == AppConnectionStatus.offline;
  bool get isLimited => _status == AppConnectionStatus.limited;
  bool get isChecking => _checking;

  Future<void> _init() async {
    _sub = _connectivity.onConnectivityChanged.listen((results) {
      final hasTransport =
          results.any((r) => r != ConnectivityResult.none);
      if (!hasTransport) {
        _setStatus(AppConnectionStatus.offline);
      } else {
        unawaited(recheckNow());
      }
    });
    await recheckNow();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(recheckNow());
    }
  }

  Future<bool> _probeBackend() async {
    try {
      if (AppConfig.isSupabaseConfigured) {
        final base =
            AppConfig.supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
        final resp = await http.get(
          Uri.parse('$base/auth/v1/health'),
          headers: {'apikey': AppConfig.supabaseAnonKey},
        ).timeout(const Duration(seconds: 4));
        if (resp.statusCode >= 200 && resp.statusCode < 400) {
          final body = resp.body.trim();
          // Reject captive-portal / operator HTML pages that return 200.
          if (body.startsWith('{') || body.startsWith('[')) return true;
        }
        return false;
      }
      final resp = await http
          .get(Uri.parse('https://clients3.google.com/generate_204'))
          .timeout(const Duration(seconds: 4));
      return resp.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  /// Re-checks transport and real backend reachability, then updates listeners.
  Future<void> recheckNow() async {
    if (_checking || _disposed) return;
    _checking = true;
    notifyListeners();
    try {
      bool hasTransport = true;
      try {
        final results = await _connectivity.checkConnectivity();
        hasTransport = results.any((r) => r != ConnectivityResult.none);
      } catch (_) {
        hasTransport = true;
      }

      if (!hasTransport) {
        _setStatus(AppConnectionStatus.offline);
        return;
      }

      final reachable = await _probeBackend();
      _setStatus(
        reachable ? AppConnectionStatus.online : AppConnectionStatus.limited,
      );
    } finally {
      _checking = false;
      if (!_disposed) {
        notifyListeners();
        _scheduleNextCheck();
      }
    }
  }

  void _scheduleNextCheck() {
    _timer?.cancel();
    if (_disposed) return;
    final delay = isOnline
        ? const Duration(seconds: 20)
        : const Duration(seconds: 5);
    _timer = Timer(delay, () => unawaited(recheckNow()));
  }

  void _setStatus(AppConnectionStatus next) {
    if (next == _status || _disposed) return;
    _status = next;
    notifyListeners();
  }

  /// Shows a clear blocking SnackBar if not truly online and returns false.
  bool ensureOnline(BuildContext context, {String? message}) {
    if (isOnline) return true;
    final text = message ??
        (isLimited
            ? AppStrings.tr(
                'أنت في وضع *6 (إنترنت التواصل الاجتماعي فقط). هذا الإجراء يحتاج إنترنت كاملاً أو Wi-Fi.',
              )
            : AppStrings.tr(
                'أنت غير متصل بالإنترنت. الاتصال ضروري لإتمام الطلب أو الحصول على التحديثات.',
              ));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFFB91C1C),
        content: Row(
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text),
            ),
          ],
        ),
      ),
    );
    return false;
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _sub?.cancel();
    try {
      WidgetsBinding.instance.removeObserver(this);
    } catch (_) {}
    super.dispose();
  }
}
