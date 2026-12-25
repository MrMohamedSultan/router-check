import 'dart:io';

import '../adapters/model_profile.dart';
import '../data/models.dart';
import 'discovery.dart';
import 'http.dart';

/// Builds the text report the user shares so a model profile can be tuned.
/// It lists pages and form field *names* only: no values, no passwords, no
/// cookies, no tokens.
class DiagnosticsService {
  DiagnosticsService({required this.http, required this.endpoint, this.profile});

  final RouterHttp http;
  final RouterEndpoint endpoint;
  final ModelProfile? profile;

  Future<String> build({List<String>? extraPaths}) async {
    final buffer = StringBuffer();
    final now = DateTime.now();
    buffer.writeln('My RTR diagnostics report');
    buffer.writeln('Generated: ${now.toIso8601String()}');
    buffer.writeln('Platform: ${Platform.operatingSystem} ${Platform.operatingSystemVersion}');
    buffer.writeln('Router IP: ${endpoint.ip}');
    buffer.writeln('Base URL: ${endpoint.baseUrl}');
    buffer.writeln('Page title: ${endpoint.title ?? '-'}');
    buffer.writeln('Vendor guess: ${endpoint.vendorId ?? '-'}');
    buffer.writeln('Profile in use: ${profile?.id ?? '-'} (${profile?.label ?? '-'})');
    buffer.writeln('');

    final localIps = await RouterDiscovery().localIpv4();
    buffer.writeln('Phone IPv4 addresses: ${localIps.isEmpty ? '-' : localIps.join(', ')}');
    buffer.writeln('');

    final paths = <String>{
      '/',
      if (endpoint.loginPath != null) endpoint.loginPath!,
      if (profile != null) ...profile!.loginPaths,
      if (profile?.login != null) profile!.login!.submitPath,
      if (profile?.devices != null) profile!.devices!.path,
      if (profile?.wifi != null) profile!.wifi!.getPath,
      if (profile?.block?.pagePath != null) profile!.block!.pagePath!,
      if (extraPaths != null) ...extraPaths,
    }.toList();

    buffer.writeln('== Pages (${paths.length}) ==');
    for (final path in paths) {
      buffer.writeln('');
      buffer.writeln('--- $path');
      try {
        final res = await http.get(_absolute(path));
        buffer.writeln('status: ${res.status}');
        buffer.writeln('bytes: ${res.body.length}');
        buffer.writeln('title: ${_title(res.body)}');
        buffer.writeln('looks like a login page: ${_looksLikeLogin(res.body)}');
        final forms = _forms(res.body);
        if (forms.isEmpty) {
          buffer.writeln('forms: none');
        } else {
          for (final f in forms) {
            buffer.writeln('form action: ${f.action}');
            buffer.writeln('form method: ${f.method}');
            buffer.writeln('form fields: ${f.fields.isEmpty ? '-' : f.fields.join(', ')}');
          }
        }
        final tables = _tables(res.body);
        if (tables.isNotEmpty) {
          for (var i = 0; i < tables.length; i++) {
            buffer.writeln('table[$i] rows: ${tables[i].rows} headers: ${tables[i].headers.join(' | ')}');
          }
        }
        final scripts = RegExp(r'var\s+([A-Za-z0-9_]+)\s*=\s*\[').allMatches(res.body).map((m) => m.group(1)!).toSet();
        if (scripts.isNotEmpty) buffer.writeln('js arrays: ${scripts.join(', ')}');
      } catch (e) {
        buffer.writeln('error: $e');
      }
    }

    buffer.writeln('');
    buffer.writeln('== Note ==');
    buffer.writeln('This report contains page paths, form field names and counts only.');
    buffer.writeln('No password, token, cookie or session value is included.');
    return buffer.toString();
  }

  String _absolute(String path) {
    if (path.startsWith('http')) return path;
    return '${endpoint.baseUrl}${path.startsWith('/') ? '' : '/'}$path';
  }

  String _title(String html) {
    final m = RegExp(r'<title[^>]*>([\s\S]*?)</title>', caseSensitive: false).firstMatch(html);
    return m?.group(1)?.trim() ?? '-';
  }

  bool _looksLikeLogin(String html) {
    final lower = html.toLowerCase();
    return lower.contains('password') || lower.contains('passwd') || lower.contains('login');
  }

  List<_FormInfo> _forms(String html) {
    final result = <_FormInfo>[];
    for (final m in RegExp(r'<form([\s\S]*?)</form>', caseSensitive: false).allMatches(html)) {
      final tag = RegExp(r'<form[^>]*>', caseSensitive: false).firstMatch(m.group(0) ?? '')?.group(0) ?? '';
      final action = RegExp("action=[\"']([^\"']*)[\"']", caseSensitive: false).firstMatch(tag)?.group(1) ?? '-';
      final method = RegExp("method=[\"']([^\"']*)[\"']", caseSensitive: false).firstMatch(tag)?.group(1) ?? 'get';
      final fields = <String>[];
      for (final input in RegExp(r'<input[^>]*>', caseSensitive: false).allMatches(m.group(0) ?? '')) {
        final tagText = input.group(0) ?? '';
        final name = RegExp("name=[\"']([^\"']*)[\"']", caseSensitive: false).firstMatch(tagText)?.group(1);
        final type = RegExp("type=[\"']([^\"']*)[\"']", caseSensitive: false).firstMatch(tagText)?.group(1) ?? 'text';
        final id = RegExp("id=[\"']([^\"']*)[\"']", caseSensitive: false).firstMatch(tagText)?.group(1);
        if (name == null && id == null) continue;
        fields.add('${name ?? id}(type=$type${name != null && id != null ? ', id=$id' : ''})');
      }
      for (final select in RegExp(r'<select[^>]*>', caseSensitive: false).allMatches(m.group(0) ?? '')) {
        final name = RegExp("name=[\"']([^\"']*)[\"']", caseSensitive: false).firstMatch(select.group(0) ?? '')?.group(1);
        if (name != null) fields.add('$name(select)');
      }
      result.add(_FormInfo(action: action, method: method, fields: fields));
    }
    return result;
  }

  List<_TableInfo> _tables(String html) {
    final result = <_TableInfo>[];
    for (final t in RegExp(r'<table[\s\S]*?</table>', caseSensitive: false).allMatches(html)) {
      final rows = RegExp(r'<tr[\s\S]*?</tr>', caseSensitive: false).allMatches(t.group(0) ?? '').length;
      final headers = <String>[];
      for (final h in RegExp(r'<th[^>]*>([\s\S]*?)</th>', caseSensitive: false).allMatches(t.group(0) ?? '')) {
        headers.add(h.group(1)!.replaceAll(RegExp(r'<[^>]*>'), '').trim());
      }
      result.add(_TableInfo(rows: rows, headers: headers));
    }
    return result;
  }
}

class _FormInfo {
  _FormInfo({required this.action, required this.method, required this.fields});
  final String action;
  final String method;
  final List<String> fields;
}

class _TableInfo {
  _TableInfo({required this.rows, required this.headers});
  final int rows;
  final List<String> headers;
}

String reportFileName() {
  final now = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return 'myrtr-diagnostics-${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}.txt';
}

String summarizeDevices(List<RouterDevice> devices) =>
    devices.map((d) => '${d.displayName} ${d.ip ?? ''} ${d.mac}').join('\n');
