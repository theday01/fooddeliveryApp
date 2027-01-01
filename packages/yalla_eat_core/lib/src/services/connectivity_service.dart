import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'locale_controller.dart';

/// Real connection state of the app:
/// - [online]: the device can reach the public Internet (full Internet access).
/// - [offline]: the device cannot reach the public Internet.
///
/// The state is based only on real Internet reachability, never on the
/// transport type reported by the OS.
enum AppConnectionStatus { online, offline }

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
  bool _recheckQueued = false;
  bool _disposed = false;

  /// Public endpoints used to prove real Internet access. A captive portal or
  /// a restricted data plan answers with a web page, which these checks reject.
  static const List<String> _probeUrls = [
    'https://clients3.google.com/generate_204',
    'https://www.gstatic.com/generate_204',
    'https://connectivitycheck.gstatic.com/generate_204',
    'https://1.1.1.1/cdn-cgi/trace',
  ];

  AppConnectionStatus get status => _status;
  bool get isOnline => _status == AppConnectionStatus.online;
  bool get isOffline => _status == AppConnectionStatus.offline;
  bool get isChecking => _checking;

  Future<void> _init() async {
    _sub = _connectivity.onConnectivityChanged.listen((_) {
      // Any change of transport (Wi-Fi, mobile data, VPN...) only triggers a
      // fresh real check; the probe decides the state.
      unawaited(recheckNow());
    });
    await recheckNow();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(recheckNow());
    }
  }

  Future<bool> _probeEndpoint(String url) async {
    try {
      final resp = await http
          .get(
            Uri.parse(url),
            headers: const {'Cache-Control': 'no-store'},
          )
          .timeout(const Duration(seconds: 6));
      if (url.endsWith('/generate_204')) {
        // A captive portal answers 200 with an HTML page instead of 204.
        return resp.statusCode == 204;
      }
      if (resp.statusCode == 200) {
        final body = resp.body;
        return body.contains('colo=') && !body.contains('<html');
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Returns true as soon as any endpoint proves real Internet access.
  Future<bool> _probeInternet() {
    final completer = Completer<bool>();
    var pending = _probeUrls.length;
    for (final url in _probeUrls) {
      unawaited(
        _probeEndpoint(url).then((ok) {
          if (completer.isCompleted) return;
          if (ok) {
            completer.complete(true);
            return;
          }
          pending--;
          if (pending == 0) completer.complete(false);
        }),
      );
    }
    return completer.future;
  }

  /// Re-checks real Internet reachability, then updates listeners.
  Future<void> recheckNow() async {
    if (_disposed) return;
    if (_checking) {
      _recheckQueued = true;
      return;
    }
    _checking = true;
    notifyListeners();
    try {
      bool hasTransport = true;
      try {
        final results = await _connectivity.checkConnectivity();
        hasTransport =
            results.any((r) => r != ConnectivityResult.none);
      } catch (_) {
        hasTransport = true;
      }

      var reachable = await _probeInternet();
      // Weak / unstable mobile data drops single requests. Retry before
      // marking the user offline when a network transport still exists.
      final maxRetries = hasTransport ? 2 : 0;
      for (var attempt = 0; attempt < maxRetries && !reachable; attempt++) {
        if (_disposed) return;
        await Future<void>.delayed(const Duration(milliseconds: 1200));
        if (_disposed) return;
        reachable = await _probeInternet();
      }
      _setStatus(
        reachable ? AppConnectionStatus.online : AppConnectionStatus.offline,
      );
    } finally {
      _checking = false;
      if (!_disposed) {
        notifyListeners();
        _scheduleNextCheck();
        if (_recheckQueued) {
          _recheckQueued = false;
          unawaited(recheckNow());
        }
      }
    }
  }

  void _scheduleNextCheck() {
    _timer?.cancel();
    if (_disposed) return;
    final delay = isOnline
        ? const Duration(seconds: 25)
        : const Duration(seconds: 5);
    _timer = Timer(delay, () => unawaited(recheckNow()));
  }

  void _setStatus(AppConnectionStatus next) {
    if (next == _status || _disposed) return;
    _status = next;
    notifyListeners();
  }

  /// Shows a clear blocking SnackBar if not online and returns false.
  bool ensureOnline(BuildContext context, {String? message}) {
    if (isOnline) return true;
    final text = message ??
        AppStrings.tr(
          'أنت غير متصل بالإنترنت. الاتصال ضروري لإتمام الطلب أو الحصول على التحديثات.',
        );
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
