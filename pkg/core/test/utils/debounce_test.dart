import 'package:core/utils/debounce.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(Debounce.cancelAll);

  test('Debounce delays callback', () async {
    final debounce = Debounce(duration: const Duration(milliseconds: 50));
    var count = 0;
    debounce(() => count++);
    debounce(() => count++);
    expect(count, 0);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(count, 1);
  });

  test('two debouncers scheduled together both fire', () async {
    final first = Debounce(duration: const Duration(milliseconds: 30));
    final second = Debounce(duration: const Duration(milliseconds: 30));
    var firstCount = 0;
    var secondCount = 0;

    first(() => firstCount++);
    second(() => secondCount++);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(firstCount, 1);
    expect(secondCount, 1);
  });

  test('two debouncers with the default duration both fire', () async {
    final first = Debounce();
    final second = Debounce();
    final fired = <String>[];

    first(() => fired.add('first'));
    second(() => fired.add('second'));
    await Future<void>.delayed(const Duration(milliseconds: 260));

    expect(fired, ['first', 'second']);
  });

  test('cancel stops only its own pending callback', () async {
    final cancelled = Debounce(duration: const Duration(milliseconds: 30));
    final kept = Debounce(duration: const Duration(milliseconds: 30));
    var cancelledCount = 0;
    var keptCount = 0;

    cancelled(() => cancelledCount++);
    kept(() => keptCount++);
    cancelled.cancel();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(cancelledCount, 0);
    expect(keptCount, 1);
  });

  test('call duration overrides the instance duration', () async {
    final debounce = Debounce(duration: const Duration(seconds: 10));
    var count = 0;

    debounce(() => count++, duration: const Duration(milliseconds: 20));
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(count, 1);
  });

  test('cancelAll stops every pending debouncer', () async {
    final first = Debounce(duration: const Duration(milliseconds: 30));
    final second = Debounce(duration: const Duration(milliseconds: 30));
    var count = 0;

    first(() => count++);
    second(() => count++);
    Debounce.cancelAll();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(count, 0);
  });

  test('a fired debouncer can be scheduled again', () async {
    final debounce = Debounce(duration: const Duration(milliseconds: 20));
    var count = 0;

    debounce(() => count++);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    Debounce.cancelAll();
    debounce(() => count++);
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(count, 2);
  });

  test('createDebouncedCallback returns null for null onTap', () {
    expect(createDebouncedCallback(null), isNull);
  });

  test('createDebouncedCallback invokes debounced onTap', () async {
    var taps = 0;
    final callback = createDebouncedCallback(
      () => taps++,
      debounce: Debounce(duration: const Duration(milliseconds: 30)),
    );
    expect(callback, isNotNull);
    callback!();
    callback();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(taps, 1);
  });

  test(
    'createDebouncedCallback without a debounce debounces per callback',
    () async {
      var firstTaps = 0;
      var secondTaps = 0;
      final first = createDebouncedCallback(() => firstTaps++)!;
      final second = createDebouncedCallback(() => secondTaps++)!;

      first();
      first();
      second();
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(firstTaps, 1);
      expect(secondTaps, 1);
    },
  );
}
