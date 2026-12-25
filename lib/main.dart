import 'package:flutter/material.dart';

import 'app.dart';
import 'data/profile_repository.dart';
import 'data/stores.dart';
import 'services/ads.dart';
import 'services/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settingsStore = await SettingsStore.load();
  final profiles = await ProfileRepository.load();
  final state = AppState(
    settingsStore: settingsStore,
    credentials: CredentialsStore(),
    profiles: profiles,
  );
  await state.init();
  await AdsService.instance.init(adsEnabled: !state.settings.vip);
  runApp(AppScope(state: state, child: const MyApp()));
}
