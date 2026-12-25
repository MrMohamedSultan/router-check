import 'dart:convert';

import '../core/discovery.dart';
import '../core/http.dart';
import '../core/utils.dart';
import '../data/models.dart';
import 'base_adapter.dart';
import 'model_profile.dart';
import 'router_adapter.dart';

/// Runs one ModelProfile: login, device list, MAC blocking and Wi-Fi settings,
/// all described by data from assets/profiles/*.json.
class ProfileBasedAdapter extends BaseRouterAdapter {
  ProfileBasedAdapter(RouterHttp http, RouterEndpoint endpoint, this.profile)
      : super(http, endpoint, profile.label);

  final ModelProfile profile;

  @override
  String get id => profile.id;

  @override
  String get brand => profile.brand;

  @override
  String get displayName => profile.label;

  @override
  RouterCapabilities get capabilities => RouterCapabilities(
        devices: profile.devices != null,
        block: profile.block != null,
        wifi: profile.wifi != null,
        hideSsid: profile.wifi != null && profile.wifi!.setFields.containsKey('hidden'),
      );

  @override
  Future<bool> probe(RouterEndpoint endpoint) async {
    for (final path in profile.loginPaths) {
      try {
        final res = await get(path);
        if (res.status >= 200 && res.status < 500) {
          final lower = res.body.toLowerCase();
          if (profile.detectKeywords.isEmpty ||
              profile.detectKeywords.any((k) => lower.contains(k.toLowerCase()))) {
            return true;
          }
        }
      } catch (_) {}
    }
    return false;
  }

  @override
  Future<RouterInfo> login(String username, String password) async {
    final spec = profile.login;
    if (spec == null) {
      throw AdapterException(AdapterErrorKind.unsupported, 'No login flow in profile ${profile.id}');
    }

    // Load the login page first: some firmwares need the session cookie or a
    // hidden token that is generated per page load.
    String? token;
    for (final path in profile.loginPaths) {
      try {
        final page = await get(path);
        if (spec.tokenPattern != null) {
          token = RegExp(spec.tokenPattern!).firstMatch(page.body)?.group(1);
        }
        if (page.body.isNotEmpty) break;
      } catch (_) {}
    }
    if (spec.tokenPath != null) {
      try {
        final res = await get(spec.tokenPath!);
        token = res.body.trim();
      } catch (_) {}
    }

    final fields = <String, String>{
      ...spec.extraFields,
      spec.userField: username,
      spec.passField: encodePassword(password, spec.passEncoding),
    };
    if (spec.tokenField != null && token != null && token.isNotEmpty) {
      fields[spec.tokenField!] = token;
    }

    if (spec.method == 'basic') {
      http.setBasicAuth(username, password);
    }

    final res = spec.method == 'json'
        ? await http.postBody(url(spec.submitPath), jsonEncode(fields))
        : await post(spec.submitPath, fields);

    final body = res.body.toLowerCase();
    final failed = spec.failureMarkers.any((m) => body.contains(m.toLowerCase())) ||
        (!res.ok && res.status != 302);
    final succeeded = spec.successMarkers.isEmpty
        ? !failed
        : spec.successMarkers.any((m) => body.contains(m.toLowerCase()));

    if (failed && !succeeded) {
      throw AdapterException(AdapterErrorKind.auth, 'Login rejected by ${profile.label}');
    }
    markLoggedIn(true);
    return RouterInfo(vendor: profile.brand, model: profile.label);
  }

  @override
  Future<List<RouterDevice>> fetchDevices() async {
    final spec = profile.devices;
    if (spec == null) {
      throw AdapterException(AdapterErrorKind.unsupported, 'No device page in profile ${profile.id}');
    }
    final res = await get(spec.path);
    if (!res.ok && res.body.isEmpty) {
      throw AdapterException(AdapterErrorKind.network, 'Device page returned ${res.status}');
    }
    final devices = _parseDevices(res.body, spec);
    if (spec.blockedListPath != null && spec.blockedMacPattern != null) {
      try {
        final blocked = await get(spec.blockedListPath!);
        final macs = RegExp(spec.blockedMacPattern!)
            .allMatches(blocked.body)
            .map((m) => macKey(m.group(0) ?? ''))
            .toSet();
        for (final d in devices) {
          if (macs.contains(macKey(d.mac))) d.blocked = true;
        }
      } catch (_) {}
    }
    return devices;
  }

  List<RouterDevice> _parseDevices(String body, DeviceSpec spec) {
    switch (spec.parser) {
      case 'jsArray':
        return _parseJsArray(body, spec);
      case 'json':
        return _parseJson(body, spec);
      case 'regex':
        return _parseRegex(body, spec);
      case 'htmlTable':
      default:
        return _parseTable(body, spec);
    }
  }

  List<RouterDevice> _parseTable(String body, DeviceSpec spec) {
    final tables = RegExp(r'<table[\s\S]*?</table>', caseSensitive: false).allMatches(body).toList();
    if (tables.isEmpty) return [];
    final table = tables[spec.tableIndex.clamp(0, tables.length - 1)].group(0) ?? '';
    final rows = RegExp(r'<tr[\s\S]*?</tr>', caseSensitive: false).allMatches(table);
    final devices = <RouterDevice>[];
    for (final row in rows) {
      final cells = RegExp(r'<t[dh][^>]*>([\s\S]*?)</t[dh]>', caseSensitive: false)
          .allMatches(row.group(0) ?? '')
          .map((m) => _stripTags(m.group(1) ?? ''))
          .toList();
      if (cells.isEmpty) continue;
      String? cell(Map<String, int> map, String key) {
        final idx = map[key];
        if (idx == null || idx >= cells.length) return null;
        return cells[idx];
      }

      final mac = _findMac(cells.join(' '));
      if (mac == null) continue;
      final ip = _findIp(cells.join(' '));
      devices.add(RouterDevice(
        mac: mac,
        ip: ip,
        name: cell(spec.columns, 'name'),
        kind: guessDeviceKind(mac, name: cell(spec.columns, 'name')),
      ));
    }
    return devices;
  }

  List<RouterDevice> _parseJsArray(String body, DeviceSpec spec) {
    final varName = spec.jsArrayVar ?? 'DHCPDynList';
    final match = RegExp('var\\s+$varName\\s*=\\s*\\[([\\s\\S]*?)\\];').firstMatch(body);
    if (match == null) return [];
    final items = RegExp(r'"([^"]*)"').allMatches(match.group(1) ?? '').map((m) => m.group(1) ?? '').toList();
    final devices = <RouterDevice>[];
    for (var i = 0; i + spec.jsRecordSize <= items.length; i += spec.jsRecordSize) {
      final record = items.sublist(i, i + spec.jsRecordSize);
      String? field(String key) {
        final idx = spec.jsFieldOrder.indexOf(key);
        if (idx < 0 || idx >= record.length) return null;
        return record[idx];
      }

      final mac = _findMac(record.join(' '));
      if (mac == null) continue;
      devices.add(RouterDevice(
        mac: mac,
        ip: field('ip') ?? _findIp(record.join(' ')),
        name: field('name'),
        kind: guessDeviceKind(mac, name: field('name')),
      ));
    }
    return devices;
  }

  List<RouterDevice> _parseJson(String body, DeviceSpec spec) {
    try {
      final decoded = jsonDecode(body);
      dynamic list = decoded;
      final key = spec.jsonListKey;
      if (key != null) {
        for (final part in key.split('.')) {
          if (list is Map) list = list[part];
        }
      }
      if (list is! List) return [];
      final devices = <RouterDevice>[];
      for (final item in list) {
        if (item is! Map) continue;
        final mac = _findMac('${item[spec.jsonFields['mac'] ?? 'mac'] ?? ''}');
        if (mac == null) continue;
        final name = item[spec.jsonFields['name'] ?? 'name']?.toString();
        devices.add(RouterDevice(
          mac: mac,
          ip: item[spec.jsonFields['ip'] ?? 'ip']?.toString(),
          name: name,
          kind: guessDeviceKind(mac, name: name),
        ));
      }
      return devices;
    } catch (_) {
      return [];
    }
  }

  List<RouterDevice> _parseRegex(String body, DeviceSpec spec) {
    final pattern = spec.regexPattern;
    if (pattern == null) return [];
    final devices = <RouterDevice>[];
    for (final m in RegExp(pattern, multiLine: true).allMatches(body)) {
      String? group(String key) {
        final idx = spec.regexGroups[key];
        if (idx == null) return null;
        try {
          return m.group(idx);
        } catch (_) {
          return null;
        }
      }

      final mac = _findMac(group('mac') ?? m.group(0) ?? '');
      if (mac == null) continue;
      devices.add(RouterDevice(
        mac: mac,
        ip: group('ip'),
        name: group('name'),
        kind: guessDeviceKind(mac, name: group('name')),
      ));
    }
    return devices;
  }

  @override
  Future<void> setBlocked(String mac, bool blocked) async {
    final spec = profile.block;
    if (spec == null) {
      throw AdapterException(AdapterErrorKind.unsupported, 'Blocking is not described for ${profile.id}');
    }
    final normalized = normalizeMac(mac);

    if (spec.mode == 'deviceAction') {
      final template = blocked ? spec.blockPathTemplate : spec.unblockPathTemplate;
      if (template == null) {
        throw AdapterException(AdapterErrorKind.unsupported, 'No block action in profile');
      }
      final res = await get(template.replaceAll('{{mac}}', normalized).replaceAll('{{macKey}}', macKey(normalized)));
      if (!res.ok) throw AdapterException(AdapterErrorKind.permission, 'Router answered ${res.status}');
      return;
    }

    // macFilter: read the current MAC filter list, change one entry, write back.
    var list = <String>[];
    if (spec.pagePath != null) {
      final page = await get(spec.pagePath!);
      if (spec.listPattern != null) {
        list = RegExp(spec.listPattern!)
            .allMatches(page.body)
            .map((m) => m.group(1) ?? m.group(0) ?? '')
            .where((e) => e.isNotEmpty)
            .toList();
      }
    }
    final key = macKey(normalized);
    list.removeWhere((e) => macKey(e) == key);
    if (blocked) list.add(normalized);

    final fields = <String, String>{};
    spec.fields.forEach((field, template) {
      fields[field] = template
          .replaceAll('{{mac}}', normalized)
          .replaceAll('{{macKey}}', key)
          .replaceAll('{{macList}}', list.join(spec.listSeparator))
          .replaceAll('{{count}}', '${list.length}');
    });
    if (spec.listField != null) {
      fields[spec.listField!] = list.join(spec.listSeparator);
    }
    final submit = spec.submitPath;
    if (submit == null) {
      throw AdapterException(AdapterErrorKind.unsupported, 'No submit path for MAC filter');
    }
    final res = await post(submit, fields);
    if (!res.ok && res.status != 302) {
      throw AdapterException(AdapterErrorKind.permission, 'Router answered ${res.status}');
    }
  }

  @override
  Future<WifiConfig> fetchWifi() async {
    final spec = profile.wifi;
    if (spec == null) {
      throw AdapterException(AdapterErrorKind.unsupported, 'Wi-Fi settings are not described for ${profile.id}');
    }
    final res = await get(spec.getPath);
    String pick(String key) {
      final pattern = spec.getPatterns[key];
      if (pattern == null) return '';
      final m = RegExp(pattern, caseSensitive: false).firstMatch(res.body);
      return m?.group(1) ?? '';
    }

    final hiddenRaw = pick('hidden');
    return WifiConfig(
      ssid: pick('ssid'),
      password: pick('password'),
      hidden: hiddenRaw == spec.hiddenValue || hiddenRaw.toLowerCase() == 'true',
    );
  }

  @override
  Future<void> applyWifi(WifiConfig config) async {
    final spec = profile.wifi;
    if (spec == null) {
      throw AdapterException(AdapterErrorKind.unsupported, 'Wi-Fi settings are not described for ${profile.id}');
    }
    final fields = <String, String>{...spec.extraFields};
    if (spec.setFields['ssid'] != null) fields[spec.setFields['ssid']!] = config.ssid;
    if (spec.setFields['password'] != null) {
      fields[spec.setFields['password']!] = encodePassword(config.password, spec.passEncoding);
    }
    if (spec.setFields['hidden'] != null) {
      fields[spec.setFields['hidden']!] = config.hidden ? spec.hiddenValue : spec.visibleValue;
    }
    final res = await post(spec.setPath, fields);
    if (!res.ok && res.status != 302) {
      throw AdapterException(AdapterErrorKind.permission, 'Router answered ${res.status}');
    }
  }

  String _stripTags(String value) => value
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  String? _findMac(String value) {
    final m = RegExp(r'([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}').firstMatch(value);
    return m == null ? null : normalizeMac(m.group(0)!);
  }

  String? _findIp(String value) {
    final m = RegExp(r'\b((25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\.){3}(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\b')
        .firstMatch(value);
    return m?.group(0);
  }
}
