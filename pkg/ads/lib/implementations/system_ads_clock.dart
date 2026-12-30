import 'package:ads/contracts/ads_clock.dart';

final class SystemAdsClock implements AdsClock {
  @override
  DateTime now() => DateTime.now();
}
