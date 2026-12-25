import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob wrapper. Google test ad unit ids are used by default so the app is
/// safe to run and submit before the real units exist. VIP turns ads off.
class AdsService {
  AdsService._();
  static final AdsService instance = AdsService._();

  // Official Google test ids: replace with the real units before release.
  static const String bannerUnitId = 'ca-app-pub-3940256099942544/6300978111';
  static const String interstitialUnitId = 'ca-app-pub-3940256099942544/1033173712';

  bool _initialized = false;
  bool enabled = true;
  InterstitialAd? _interstitial;
  int _actionsSinceShown = 0;

  Future<void> init({required bool adsEnabled}) async {
    enabled = adsEnabled;
    if (!enabled || _initialized) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      unawaited(_loadInterstitial());
    } catch (e) {
      debugPrint('AdMob init failed: $e');
    }
  }

  void setEnabled(bool value) {
    enabled = value;
    if (!value) {
      _interstitial?.dispose();
      _interstitial = null;
    } else {
      unawaited(_loadInterstitial());
    }
  }

  Future<void> _loadInterstitial() async {
    if (!enabled || !_initialized) return;
    try {
      await InterstitialAd.load(
        adUnitId: interstitialUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitial?.dispose();
            _interstitial = ad;
          },
          onAdFailedToLoad: (error) => debugPrint('Interstitial failed: $error'),
        ),
      );
    } catch (e) {
      debugPrint('Interstitial load error: $e');
    }
  }

  /// Counts a meaningful action and shows an interstitial every 4th one.
  Future<void> countAction() async {
    if (!enabled) return;
    _actionsSinceShown++;
    if (_actionsSinceShown < 4) return;
    _actionsSinceShown = 0;
    final ad = _interstitial;
    if (ad == null) {
      unawaited(_loadInterstitial());
      return;
    }
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        unawaited(_loadInterstitial());
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        unawaited(_loadInterstitial());
      },
    );
    try {
      await ad.show();
    } catch (e) {
      debugPrint('Interstitial show failed: $e');
    }
  }
}
