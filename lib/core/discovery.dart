import 'dart:async';
import 'dart:io';

import 'http.dart';

class RouterEndpoint {
  RouterEndpoint({
    required this.ip,
    required this.baseUrl,
    this.title,
    this.vendorId,
    this.model,
    this.loginPath,
    this.https = false,
  });

  final String ip;
  final String baseUrl;
  final String? title;
  final String? vendorId;
  final String? model;
  final String? loginPath;
  final bool https;

  Map<String, dynamic> toJson() => {
        'ip': ip,
        'baseUrl': baseUrl,
        'title': title,
        'vendorId': vendorId,
        'model': model,
        'loginPath': loginPath,
        'https': https,
      };
}

class DiscoveryResult {
  DiscoveryResult({required this.endpoints, this.best});

  final List<RouterEndpoint> endpoints;
  final RouterEndpoint? best;

  bool get found => best != null;
}

/// Finds the home gateway without platform plugins: read the phone's IPv4
/// addresses, then probe the usual gateway addresses on that subnet.
class RouterDiscovery {
  static const List<String> knownGateways = [
    '192.168.1.1',
    '192.168.0.1',
    '192.168.100.1',
    '192.168.8.1',
    '192.168.0.254',
    '10.0.0.1',
    '192.168.10.1',
    '192.168.2.1',
    '192.168.31.1',
    '192.168.50.1',
  ];

  static const Map<String, List<String>> _vendorMarkers = {
    'tianyi': ['tianyi', '天翼', 'e8-c', 'ont'],
    'zte': ['zte', 'getpage.gch', 'f660', 'f609', 'zxic'],
    'huawei': ['huawei', 'hg8245', 'echolife', 'hg8'],
    'tplink': ['tp-link', 'tplink', 'archer', 'tl-wr', 'tl-wr740'],
    'tenda': ['tenda'],
    'dlink': ['d-link', 'dlink', 'dir-'],
    'mercusys': ['mercusys', 'mw3', 'mw30'],
    'netgear': ['netgear', 'nighthawk', 'r7000', 'rax'],
    'xiaomi': ['miwifi', 'xiaomi', 'mi router', 'mi-router'],
    'asus': ['asus', 'asuswrt', 'rt-ac', 'rt-ax'],
    'linksys': ['linksys', 'velop', 'ea6'],
  };

  Future<List<String>> localIpv4() async {
    final result = <String>[];
    try {
      final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
      for (final i in interfaces) {
        for (final a in i.addresses) {
          if (!a.isLoopback) result.add(a.address);
        }
      }
    } catch (_) {}
    return result;
  }

  List<String> candidateGateways(List<String> localIps) {
    final candidates = <String>{};
    for (final ip in localIps) {
      final parts = ip.split('.');
      if (parts.length == 4) {
        final prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
        candidates.add('$prefix.1');
        candidates.add('$prefix.254');
      }
    }
    candidates.addAll(knownGateways);
    return candidates.toList();
  }

  /// Probe one address the user typed in by hand.
  Future<RouterEndpoint> scanManual(String ip) async {
    final clean = ip.trim();
    final endpoint = await _probe(clean, const Duration(seconds: 5));
    return endpoint ??
        RouterEndpoint(ip: clean, baseUrl: 'http://$clean', title: null);
  }

  Future<DiscoveryResult> scan({
    void Function(String message)? onProgress,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final ips = await localIpv4();
    final candidates = candidateGateways(ips);
    final found = <RouterEndpoint>[];
    for (final ip in candidates) {
      onProgress?.call(ip);
      final endpoint = await _probe(ip, timeout);
      if (endpoint != null) found.add(endpoint);
      if (found.length >= 3) break;
    }
    found.sort((a, b) => (b.vendorId != null ? 1 : 0) - (a.vendorId != null ? 1 : 0));
    return DiscoveryResult(endpoints: found, best: found.isEmpty ? null : found.first);
  }

  Future<RouterEndpoint?> _probe(String ip, Duration timeout) async {
    for (final scheme in ['http', 'https']) {
      final base = '$scheme://$ip';
      final http = RouterHttp(timeout: timeout);
      try {
        final res = await http.get('$base/');
        if (res.status > 0 && res.body.isNotEmpty) {
          final title = RegExp(r'<title[^>]*>([\s\S]*?)</title>', caseSensitive: false)
              .firstMatch(res.body)
              ?.group(1)
              ?.trim();
          final lower = '${title ?? ''} ${res.body.substring(0, res.body.length > 4000 ? 4000 : res.body.length)}'
              .toLowerCase();
          String? vendor;
          for (final entry in _vendorMarkers.entries) {
            if (entry.value.any(lower.contains)) {
              vendor = entry.key;
              break;
            }
          }
          final loginPath = _findLoginPath(res.body);
          return RouterEndpoint(
            ip: ip,
            baseUrl: base,
            title: title,
            vendorId: vendor,
            loginPath: loginPath,
            https: scheme == 'https',
          );
        }
      } catch (_) {
        // try the next scheme
      } finally {
        http.close();
      }
    }
    return null;
  }

  String? _findLoginPath(String html) {
    final form = RegExp('<form[^>]*action=["\']([^"\']+)["\']', caseSensitive: false).firstMatch(html);
    if (form != null) return form.group(1);
    final candidates = ['/login.gch', '/cgi-bin/luci', '/login.cgi', '/userRpm/LoginRpm.htm', '/login.html'];
    for (final c in candidates) {
      if (html.toLowerCase().contains(c.toLowerCase())) return c;
    }
    return null;
  }
}
