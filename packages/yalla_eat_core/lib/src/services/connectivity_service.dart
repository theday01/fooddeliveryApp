import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'locale_controller.dart';

class ConnectivityService extends ChangeNotifier {
  ConnectivityService() {
    _init();
  }

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _isOnline = true;

  bool get isOnline => _isOnline;

  Future<void> _init() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _setFromResults(results);
    } catch (_) {
      _isOnline = true;
    }

    _sub = _connectivity.onConnectivityChanged.listen(_setFromResults);
  }

  void _setFromResults(List<ConnectivityResult> results) {
    final online = results.any((r) => r != ConnectivityResult.none);
    if (online != _isOnline) {
      _isOnline = online;
      notifyListeners();
    }
  }

  /// Shows a clear blocking SnackBar if offline and returns false.
  bool ensureOnline(BuildContext context, {String? message}) {
    if (_isOnline) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFFB91C1C),
        content: Row(
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message ??
                    AppStrings.tr('أنت غير متصل بالإنترنت. الاتصال ضروري لإتمام الطلب أو الحصول على التحديثات.'),
              ),
            ),
          ],
        ),
      ),
    );
    return false;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
