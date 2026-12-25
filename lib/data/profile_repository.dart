import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../adapters/model_profile.dart';

class ProfileRepository {
  ProfileRepository._(this.profiles);

  final List<ModelProfile> profiles;

  static const List<String> assetPaths = [
    'assets/profiles/tianyi.json',
    'assets/profiles/zte.json',
    'assets/profiles/huawei.json',
    'assets/profiles/tplink.json',
    'assets/profiles/tenda.json',
    'assets/profiles/dlink.json',
    'assets/profiles/mercusys.json',
    'assets/profiles/netgear.json',
    'assets/profiles/xiaomi.json',
    'assets/profiles/asus.json',
    'assets/profiles/linksys.json',
  ];

  static ProfileRepository? _instance;

  static Future<ProfileRepository> load() async {
    if (_instance != null) return _instance!;
    final profiles = <ModelProfile>[];
    for (final path in assetPaths) {
      try {
        final raw = await rootBundle.loadString(path);
        final decoded = jsonDecode(raw);
        final list = decoded is List ? decoded : [decoded];
        for (final item in list) {
          profiles.add(ModelProfile.fromJson(item as Map<String, dynamic>));
        }
      } catch (_) {
        // A broken profile must not take the app down.
      }
    }
    _instance = ProfileRepository._(profiles);
    return _instance!;
  }

  List<ModelProfile> byBrand(String brand) =>
      profiles.where((p) => p.brand.toLowerCase() == brand.toLowerCase()).toList();

  ModelProfile? byId(String id) {
    for (final p in profiles) {
      if (p.id == id) return p;
    }
    return null;
  }

  Set<String> get brands => profiles.map((p) => p.brand).toSet();
}
