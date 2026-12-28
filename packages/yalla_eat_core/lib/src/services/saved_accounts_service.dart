import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

class SavedAccount {
  const SavedAccount({
    required this.identifier,
    required this.displayName,
    required this.role,
    required this.lastUsedAt,
    this.password,
  });

  final String identifier;
  final String displayName;
  final UserRole role;
  final DateTime lastUsedAt;
  final String? password;

  bool get hasPassword => password != null && password!.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'identifier': identifier,
        'displayName': displayName,
        'role': role.value,
        'lastUsedAt': lastUsedAt.toIso8601String(),
        if (password != null && password!.isNotEmpty)
          'passwordB64': base64Encode(utf8.encode(password!)),
      };

  factory SavedAccount.fromJson(Map<String, dynamic> json) {
    String? decodedPassword;
    final rawB64 = json['passwordB64']?.toString();
    if (rawB64 != null && rawB64.isNotEmpty) {
      try {
        decodedPassword = utf8.decode(base64Decode(rawB64));
      } catch (_) {
        decodedPassword = null;
      }
    }
    return SavedAccount(
      identifier: (json['identifier'] ?? '').toString(),
      displayName: (json['displayName'] ?? '').toString(),
      role: UserRole.fromString(json['role']?.toString()),
      lastUsedAt: DateTime.tryParse(json['lastUsedAt']?.toString() ?? '') ??
          DateTime.now(),
      password: decodedPassword,
    );
  }
}

/// Remembers previously signed-in accounts (identifier, role, display name,
/// and optionally the password when the user checks "تذكر الحساب وكلمة المرور").
/// Stored locally on the user's device via SharedPreferences.
class SavedAccountsService {
  SavedAccountsService._();

  static const String _prefKeyPrefix = 'yalla_eat_saved_accounts_';

  static Future<List<SavedAccount>> load({required String appKey}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefKeyPrefix$appKey');
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final list = decoded
          .whereType<Map<String, dynamic>>()
          .map(SavedAccount.fromJson)
          .where((a) => a.identifier.trim().isNotEmpty)
          .toList()
        ..sort((a, b) => b.lastUsedAt.compareTo(a.lastUsedAt));
      return list;
    } catch (_) {
      return [];
    }
  }

  static Future<void> save({
    required String appKey,
    required String identifier,
    required String displayName,
    required UserRole role,
    String? password,
  }) async {
    final cleanId = identifier.trim();
    if (cleanId.isEmpty) return;
    try {
      final existing = await load(appKey: appKey);
      existing.removeWhere(
          (a) => a.identifier.toLowerCase() == cleanId.toLowerCase());
      existing.insert(
        0,
        SavedAccount(
          identifier: cleanId,
          displayName: displayName.trim().isEmpty ? cleanId : displayName.trim(),
          role: role,
          lastUsedAt: DateTime.now(),
          password: password,
        ),
      );
      final trimmed = existing.take(5).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_prefKeyPrefix$appKey',
        jsonEncode(trimmed.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  static Future<void> remove({
    required String appKey,
    required String identifier,
  }) async {
    try {
      final existing = await load(appKey: appKey);
      existing.removeWhere(
          (a) => a.identifier.toLowerCase() == identifier.trim().toLowerCase());
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_prefKeyPrefix$appKey',
        jsonEncode(existing.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }
}
