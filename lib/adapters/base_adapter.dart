import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../core/discovery.dart';
import '../core/http.dart';
import '../data/models.dart';
import 'router_adapter.dart';

/// Shared HTTP plumbing for the profile driven adapters.
abstract class BaseRouterAdapter implements RouterAdapter {
  BaseRouterAdapter(this.http, RouterEndpoint endpoint, this.modelLabelValue)
      : _endpoint = endpoint;

  final RouterHttp http;
  final RouterEndpoint _endpoint;
  final String? modelLabelValue;
  bool _loggedIn = false;

  @override
  RouterEndpoint get endpoint => _endpoint;

  @override
  bool get isLoggedIn => _loggedIn;

  @override
  String? get modelLabel => modelLabelValue;

  void markLoggedIn(bool value) => _loggedIn = value;

  String url(String path) {
    if (path.startsWith('http')) return path;
    final p = path.startsWith('/') ? path : '/$path';
    return '${_endpoint.baseUrl}$p';
  }

  Future<HttpResult> get(String path, {Map<String, String>? headers}) async {
    try {
      return await http.get(url(path), headers: headers);
    } on Exception catch (e) {
      throw AdapterException(AdapterErrorKind.network, e.toString());
    }
  }

  Future<HttpResult> post(String path, Map<String, String> fields) async {
    try {
      return await http.postForm(url(path), fields);
    } on Exception catch (e) {
      throw AdapterException(AdapterErrorKind.network, e.toString());
    }
  }

  String encodePassword(String value, String encoding) {
    switch (encoding) {
      case 'sha256':
        return sha256.convert(utf8.encode(value)).toString();
      case 'md5':
        return md5.convert(utf8.encode(value)).toString();
      case 'base64':
        return base64Encode(utf8.encode(value));
      case 'plain':
      default:
        return value;
    }
  }

  @override
  Future<void> logout() async {
    _loggedIn = false;
    http.jar.clear();
  }

  @override
  void dispose() {
    http.close();
  }

  @override
  Future<RouterInfo> login(String username, String password) async {
    throw AdapterException(AdapterErrorKind.unsupported, 'login() is not implemented for $id');
  }

  @override
  Future<List<RouterDevice>> fetchDevices() async {
    throw AdapterException(AdapterErrorKind.unsupported, 'devices are not implemented for $id');
  }

  @override
  Future<void> setBlocked(String mac, bool blocked) async {
    throw AdapterException(AdapterErrorKind.unsupported, 'blocking is not implemented for $id');
  }

  @override
  Future<WifiConfig> fetchWifi() async {
    throw AdapterException(AdapterErrorKind.unsupported, 'Wi-Fi settings are not implemented for $id');
  }

  @override
  Future<void> applyWifi(WifiConfig config) async {
    throw AdapterException(AdapterErrorKind.unsupported, 'Wi-Fi settings are not implemented for $id');
  }
}
