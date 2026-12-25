import 'package:flutter_test/flutter_test.dart';
import 'package:router_check/adapters/mock_adapter.dart';
import 'package:router_check/adapters/model_profile.dart';
import 'package:router_check/core/utils.dart';
import 'package:router_check/data/models.dart';

void main() {
  group('MAC handling', () {
    test('accepts colon and dash formats', () {
      expect(isValidMac('AA:BB:CC:DD:EE:FF'), isTrue);
      expect(isValidMac('aa-bb-cc-dd-ee-ff'), isTrue);
      expect(isValidMac('AABBCCDDEEFF'), isFalse);
      expect(isValidMac('ZZ:BB:CC:DD:EE:FF'), isFalse);
    });

    test('normalizes to upper case colons', () {
      expect(normalizeMac('aa-bb-cc-dd-ee-ff'), 'AA:BB:CC:DD:EE:FF');
      expect(macKey('aa:bb:cc:dd:ee:ff'), 'AABBCCDDEEFF');
    });
  });

  group('IP validation', () {
    test('accepts private router addresses', () {
      expect(isValidIp('192.168.1.1'), isTrue);
      expect(isValidIp('10.0.0.254'), isTrue);
      expect(isValidIp('192.168.1.256'), isFalse);
      expect(isValidIp('router.local'), isFalse);
    });
  });

  group('device type guessing', () {
    test('uses the name when present', () {
      expect(guessDeviceKind('AA:BB:CC:DD:EE:FF', name: 'Mohamed iPhone'), DeviceKind.phone);
      expect(guessDeviceKind('AA:BB:CC:DD:EE:FF', name: 'Living Room TV'), DeviceKind.tv);
      expect(guessDeviceKind('AA:BB:CC:DD:EE:FF', name: 'MacBook Air'), DeviceKind.laptop);
    });

    test('falls back to unknown', () {
      expect(guessDeviceKind('02:00:00:00:00:01'), DeviceKind.unknown);
    });
  });

  group('profile parsing', () {
    test('reads a Tianyi style profile', () {
      final profile = ModelProfile.fromJson({
        'id': 'tianyi_ont_zte',
        'brand': 'Tianyi',
        'label': 'Tianyi ONT',
        'detect': ['tianyi'],
        'loginPaths': ['/'],
        'login': {
          'submitPath': '/login.gch',
          'userField': 'Frm_Username',
          'passField': 'Frm_Password',
          'passEncoding': 'sha256',
        },
        'devices': {
          'path': '/getpage.gch',
          'parser': 'htmlTable',
          'columns': {'name': 0, 'ip': 1, 'mac': 2},
        },
      });
      expect(profile.id, 'tianyi_ont_zte');
      expect(profile.login?.submitPath, '/login.gch');
      expect(profile.devices?.columns['mac'], 2);
      expect(profile.detectKeywords, contains('tianyi'));
    });
  });

  group('demo adapter', () {
    test('logs in, lists devices and blocks a MAC', () async {
      final adapter = MockRouterAdapter();
      await adapter.login('demo', 'demo');
      expect(adapter.isLoggedIn, isTrue);
      final devices = await adapter.fetchDevices();
      expect(devices, isNotEmpty);
      final mac = devices.first.mac;
      await adapter.setBlocked(mac, true);
      final after = await adapter.fetchDevices();
      expect(after.firstWhere((d) => d.mac == mac).blocked, isTrue);
      await adapter.setBlocked(mac, false);
      final again = await adapter.fetchDevices();
      expect(again.firstWhere((d) => d.mac == mac).blocked, isFalse);
    });

    test('changes Wi-Fi settings', () async {
      final adapter = MockRouterAdapter();
      await adapter.login('demo', 'demo');
      await adapter.applyWifi(WifiConfigStub.make('HomeNet', 'password123', true));
      final wifi = await adapter.fetchWifi();
      expect(wifi.ssid, 'HomeNet');
      expect(wifi.hidden, isTrue);
    });
  });
}

class WifiConfigStub {
  static make(String ssid, String pass, bool hidden) =>
      WifiConfig(ssid: ssid, password: pass, hidden: hidden);
}
