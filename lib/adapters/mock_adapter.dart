import '../core/discovery.dart';
import '../data/models.dart';
import '../core/utils.dart';
import 'router_adapter.dart';

/// Demo adapter used by "Demo mode" and by the tests: no network at all.
class MockRouterAdapter implements RouterAdapter {
  MockRouterAdapter({String? brand}) : _brand = brand ?? 'Tianyi';

  final String _brand;
  bool _loggedIn = false;
  WifiConfig _wifi = WifiConfig(ssid: 'TE-DATA-5G', password: 'demo12345', hidden: false);

  final List<RouterDevice> _devices = [
    RouterDevice(mac: 'A4:C3:61:2E:9F:11', name: 'Mohamed iPhone', ip: '192.168.1.12', kind: DeviceKind.phone),
    RouterDevice(mac: '8C:77:12:44:0A:91', name: 'Samsung TV', ip: '192.168.1.15', kind: DeviceKind.tv),
    RouterDevice(mac: 'F0:B4:29:7C:33:02', name: 'Redmi Note 12', ip: '192.168.1.18', kind: DeviceKind.phone),
    RouterDevice(mac: '3C:2E:FF:01:AA:20', name: 'MacBook Air', ip: '192.168.1.21', kind: DeviceKind.laptop),
    RouterDevice(mac: '68:C6:3A:91:55:70', name: 'Tuya Plug', ip: '192.168.1.24', kind: DeviceKind.iot),
    RouterDevice(mac: 'B0:C5:54:12:88:3A', name: 'Chromecast', ip: '192.168.1.26', kind: DeviceKind.tv),
  ];

  @override
  String get id => 'mock';
  @override
  String get brand => _brand;
  @override
  String get displayName => 'Demo router ($_brand)';
  @override
  String? get modelLabel => 'Demo mode';
  @override
  RouterEndpoint get endpoint =>
      RouterEndpoint(ip: '192.168.1.1', baseUrl: 'http://192.168.1.1', title: 'Demo', vendorId: 'tianyi');
  @override
  bool get isLoggedIn => _loggedIn;
  @override
  RouterCapabilities get capabilities =>
      const RouterCapabilities(devices: true, block: true, wifi: true, hideSsid: true);

  @override
  Future<bool> probe(RouterEndpoint endpoint) async => true;

  @override
  Future<RouterInfo> login(String username, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _loggedIn = true;
    return RouterInfo(
      vendor: _brand,
      model: 'Demo ONT',
      firmware: 'V1.0.0_demo',
      uptime: '3 days 4 h',
      wanIp: '41.33.12.87',
    );
  }

  @override
  Future<List<RouterDevice>> fetchDevices() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return _devices.map((d) => RouterDevice(
          mac: d.mac,
          name: d.name,
          ip: d.ip,
          kind: d.kind,
          blocked: d.blocked,
          online: d.online,
        )).toList();
  }

  @override
  Future<void> setBlocked(String mac, bool blocked) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final key = macKey(mac);
    for (final d in _devices) {
      if (macKey(d.mac) == key) d.blocked = blocked;
    }
  }

  @override
  Future<WifiConfig> fetchWifi() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _wifi;
  }

  @override
  Future<void> applyWifi(WifiConfig config) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _wifi = config;
  }

  @override
  Future<void> logout() async => _loggedIn = false;

  @override
  void dispose() {}
}
