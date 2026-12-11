import 'package:authentication/utils/firebase_auth_exception_codes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isRejectedPassword', () {
    for (final code in [
      'wrong-password',
      'invalid-credential',
      'INVALID_LOGIN_CREDENTIALS',
    ]) {
      test('is true for $code', () {
        expect(FirebaseAuthException(code: code).isRejectedPassword, isTrue);
      });
    }

    for (final code in ['user-not-found', 'network-request-failed']) {
      test('is false for $code', () {
        expect(FirebaseAuthException(code: code).isRejectedPassword, isFalse);
      });
    }
  });

  group('isUnknownUserOrRejectedPassword', () {
    for (final code in [
      'user-not-found',
      'wrong-password',
      'invalid-credential',
      'INVALID_LOGIN_CREDENTIALS',
    ]) {
      test('is true for $code', () {
        expect(
          FirebaseAuthException(code: code).isUnknownUserOrRejectedPassword,
          isTrue,
        );
      });
    }

    test('is false for network-request-failed', () {
      expect(
        FirebaseAuthException(code: 'network-request-failed')
            .isUnknownUserOrRejectedPassword,
        isFalse,
      );
    });
  });
}
