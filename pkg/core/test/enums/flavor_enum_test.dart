import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FlavorEnum exposes only stg and prod', () {
    expect(FlavorEnum.values, [FlavorEnum.stg, FlavorEnum.prod]);
  });
}
