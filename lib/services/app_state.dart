import 'package:flutter/foundation.dart';

import '../adapters/mock_adapter.dart';
import '../adapters/profile_engine.dart';
import '../adapters/registry.dart';
import '../adapters/router_adapter.dart';
import '../core/diagnostics.dart';
import '../core/discovery.dart';
import '../core/http.dart';
import '../core/speedtest.dart';
import '../data/models.dart';
import '../data/profile_repository.dart';
import '../data/stores.dart';

class AppState extends ChangeNotifier {
  AppState({
    required this.settingsStore,
    required this.credentials,
    required this.profiles,
  }) : registry = AdapterRegistry(profiles) {
    settings = settingsStore.read();
    history = settingsStore.readHistory();
  }

  final SettingsStore settingsStore;
  final CredentialsStore credentials;
  final ProfileRepository profiles;
  final AdapterRegistry registry;

  late AppSettings settings;
  late List<SpeedEntry> history;

  RouterEndpoint? endpoint;
  RouterAdapter? adapter;
  RouterInfo? info;
  List<RouterDevice> devices = [];
  WifiConfig? wifi;
  String? lastError;
  String? diagnosticsReport;
  String? scanningIp;

  bool discovering = false;
  bool connecting = false;
  bool loadingDevices = false;
  bool busy = false;
  String? busyLabel;

  bool get isConnected => adapter != null && (adapter?.isLoggedIn ?? false);
  bool get hasRouter => endpoint != null;
  bool get isMock => adapter is MockRouterAdapter;

  List<RouterDevice> get blockedDevices => devices.where((d) => d.blocked).toList();

  Future<void> init() async {
    if (settings.mockMode) {
      await _startMock();
    }
  }

  void _setBusy(String? label) {
    busy = label != null;
    busyLabel = label;
    notifyListeners();
  }

  Future<void> _startMock() async {
    adapter?.dispose();
    adapter = MockRouterAdapter(brand: settings.preferredBrand ?? 'Tianyi');
    endpoint = adapter!.endpoint;
    info = await adapter!.login('demo', 'demo');
    devices = await adapter!.fetchDevices();
    wifi = await adapter!.fetchWifi();
    notifyListeners();
  }

  Future<void> discover({String? manualIp}) async {
    if (settings.mockMode) {
      await _startMock();
      return;
    }
    discovering = true;
    lastError = null;
    scanningIp = null;
    notifyListeners();
    try {
      final discovery = RouterDiscovery();
      DiscoveryResult result;
      if (manualIp != null && manualIp.isNotEmpty) {
        final ep = await discovery.scanManual(manualIp);
        result = DiscoveryResult(endpoints: [ep], best: ep);
      } else {
        result = await discovery.scan(onProgress: (ip) {
          scanningIp = ip;
          notifyListeners();
        });
      }
      if (result.best == null) {
        lastError = 'network';
        endpoint = null;
      } else {
        endpoint = result.best;
        settings.lastRouterIp = result.best!.ip;
        await settingsStore.write(settings);
        final found = await registry.detect(result.best!, brandHint: settings.preferredBrand);
        adapter?.dispose();
        adapter = found;
      }
    } catch (e) {
      lastError = e.toString();
    } finally {
      discovering = false;
      scanningIp = null;
      notifyListeners();
    }
  }

  Future<bool> connect({
    required String username,
    required String password,
    String? brand,
    bool remember = false,
  }) async {
    if (adapter == null) {
      lastError = 'network';
      notifyListeners();
      return false;
    }
    connecting = true;
    lastError = null;
    notifyListeners();
    try {
      if (brand != null && brand.isNotEmpty && adapter!.brand != brand) {
        final candidates = registry.profilesForBrand(brand);
        if (candidates.isNotEmpty) {
          adapter?.dispose();
          adapter = registry.create(candidates.first, endpoint!);
        }
      }
      info = await adapter!.login(username, password);
      devices = await adapter!.fetchDevices();
      if (adapter!.capabilities.wifi) {
        try {
          wifi = await adapter!.fetchWifi();
        } catch (_) {}
      }
      settings.preferredBrand = adapter!.brand;
      await settingsStore.write(settings);
      if (remember && endpoint != null) {
        await credentials.save(SavedLogin(ip: endpoint!.ip, username: username, password: password));
      }
      return true;
    } on AdapterException catch (e) {
      lastError = e.kind == AdapterErrorKind.auth ? 'login' : e.message;
      return false;
    } catch (e) {
      lastError = e.toString();
      return false;
    } finally {
      connecting = false;
      notifyListeners();
    }
  }

  Future<void> refreshDevices() async {
    final a = adapter;
    if (a == null || !a.isLoggedIn) return;
    loadingDevices = true;
    notifyListeners();
    try {
      devices = await a.fetchDevices();
      lastError = null;
    } on AdapterException catch (e) {
      lastError = e.message;
    } catch (e) {
      lastError = e.toString();
    } finally {
      loadingDevices = false;
      notifyListeners();
    }
  }

  Future<bool> setBlocked(String mac, bool blocked) async {
    final a = adapter;
    if (a == null) return false;
    _setBusy(blocked ? 'block' : 'unblock');
    try {
      await a.setBlocked(mac, blocked);
      await refreshDevices();
      return true;
    } on AdapterException catch (e) {
      lastError = e.message;
      return false;
    } catch (e) {
      lastError = e.toString();
      return false;
    } finally {
      _setBusy(null);
    }
  }

  Future<void> loadWifi() async {
    final a = adapter;
    if (a == null || !a.capabilities.wifi) return;
    try {
      wifi = await a.fetchWifi();
      lastError = null;
    } catch (e) {
      lastError = e.toString();
    }
    notifyListeners();
  }

  Future<bool> saveWifi(WifiConfig config) async {
    final a = adapter;
    if (a == null) return false;
    _setBusy('wifi');
    try {
      await a.applyWifi(config);
      wifi = config;
      lastError = null;
      return true;
    } on AdapterException catch (e) {
      lastError = e.message;
      return false;
    } catch (e) {
      lastError = e.toString();
      return false;
    } finally {
      _setBusy(null);
    }
  }

  Future<SpeedTestOutcome?> runSpeedTest({void Function(SpeedTestProgress)? onProgress}) async {
    try {
      final outcome = await SpeedTestService().run(onProgress: onProgress);
      final entry = SpeedEntry(
        at: DateTime.now(),
        downloadMbps: outcome.downloadMbps,
        uploadMbps: outcome.uploadMbps,
        pingMs: outcome.pingMs,
      );
      history.insert(0, entry);
      history = history.take(10).toList();
      await settingsStore.appendHistory(entry);
      notifyListeners();
      return outcome;
    } catch (e) {
      lastError = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<String?> buildDiagnostics() async {
    final ep = endpoint;
    if (ep == null) return null;
    _setBusy('diagnostics');
    try {
      final http = RouterHttp();
      final report = await DiagnosticsService(
        http: http,
        endpoint: ep,
        profile: adapter is ProfileBasedAdapter ? (adapter as ProfileBasedAdapter).profile : null,
      ).build();
      http.close();
      diagnosticsReport = report;
      return report;
    } catch (e) {
      lastError = e.toString();
      return null;
    } finally {
      _setBusy(null);
    }
  }

  Future<void> updateSettings(void Function(AppSettings s) change) async {
    change(settings);
    await settingsStore.write(settings);
    if (settings.mockMode && adapter is! MockRouterAdapter) {
      await _startMock();
    } else if (!settings.mockMode && adapter is MockRouterAdapter) {
      adapter?.dispose();
      adapter = null;
      endpoint = null;
      devices = [];
      info = null;
      wifi = null;
    }
    notifyListeners();
  }

  Future<SavedLogin?> savedLogin() async {
    final ip = settings.lastRouterIp;
    if (ip == null) return null;
    return credentials.read(ip);
  }

  void disconnect() {
    adapter?.logout();
    adapter?.dispose();
    adapter = null;
    endpoint = null;
    devices = [];
    info = null;
    wifi = null;
    notifyListeners();
  }

  @override
  void dispose() {
    adapter?.dispose();
    super.dispose();
  }
}
