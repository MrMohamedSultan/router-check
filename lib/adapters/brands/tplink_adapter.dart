import '../../core/discovery.dart';
import '../../core/http.dart';
import '../model_profile.dart';
import '../profile_engine.dart';

/// TP-Link adapter. All page/field knowledge lives in assets/profiles/tplink.json so a
/// new model for this brand is a JSON edit; only brand specific quirks belong
/// in this file.
class TpLinkAdapter extends ProfileBasedAdapter {
  TpLinkAdapter(RouterHttp http, RouterEndpoint endpoint, ModelProfile profile) : super(http, endpoint, profile);

  @override
  String get brand => 'TP-Link';

  /// Old TP-Link firmware (TL-WR7xx/TL-WR8xx) checks HTTP Basic auth on
  /// /userRpm/LoginRpm.htm, so the profile marks the login method as "basic".
  /// Nothing else differs from the profile engine.
  bool get usesBasicAuth => profile.login?.method == 'basic';
}
