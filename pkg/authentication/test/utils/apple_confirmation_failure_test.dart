import 'package:authentication/utils/apple_confirmation_failure.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AppleConfirmationFailure failureOf(String code, {String? message}) =>
      FirebaseAuthException(
        code: code,
        message: message,
      ).appleConfirmationFailure;

  for (final failure in AppleConfirmationFailure.values) {
    group('$failure', () {
      for (final code in failure.codes) {
        test('covers $code', () => expect(failureOf(code), failure));
      }
    });
  }

  test('no code is listed twice', () {
    final all = [
      for (final failure in AppleConfirmationFailure.values) ...failure.codes,
    ];

    expect(all.toSet(), hasLength(all.length));
  });

  test('an unlisted code counts as broken', () {
    expect(failureOf('brand-new-code'), AppleConfirmationFailure.broken);
  });

  test('a lost connection counts as broken', () {
    expect(
      failureOf('network-request-failed'),
      AppleConfirmationFailure.broken,
    );
  });

  for (final reason in ['auth/user-cancelled', 'user_cancelled_authorize']) {
    test('$reason in the message is a cancel whatever the code', () {
      expect(
        failureOf('web-internal-error', message: 'Web error [ $reason ]'),
        AppleConfirmationFailure.canceled,
      );
    });
  }

  test('other web errors stay broken', () {
    expect(
      failureOf(
        'web-internal-error',
        message: '{"code":"auth/internal-error"}',
      ),
      AppleConfirmationFailure.broken,
    );
  });
}
