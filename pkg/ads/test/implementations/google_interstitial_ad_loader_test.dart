import 'package:ads/exceptions/ads_exceptions.dart';
import 'package:ads/implementations/google_interstitial_ad_loader.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../shared/google_mobile_ads_test_harness.dart';

typedef _LoadErrorCase = ({int code, String message, TypeMatcher<AdsEx> type});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GoogleMobileAdsTestHarness harness;

  setUp(() {
    harness = GoogleMobileAdsTestHarness.install();
  });

  tearDown(GoogleMobileAdsTestHarness.reset);

  final casesByPlatform = <TargetPlatform, List<_LoadErrorCase>>{
    TargetPlatform.android: [
      (code: 0, message: 'Internal error.', type: isA<AdsLoadException>()),
      (code: 1, message: 'Invalid request.', type: isA<AdsLoadException>()),
      (code: 2, message: 'Network error.', type: isA<AdsBlockerException>()),
      (code: 3, message: 'No fill.', type: isA<AdsNoFillException>()),
      (code: 8, message: 'App ID missing.', type: isA<AdsLoadException>()),
      (code: 9, message: 'Mediation no fill.', type: isA<AdsNoFillException>()),
      (code: 11, message: 'Invalid ad string.', type: isA<AdsLoadException>()),
    ],
    TargetPlatform.iOS: [
      (code: 0, message: 'Invalid request.', type: isA<AdsLoadException>()),
      (code: 1, message: 'No ad to show.', type: isA<AdsNoFillException>()),
      (code: 2, message: 'Network error.', type: isA<AdsBlockerException>()),
      (code: 3, message: 'Server error.', type: isA<AdsLoadException>()),
      (code: 5, message: 'Timeout.', type: isA<AdsLoadException>()),
      (code: 9, message: 'Mediation no fill.', type: isA<AdsNoFillException>()),
      (code: 11, message: 'Internal error.', type: isA<AdsLoadException>()),
    ],
  };

  for (final MapEntry(key: platform, value: cases) in casesByPlatform.entries) {
    group('GoogleInterstitialAdLoader on ${platform.name}', () {
      setUp(() {
        debugDefaultTargetPlatformOverride = platform;
      });

      tearDown(() {
        debugDefaultTargetPlatformOverride = null;
      });

      for (final (:code, :message, :type) in cases) {
        test('maps load error $code ($message)', () async {
          harness.interstitialLoadError = LoadAdError(
            code,
            'domain',
            message,
            null,
          );

          await expectLater(
            GoogleInterstitialAdLoader().load(
              adUnitId: 'unit',
              request: const AdRequest(),
            ),
            throwsA(
              type
                  .having((e) => e.innerCode, 'innerCode', '$code')
                  .having((e) => e.innerMessage, 'innerMessage', message),
            ),
          );
        });
      }
    });
  }
}
