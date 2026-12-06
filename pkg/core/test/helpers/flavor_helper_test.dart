import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _flavorChannel = MethodChannel('flavor');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_flavorChannel, null);
  });

  group('FlavorHelper.init', () {
    test('returns test flavor without platform calls', () async {
      final result = await FlavorHelper.init(testFlavorEnum: FlavorEnum.stg);
      expect(result, right<CoreException, FlavorEnum>(FlavorEnum.stg));
    });

    test('reads stg and prod from platform channel', () async {
      for (final entry in {
        'stg': FlavorEnum.stg,
        'prod': FlavorEnum.prod,
      }.entries) {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              _flavorChannel,
              (call) async => entry.key,
            );

        final result = await FlavorHelper.init();
        expect(result, right<CoreException, FlavorEnum>(entry.value));
        expect(FlavorHelper.currentFlavor, entry.value);
      }
    });

    test('returns left when flavor is empty', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_flavorChannel, (call) async => '');

      final result = await FlavorHelper.init();
      expect(result.isLeft(), isTrue);
    });

    test('returns left for the retired dev flavor', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_flavorChannel, (call) async => 'dev');

      final result = await FlavorHelper.init();
      expect(result.isLeft(), isTrue);
    });

    test('returns left when flavor is unknown', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_flavorChannel, (call) async => 'qa');

      final result = await FlavorHelper.init();
      expect(result.isLeft(), isTrue);
    });

    test('returns left when platform channel throws', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            _flavorChannel,
            (call) async => throw PlatformException(code: 'err'),
          );

      final result = await FlavorHelper.init();
      expect(result.isLeft(), isTrue);
    });
  });
}
