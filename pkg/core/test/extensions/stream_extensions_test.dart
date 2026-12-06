import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('withCoreErrors', () {
    test('passes values through', () async {
      await expectLater(Stream.value(1).withCoreErrors(), emits(1));
    });

    test('maps an unknown error to UnknownCoreException', () async {
      await expectLater(
        Stream<int>.error(StateError('boom')).withCoreErrors(),
        emitsError(isA<UnknownCoreException>()),
      );
    });

    test('keeps a CoreException as is', () async {
      const offline = NoNetworkException();
      await expectLater(
        Stream<int>.error(offline).withCoreErrors(),
        emitsError(same(offline)),
      );
    });

    test('keeps the stream open after an error', () async {
      final source = Stream<int>.multi((controller) {
        controller
          ..addError(StateError('boom'))
          ..add(2)
          ..close();
      });
      await expectLater(
        source.withCoreErrors(),
        emitsInOrder([emitsError(isA<UnknownCoreException>()), 2, emitsDone]),
      );
    });
  });
}
