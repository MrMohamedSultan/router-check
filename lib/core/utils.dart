import 'package:flutter/material.dart';

final RegExp _macRegex = RegExp(r'^([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}$');
final RegExp _ipRegex = RegExp(r'^((25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\.){3}(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)$');

String normalizeMac(String mac) {
  final cleaned = mac.trim().replaceAll('-', ':').toUpperCase();
  return cleaned;
}

bool isValidMac(String mac) => _macRegex.hasMatch(mac.trim());

bool isValidIp(String ip) => _ipRegex.hasMatch(ip.trim());

String macKey(String mac) => normalizeMac(mac).replaceAll(':', '');

enum DeviceKind { phone, tablet, laptop, tv, iot, router, unknown }

/// Best-effort device type from the MAC vendor prefix.
DeviceKind guessDeviceKind(String? mac, {String? name}) {
  final n = (name ?? '').toLowerCase();
  if (n.contains('iphone') || n.contains('samsung') || n.contains('redmi') || n.contains('oppo') ||
      n.contains('vivo') || n.contains('huawei') || n.contains('pixel') || n.contains('infinix') ||
      n.contains('realme') || n.contains('android') || n.contains('mobile')) {
    return DeviceKind.phone;
  }
  if (n.contains('ipad') || n.contains('tab')) return DeviceKind.tablet;
  if (n.contains('tv') || n.contains('roku') || n.contains('chromecast') || n.contains('mi box')) {
    return DeviceKind.tv;
  }
  if (n.contains('laptop') || n.contains('pc') || n.contains('desktop') || n.contains('macbook') ||
      n.contains('windows')) {
    return DeviceKind.laptop;
  }
  if (n.contains('router') || n.contains('ont') || n.contains('gateway')) return DeviceKind.router;
  if (n.contains('cam') || n.contains('plug') || n.contains('bulb') || n.contains('sensor') ||
      n.contains('alexa') || n.contains('echo') || n.contains('tuya')) {
    return DeviceKind.iot;
  }
  final prefix = (mac ?? '').replaceAll(':', '').toUpperCase();
  if (prefix.length >= 6) {
    final oui = prefix.substring(0, 6);
    if (_appleOuis.contains(oui)) return DeviceKind.phone;
    if (_samsungOuis.contains(oui)) return DeviceKind.phone;
    if (_xiaomiOuis.contains(oui)) return DeviceKind.phone;
    if (_tvOuis.contains(oui)) return DeviceKind.tv;
    if (_iotOuis.contains(oui)) return DeviceKind.iot;
  }
  return DeviceKind.unknown;
}

const Set<String> _appleOuis = {'F0766F', 'ACBC32', 'F0B0E7', '3C2EFF', 'A4C361', 'D0817A', '1C1AC0'};
const Set<String> _samsungOuis = {'B4EF39', '8C7712', 'D0176A', 'F49F54', 'E8508B'};
const Set<String> _xiaomiOuis = {'F0B429', '64CC2E', '7811DC', '9C99A0'};
const Set<String> _tvOuis = {'D83134', '8CAAB5', 'B0C554', 'F8D0AC'};
const Set<String> _iotOuis = {'18B430', '68C63A', 'D8F15B', '50F14A'};

String deviceKindLabelKey(DeviceKind kind) {
  switch (kind) {
    case DeviceKind.phone:
      return 'type_phone';
    case DeviceKind.tablet:
      return 'type_tablet';
    case DeviceKind.laptop:
      return 'type_laptop';
    case DeviceKind.tv:
      return 'type_tv';
    case DeviceKind.iot:
      return 'type_iot';
    case DeviceKind.router:
      return 'type_router';
    case DeviceKind.unknown:
      return 'type_unknown';
  }
}

IconData deviceKindIcon(DeviceKind kind) {
  switch (kind) {
    case DeviceKind.phone:
      return Icons.smartphone;
    case DeviceKind.tablet:
      return Icons.tablet_android;
    case DeviceKind.laptop:
      return Icons.laptop;
    case DeviceKind.tv:
      return Icons.tv;
    case DeviceKind.iot:
      return Icons.sensors;
    case DeviceKind.router:
      return Icons.router;
    case DeviceKind.unknown:
      return Icons.devices_other;
  }
}

String formatMbps(double value) {
  if (value <= 0) return '0.0';
  if (value >= 100) return value.toStringAsFixed(0);
  return value.toStringAsFixed(1);
}

String formatBytes(int bytes) {
  const units = ['B', 'KB', 'MB', 'GB'];
  double size = bytes.toDouble();
  int unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  return '${size.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
}
