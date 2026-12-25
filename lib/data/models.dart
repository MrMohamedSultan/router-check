import '../core/utils.dart';

class RouterDevice {
  RouterDevice({
    required this.mac,
    this.name,
    this.ip,
    this.kind = DeviceKind.unknown,
    this.blocked = false,
    this.online = true,
    this.extra = const {},
  });

  final String mac;
  String? name;
  String? ip;
  DeviceKind kind;
  bool blocked;
  bool online;
  Map<String, String> extra;

  String get displayName {
    final n = (name ?? '').trim();
    if (n.isEmpty) return mac;
    return n;
  }

  Map<String, dynamic> toJson() => {
        'mac': mac,
        'name': name,
        'ip': ip,
        'kind': kind.name,
        'blocked': blocked,
        'online': online,
        'extra': extra,
      };

  static RouterDevice fromJson(Map<String, dynamic> json) => RouterDevice(
        mac: json['mac'] as String? ?? '',
        name: json['name'] as String?,
        ip: json['ip'] as String?,
        kind: DeviceKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => DeviceKind.unknown,
        ),
        blocked: json['blocked'] as bool? ?? false,
        online: json['online'] as bool? ?? true,
        extra: (json['extra'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? const {},
      );
}

class WifiConfig {
  WifiConfig({required this.ssid, this.password = '', this.hidden = false, this.band = '2.4G'});

  final String ssid;
  final String password;
  final bool hidden;
  final String band;
}

class RouterInfo {
  RouterInfo({
    this.vendor,
    this.model,
    this.firmware,
    this.uptime,
    this.wanIp,
    this.extra = const {},
  });

  final String? vendor;
  final String? model;
  final String? firmware;
  final String? uptime;
  final String? wanIp;
  final Map<String, String> extra;
}

class SpeedEntry {
  SpeedEntry({required this.at, required this.downloadMbps, required this.uploadMbps, required this.pingMs});
  final DateTime at;
  final double downloadMbps;
  final double uploadMbps;
  final double pingMs;

  Map<String, dynamic> toJson() => {
        'at': at.toIso8601String(),
        'down': downloadMbps,
        'up': uploadMbps,
        'ping': pingMs,
      };

  static SpeedEntry fromJson(Map<String, dynamic> j) => SpeedEntry(
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
        downloadMbps: (j['down'] as num?)?.toDouble() ?? 0,
        uploadMbps: (j['up'] as num?)?.toDouble() ?? 0,
        pingMs: (j['ping'] as num?)?.toDouble() ?? 0,
      );
}

enum AppThemeMode { system, light, dark }

class AppSettings {
  AppSettings({
    this.language = 'ar',
    this.themeMode = AppThemeMode.system,
    this.mockMode = false,
    this.vip = false,
    this.autoRefresh = true,
    this.rememberLogin = false,
    this.lastRouterIp,
    this.preferredBrand,
  });

  String language;
  AppThemeMode themeMode;
  bool mockMode;
  bool vip;
  bool autoRefresh;
  bool rememberLogin;
  String? lastRouterIp;
  String? preferredBrand;

  AppSettings copy() => AppSettings(
        language: language,
        themeMode: themeMode,
        mockMode: mockMode,
        vip: vip,
        autoRefresh: autoRefresh,
        rememberLogin: rememberLogin,
        lastRouterIp: lastRouterIp,
        preferredBrand: preferredBrand,
      );
}

class SavedLogin {
  SavedLogin({required this.ip, required this.username, required this.password});
  final String ip;
  final String username;
  final String password;
}
