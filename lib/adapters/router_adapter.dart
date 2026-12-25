import '../core/discovery.dart';
import '../data/models.dart';

enum AdapterErrorKind { network, auth, unsupported, permission, parse, unknown }

class AdapterException implements Exception {
  AdapterException(this.kind, this.message);
  final AdapterErrorKind kind;
  final String message;
  @override
  String toString() => 'AdapterException(${kind.name}): $message';
}

class RouterCapabilities {
  const RouterCapabilities({
    this.devices = false,
    this.block = false,
    this.wifi = false,
    this.hideSsid = false,
    this.reboot = false,
  });

  final bool devices;
  final bool block;
  final bool wifi;
  final bool hideSsid;
  final bool reboot;
}

/// The contract every router brand implements. One file per brand lives in
/// lib/adapters/brands, all sharing this interface.
abstract class RouterAdapter {
  String get id;
  String get brand;
  String get displayName;
  String? get modelLabel;
  RouterCapabilities get capabilities;
  RouterEndpoint get endpoint;
  bool get isLoggedIn;

  Future<bool> probe(RouterEndpoint endpoint);
  Future<RouterInfo> login(String username, String password);
  Future<List<RouterDevice>> fetchDevices();
  Future<void> setBlocked(String mac, bool blocked);
  Future<WifiConfig> fetchWifi();
  Future<void> applyWifi(WifiConfig config);
  Future<void> logout();
  void dispose();
}
