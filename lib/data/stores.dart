import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class SettingsStore {
  SettingsStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<SettingsStore> load() async => SettingsStore(await SharedPreferences.getInstance());

  AppSettings read() {
    final theme = _prefs.getString('themeMode') ?? 'system';
    return AppSettings(
      language: _prefs.getString('language') ?? 'ar',
      themeMode: AppThemeMode.values.firstWhere(
        (m) => m.name == theme,
        orElse: () => AppThemeMode.system,
      ),
      mockMode: _prefs.getBool('mockMode') ?? false,
      vip: _prefs.getBool('vip') ?? false,
      autoRefresh: _prefs.getBool('autoRefresh') ?? true,
      rememberLogin: _prefs.getBool('rememberLogin') ?? false,
      lastRouterIp: _prefs.getString('lastRouterIp'),
      preferredBrand: _prefs.getString('preferredBrand'),
    );
  }

  Future<void> write(AppSettings s) async {
    await _prefs.setString('language', s.language);
    await _prefs.setString('themeMode', s.themeMode.name);
    await _prefs.setBool('mockMode', s.mockMode);
    await _prefs.setBool('vip', s.vip);
    await _prefs.setBool('autoRefresh', s.autoRefresh);
    await _prefs.setBool('rememberLogin', s.rememberLogin);
    if (s.lastRouterIp != null) await _prefs.setString('lastRouterIp', s.lastRouterIp!);
    if (s.preferredBrand != null) await _prefs.setString('preferredBrand', s.preferredBrand!);
  }

  List<SpeedEntry> readHistory() {
    final raw = _prefs.getString('speedHistory');
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => SpeedEntry.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> appendHistory(SpeedEntry entry) async {
    final list = readHistory()..insert(0, entry);
    final trimmed = list.take(10).toList();
    await _prefs.setString('speedHistory', jsonEncode(trimmed.map((e) => e.toJson()).toList()));
  }
}

/// Router credentials are only stored when the user opts in, and only in the
/// platform keystore (Android Keystore / iOS Keychain), never in plain prefs.
class CredentialsStore {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> save(SavedLogin login) async {
    final key = 'router_login_${login.ip}';
    await _storage.write(key: key, value: jsonEncode({'u': login.username, 'p': login.password}));
  }

  Future<SavedLogin?> read(String ip) async {
    final raw = await _storage.read(key: 'router_login_$ip');
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return SavedLogin(ip: ip, username: map['u'] as String, password: map['p'] as String);
    } catch (_) {
      return null;
    }
  }

  Future<void> delete(String ip) => _storage.delete(key: 'router_login_$ip');

  Future<void> clearAll() => _storage.deleteAll();
}
