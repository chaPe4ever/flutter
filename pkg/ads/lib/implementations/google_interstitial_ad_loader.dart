import 'dart:async';

import 'package:ads/contracts/interstitial_ad_loader.dart';
import 'package:ads/exceptions/ads_exceptions.dart';
import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// [InterstitialAdLoader] backed by [InterstitialAd.load].
final class GoogleInterstitialAdLoader implements InterstitialAdLoader {
  @override
  Future<InterstitialAd> load({
    required String adUnitId,
    required AdRequest request,
  }) async {
    final completer = Completer<InterstitialAd>();

    try {
      await InterstitialAd.load(
        adUnitId: adUnitId,
        request: request,
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            Log.info('Interstitial ad loaded successfully');
            ad.setImmersiveMode(true);
            if (!completer.isCompleted) {
              completer.complete(ad);
            }
          },
          onAdFailedToLoad: (error) {
            Log.error('InterstitialAd failed to load: $error');
            if (!completer.isCompleted) {
              completer.completeError(_mapLoadError(error));
            }
          },
        ),
      );
    } on Exception catch (e) {
      Log.error('Exception while loading ad: $e');
      if (!completer.isCompleted) {
        completer.completeError(e);
      }
    }

    return completer.future;
  }

  static const _androidNoFillCodes = {3, 9};
  static const _iosNoFillCodes = {1, 9};
  static const _networkErrorCode = 2;

  Set<int> get _noFillCodes => defaultTargetPlatform == TargetPlatform.iOS
      ? _iosNoFillCodes
      : _androidNoFillCodes;

  CoreException _mapLoadError(LoadAdError error) {
    final innerCode = error.code.toString();
    if (_noFillCodes.contains(error.code)) {
      return AdsNoFillException(
        innerError: error,
        innerCode: innerCode,
        innerMessage: error.message,
      );
    }
    if (error.code == _networkErrorCode) {
      return AdsBlockerException(
        innerError: error,
        innerCode: innerCode,
        innerMessage: error.message,
      );
    }
    return AdsLoadException(
      innerError: error,
      innerCode: innerCode,
      innerMessage: error.message,
    );
  }
}
