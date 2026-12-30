import 'package:ads/implementations/system_ads_clock.dart';
import 'package:ads/pods/ads_clock.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('adsClockPod exposes the system clock', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final before = DateTime.now();
    final clock = container.read(adsClockPod);
    final now = clock.now();

    expect(clock, isA<SystemAdsClock>());
    expect(now.isBefore(before), isFalse);
    expect(now.isAfter(DateTime.now()), isFalse);
  });
}
