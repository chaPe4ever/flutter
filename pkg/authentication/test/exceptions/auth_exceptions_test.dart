import 'package:authentication/constants/authentication_constants.dart';
import 'package:authentication/constants/trans_keys_constants.dart';
import 'package:authentication/exceptions/auth_exceptions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthenticationEx defaults', () {
    final cases = <AuthenticationEx>[
      const AuthCanceledByUserException(),
      const AuthServerErrorException(),
      const AuthEmailAlreadyInUseException(),
      const AuthInvalidEmailAndPasswordCombinationException(),
      const InvalidPasswordException(),
      const InvalidEmailException(),
      const SignOutFailedException(),
      const NoSignedInUserException(),
      const IsEmailVerifiedFailedException(),
      const ResetPasswordFailedException(),
      const SendEmailVerificationFailedException(),
      const UserEmailIsNullAuthException(),
      const UnknownAuthException(),
      const RequiresRecentLoginException(),
      const FirebaseAuthRawException(),
      const UserSignedInUnonymouslyException(),
      const EmailNotVerifiedException(),
      const AuthAccountExistsWithDifferentCredentialException(),
      const AuthLinkCredentialExpiredException(),
    ];

    test('uses the authentication package prefix in toString', () {
      for (final exception in cases) {
        expect(exception.toString(), startsWith('$kAuthenticationPkgName : '));
      }
    });

    test('EmailNotVerifiedException uses the generated trans key', () {
      expect(
        const EmailNotVerifiedException().messageKey,
        TransKeys.emailNotVerified,
      );
    });

    test('AuthAccountExistsWithDifferentCredentialException carries the '
        'email and the pending credential', () {
      final pending = GoogleAuthProvider.credential(idToken: 'token');

      final exception = AuthAccountExistsWithDifferentCredentialException(
        email: 'user@example.com',
        pendingCredential: pending,
      );

      expect(exception.email, 'user@example.com');
      expect(exception.pendingCredential, pending);
      expect(
        exception.messageKey,
        'auth_account_exists_with_different_credential_exception_message_key',
      );
    });

    test('AuthLinkCredentialExpiredException uses its message key', () {
      expect(
        const AuthLinkCredentialExpiredException().messageKey,
        'auth_link_credential_expired_exception_message_key',
      );
    });

    test('AuthUserMismatchException uses its message key', () {
      expect(
        const AuthUserMismatchException().messageKey,
        'auth_user_mismatch_exception_message_key',
      );
    });

    test('includes inner details when present', () {
      expect(
        const FirebaseAuthRawException(
          innerMessage: 'network',
          innerError: 'socket',
          innerCode: 'network-request-failed',
        ).toString(),
        contains('network'),
      );
    });
  });
}
