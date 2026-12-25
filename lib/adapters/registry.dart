import '../core/discovery.dart';
import '../core/http.dart';
import '../data/profile_repository.dart';
import 'brands/asus_adapter.dart';
import 'brands/dlink_adapter.dart';
import 'brands/huawei_adapter.dart';
import 'brands/linksys_adapter.dart';
import 'brands/mercusys_adapter.dart';
import 'brands/netgear_adapter.dart';
import 'brands/tenda_adapter.dart';
import 'brands/tianyi_adapter.dart';
import 'brands/tplink_adapter.dart';
import 'brands/xiaomi_adapter.dart';
import 'brands/zte_adapter.dart';
import 'model_profile.dart';
import 'profile_engine.dart';

typedef AdapterBuilder = ProfileBasedAdapter Function(RouterHttp, RouterEndpoint, ModelProfile);

class AdapterRegistry {
  AdapterRegistry(this.repo);

  final ProfileRepository repo;

  static final Map<String, AdapterBuilder> _builders = {
    'Tianyi': (h, e, p) => TianyiAdapter(h, e, p),
    'TP-Link': (h, e, p) => TpLinkAdapter(h, e, p),
    'ZTE': (h, e, p) => ZteAdapter(h, e, p),
    'Huawei': (h, e, p) => HuaweiAdapter(h, e, p),
    'Tenda': (h, e, p) => TendaAdapter(h, e, p),
    'D-Link': (h, e, p) => DLinkAdapter(h, e, p),
    'Mercusys': (h, e, p) => MercusysAdapter(h, e, p),
    'Netgear': (h, e, p) => NetgearAdapter(h, e, p),
    'Xiaomi': (h, e, p) => XiaomiAdapter(h, e, p),
    'Asus': (h, e, p) => AsusAdapter(h, e, p),
    'Linksys': (h, e, p) => LinksysAdapter(h, e, p),
  };

  List<String> get brands => _builders.keys.toList();

  ProfileBasedAdapter create(ModelProfile profile, RouterEndpoint endpoint) {
    final builder = _builders[profile.brand] ?? (h, e, p) => ProfileBasedAdapter(h, e, p);
    return builder(RouterHttp(), endpoint, profile);
  }

  /// Picks the profile that matches the router we found. The login page is
  /// fetched once and scored against each profile's detect keywords.
  Future<ProfileBasedAdapter> detect(
    RouterEndpoint endpoint, {
    String? brandHint,
    void Function(String)? onProgress,
  }) async {
    final probeHttp = RouterHttp(timeout: const Duration(seconds: 6));
    final bodies = <String>[];
    for (final path in {'/', if (endpoint.loginPath != null) endpoint.loginPath!}) {
      try {
        final res = await probeHttp.get('${endpoint.baseUrl}$path');
        bodies.add(res.body);
      } catch (_) {}
    }
    probeHttp.close();
    final body = bodies.join('\n').toLowerCase();
    final title = (endpoint.title ?? '').toLowerCase();

    final candidates = brandHint == null
        ? repo.profiles
        : repo.profiles.where((p) => p.brand.toLowerCase() == brandHint.toLowerCase()).toList();
    final pool = candidates.isEmpty ? repo.profiles : candidates;

    ModelProfile best = pool.first;
    var bestScore = -1;
    for (final p in pool) {
      var score = 0;
      for (final k in p.detectKeywords) {
        if (body.contains(k.toLowerCase())) score += 3;
      }
      if (endpoint.vendorId != null && p.brand.toLowerCase() == endpoint.vendorId!.toLowerCase()) score += 5;
      if (title.contains(p.brand.toLowerCase())) score += 2;
      onProgress?.call('${p.label}: $score');
      if (score > bestScore) {
        bestScore = score;
        best = p;
      }
    }
    return create(best, endpoint);
  }

  List<ModelProfile> profilesForBrand(String brand) =>
      repo.profiles.where((p) => p.brand == brand).toList();
}
