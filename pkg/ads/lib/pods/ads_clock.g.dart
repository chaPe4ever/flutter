// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ads_clock.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(adsClock)
final adsClockPod = AdsClockProvider._();

final class AdsClockProvider
    extends $FunctionalProvider<AdsClock, AdsClock, AdsClock>
    with $Provider<AdsClock> {
  AdsClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adsClockPod',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adsClockHash();

  @$internal
  @override
  $ProviderElement<AdsClock> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AdsClock create(Ref ref) {
    return adsClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdsClock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdsClock>(value),
    );
  }
}

String _$adsClockHash() => r'231e0307c01182b8f47886f98084f9a2a4ea649b';
