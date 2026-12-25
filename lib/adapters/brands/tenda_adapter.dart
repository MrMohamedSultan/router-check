import '../../core/discovery.dart';
import '../../core/http.dart';
import '../model_profile.dart';
import '../profile_engine.dart';

/// Tenda adapter. All page/field knowledge lives in assets/profiles/tenda.json so a
/// new model for this brand is a JSON edit; only brand specific quirks belong
/// in this file.
class TendaAdapter extends ProfileBasedAdapter {
  TendaAdapter(RouterHttp http, RouterEndpoint endpoint, ModelProfile profile) : super(http, endpoint, profile);

  @override
  String get brand => 'Tenda';
}
