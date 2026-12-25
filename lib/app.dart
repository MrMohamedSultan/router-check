import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/i18n.dart';
import 'core/theme.dart';
import 'data/models.dart';
import 'services/ads.dart';
import 'services/app_state.dart';
import 'ui/screens/devices_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/speed_screen.dart';
import 'ui/screens/wifi_screen.dart';
import 'ui/widgets/common.dart';

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final settings = state.settings;
    return MaterialApp(
      title: 'My RTR',
      debugShowCheckedModeBanner: false,
      locale: Locale(settings.language),
      supportedLocales: L10n.supportedLocales,
      localizationsDelegates: const [
        L10nDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (settings.themeMode) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.system => ThemeMode.system,
      },
      home: const RootShell(),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final tabs = [
      const HomeScreen(),
      const DevicesScreen(),
      const WifiScreen(),
      const SpeedScreen(),
    ];
    return Directionality(
      textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(Icons.router, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Text(context.t('app_name')),
            ],
          ),
          actions: [
            if (state.settings.mockMode)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.science_outlined, size: 16),
                  label: Text(context.t('mock_mode')),
                ),
              ),
            IconButton(
              tooltip: context.t('settings'),
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(child: IndexedStack(index: _index, children: tabs)),
              if (!state.settings.vip) const SafeArea(top: false, child: BannerAdWidget()),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) {
            setState(() => _index = i);
            if (i == 1) state.refreshDevices();
            if (i == 2) state.loadWifi();
            AdsService.instance.countAction();
          },
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: context.t('tab_home')),
            NavigationDestination(icon: const Icon(Icons.devices_outlined), selectedIcon: const Icon(Icons.devices), label: context.t('tab_devices')),
            NavigationDestination(icon: const Icon(Icons.wifi_outlined), selectedIcon: const Icon(Icons.wifi), label: context.t('tab_wifi')),
            NavigationDestination(icon: const Icon(Icons.speed_outlined), selectedIcon: const Icon(Icons.speed), label: context.t('tab_speed')),
          ],
        ),
      ),
    );
  }
}
