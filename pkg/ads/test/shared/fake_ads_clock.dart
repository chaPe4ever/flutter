import 'package:ads/contracts/ads_clock.dart';

final class FakeAdsClock implements AdsClock {
  new(this.current);

  DateTime current;

  @override
  DateTime now() => current;

  void advance(Duration duration) {
    current = current.add(duration);
  }
}
