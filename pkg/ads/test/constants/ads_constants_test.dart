import 'package:ads/constants/ads_constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('kAdsPkgName is the ads package identifier', () {
    expect(kAdsPkgName, 'ads');
  });

  test('kInterstitialAdExpiry matches the one hour AdMob ad lifetime', () {
    expect(kInterstitialAdExpiry, const Duration(hours: 1));
  });
}
