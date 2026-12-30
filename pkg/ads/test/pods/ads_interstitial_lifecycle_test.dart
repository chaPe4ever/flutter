import 'package:ads/constants/ads_constants.dart';
import 'package:ads/exceptions/ads_exceptions.dart';
import 'package:ads/pods/ads.dart';
import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../shared/ads_test_container.dart';
import '../shared/fake_ads_clock.dart';
import '../shared/fake_interstitial_ad_loader.dart';
import '../shared/fake_mobile_ads_client.dart';
import '../shared/google_mobile_ads_test_harness.dart';

const _nextAdPreloadWait = Duration(milliseconds: 600);

Future<void> _drainPendingAdWork() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

Future<void> _showAndDismissLastShownAd(
  GoogleMobileAdsTestHarness harness,
) async {
  final adId = harness.shownAdIds.last;
  await harness.dispatchAdEvent(
    adId: adId,
    eventName: harness.showedFullScreenEvent,
  );
  await Future<void>.delayed(_nextAdPreloadWait);
  await _drainPendingAdWork();
  await harness.dispatchAdEvent(
    adId: adId,
    eventName: harness.dismissedFullScreenEvent,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GoogleMobileAdsTestHarness harness;

  setUp(() {
    harness = GoogleMobileAdsTestHarness.install();
  });

  tearDown(GoogleMobileAdsTestHarness.reset);

  group('next interstitial preload', () {
    test('shows the ad preloaded during a show without a new load', () async {
      final loader = FakeInterstitialAdLoader();
      final container = createAdsTestContainer(interstitialAdLoader: loader);
      addTearDown(container.dispose);
      final notifier = await readAdsNotifier(container);

      await notifier.init(interstitialAdUnitId: 'unit', skipConsentForm: true);
      await _drainPendingAdWork();

      await notifier.showInterstitialAd();
      await _showAndDismissLastShownAd(harness);
      await notifier.showInterstitialAd();

      expect(loader.requests, hasLength(2));
      expect(harness.shownAdIds, harness.loadedInterstitialAdIds);
      expect(harness.disposedAdIds, [harness.loadedInterstitialAdIds.first]);
    });

    test('disposes every ad exactly once when the pod is disposed', () async {
      final container = createAdsTestContainer();
      final notifier = await readAdsNotifier(container);

      await notifier.init(interstitialAdUnitId: 'unit', skipConsentForm: true);
      await _drainPendingAdWork();

      await notifier.showInterstitialAd();
      await _showAndDismissLastShownAd(harness);
      container.dispose();

      expect(harness.disposedAdIds, harness.loadedInterstitialAdIds);
      expect(harness.loadedInterstitialAdIds, hasLength(2));
    });

    test('does not keep an in-flight preload that a show claimed', () async {
      final container = createAdsTestContainer();
      addTearDown(container.dispose);
      final notifier = await readAdsNotifier(container);

      harness.holdInterstitialLoadCompletion = true;
      await notifier.init(interstitialAdUnitId: 'unit', skipConsentForm: true);

      final firstShow = notifier.showInterstitialAd();
      await _drainPendingAdWork();
      harness
        ..holdInterstitialLoadCompletion = false
        ..releaseHeldInterstitialLoad();
      await firstShow;

      await harness.dispatchAdEvent(
        adId: harness.shownAdIds.single,
        eventName: harness.dismissedFullScreenEvent,
      );
      await notifier.showInterstitialAd();

      expect(container.read(adsPod), isA<AsyncData<void>>());
      expect(harness.loadedInterstitialAdIds, hasLength(2));
      expect(harness.shownAdIds, harness.loadedInterstitialAdIds);
      expect(harness.disposedAdIds, [harness.loadedInterstitialAdIds.first]);
    });

    test(
      'disposes a preload that finishes after the pod is disposed',
      () async {
        final container = createAdsTestContainer();
        final notifier = await readAdsNotifier(container);

        harness.holdInterstitialLoadCompletion = true;
        await notifier.init(
          interstitialAdUnitId: 'unit',
          skipConsentForm: true,
        );
        await _drainPendingAdWork();

        container.dispose();
        harness.releaseHeldInterstitialLoad();
        await _drainPendingAdWork();

        expect(harness.disposedAdIds, harness.loadedInterstitialAdIds);
        expect(harness.loadedInterstitialAdIds, hasLength(1));
      },
    );
  });

  group('preload expiry', () {
    test('disposes an expired preload and shows a fresh ad', () async {
      final clock = FakeAdsClock(DateTime(2026, 12, 15, 9));
      final container = createAdsTestContainer(clock: clock);
      addTearDown(container.dispose);
      final notifier = await readAdsNotifier(container);

      await notifier.init(interstitialAdUnitId: 'unit', skipConsentForm: true);
      await _drainPendingAdWork();

      clock.advance(kInterstitialAdExpiry);
      await notifier.showInterstitialAd();

      expect(harness.loadedInterstitialAdIds, hasLength(2));
      expect(harness.disposedAdIds, [harness.loadedInterstitialAdIds.first]);
      expect(harness.shownAdIds, [harness.loadedInterstitialAdIds.last]);
    });

    test('shows a preload that is younger than the expiry', () async {
      final clock = FakeAdsClock(DateTime(2026, 12, 15, 9));
      final container = createAdsTestContainer(clock: clock);
      addTearDown(container.dispose);
      final notifier = await readAdsNotifier(container);

      await notifier.init(interstitialAdUnitId: 'unit', skipConsentForm: true);
      await _drainPendingAdWork();

      clock.advance(kInterstitialAdExpiry - const Duration(minutes: 1));
      await notifier.showInterstitialAd();

      expect(harness.loadedInterstitialAdIds, hasLength(1));
      expect(harness.disposedAdIds, isEmpty);
      expect(harness.shownAdIds, harness.loadedInterstitialAdIds);
    });
  });

  group('ad personalisation', () {
    final nonPersonalizedByStatus = {
      ConsentStatus.obtained: false,
      ConsentStatus.notRequired: false,
      ConsentStatus.required: true,
      ConsentStatus.unknown: true,
    };

    for (final MapEntry(key: status, value: nonPersonalized)
        in nonPersonalizedByStatus.entries) {
      test(
        'requests nonPersonalizedAds $nonPersonalized for $status',
        () async {
          final loader = FakeInterstitialAdLoader();
          final container = createAdsTestContainer(
            interstitialAdLoader: loader,
          );
          addTearDown(container.dispose);
          final notifier = await readAdsNotifier(container);

          harness.consentStatus = status;
          await notifier.init(
            interstitialAdUnitId: 'unit',
            skipConsentForm: true,
          );
          await _drainPendingAdWork();

          expect(loader.requests.single.nonPersonalizedAds, nonPersonalized);
        },
      );
    }
  });

  group('failure callback', () {
    test('reports AdsInitException when ads were never initialized', () async {
      final container = createAdsTestContainer();
      addTearDown(container.dispose);
      final notifier = await readAdsNotifier(container);

      CoreException? reported;
      await expectLater(
        notifier.showInterstitialAd(
          onAdFailedToShowFullScreenContent: (error) => reported = error,
        ),
        throwsA(isA<AdsInitException>()),
      );

      expect(reported, isA<AdsInitException>());
    });

    test('reports consent opt-out when consent blocks ad requests', () async {
      final container = createAdsTestContainer();
      addTearDown(container.dispose);
      final notifier = await readAdsNotifier(container);

      await notifier.init(interstitialAdUnitId: 'unit');
      harness.canRequestAds = false;

      CoreException? reported;
      await notifier.showInterstitialAd(
        onAdFailedToShowFullScreenContent: (error) => reported = error,
      );

      expect(reported, isA<AdsConsentChoicesOptedOutException>());
      expect(
        container.read(adsPod).error,
        isA<AdsConsentChoicesOptedOutException>(),
      );
    });

    test('reports a failed test device update', () async {
      final mobileAds = FakeMobileAdsClient(
        failUpdateRequestConfiguration: true,
      );
      final container = createAdsTestContainer(mobileAds: mobileAds);
      addTearDown(container.dispose);
      final notifier = await readAdsNotifier(container);

      await notifier.init(interstitialAdUnitId: 'unit', skipConsentForm: true);
      await _drainPendingAdWork();

      CoreException? reported;
      await notifier.showInterstitialAd(
        testDeviceIds: const ['device-a'],
        onAdFailedToShowFullScreenContent: (error) => reported = error,
      );

      expect(reported, isA<AdsLoadException>());
      expect(container.read(adsPod).error, isA<AdsLoadException>());
      expect(harness.shownAdIds, isEmpty);
    });
  });

  final showErrorsByPlatform = <TargetPlatform, Map<int, String>>{
    TargetPlatform.android: {
      0: 'Internal error.',
      1: 'The ad has already been shown.',
      2: 'The ad is not ready.',
      3: 'The app must be in foreground.',
      4: 'Mediation show error.',
    },
    TargetPlatform.iOS: {
      15: 'Ad not ready.',
      16: 'Ad too large.',
      17: 'Internal error.',
      18: 'Ad already used.',
      19: 'Ad already used.',
      21: 'Not main thread.',
      22: 'Mediation error.',
    },
  };

  for (final MapEntry(key: platform, value: errors)
      in showErrorsByPlatform.entries) {
    group('show failure on ${platform.name}', () {
      setUp(() {
        debugDefaultTargetPlatformOverride = platform;
      });

      tearDown(() {
        debugDefaultTargetPlatformOverride = null;
      });

      for (final MapEntry(key: code, value: message) in errors.entries) {
        test('reports AdsShowException for code $code ($message)', () async {
          final container = createAdsTestContainer();
          addTearDown(container.dispose);
          final notifier = await readAdsNotifier(container);

          await notifier.init(
            interstitialAdUnitId: 'unit',
            skipConsentForm: true,
          );
          await _drainPendingAdWork();

          CoreException? reported;
          await notifier.showInterstitialAd(
            onAdFailedToShowFullScreenContent: (error) => reported = error,
          );
          await harness.dispatchAdEvent(
            adId: harness.shownAdIds.single,
            eventName: harness.failedToShowFullScreenEvent,
            extra: {'error': AdError(code, 'domain', message)},
          );

          expect(
            reported,
            isA<AdsShowException>()
                .having((e) => e.innerCode, 'innerCode', '$code')
                .having((e) => e.innerMessage, 'innerMessage', message),
          );
          expect(harness.disposedAdIds, harness.shownAdIds);
        });
      }
    });
  }
}
