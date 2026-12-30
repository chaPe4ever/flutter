import 'package:firebase_auth/firebase_auth.dart';

/// What a failed `reauthenticateWithProvider(AppleAuthProvider())` says about
/// the user, for every code Android and the Apple platforms are known to
/// return.
///
/// [canceled] and [differentAccount] show that the account owner did not
/// confirm. [broken] says nothing about the user: the confirmation could not
/// be carried out. A code that is not listed counts as [broken].
enum AppleConfirmationFailure {
  /// The user left Apple's page, or it is still open and unanswered.
  canceled({
    'canceled',
    'popup-closed-by-user',
    'user-cancelled',
    'web-context-already-presented',
    'web-context-canceled',
    'web-context-cancelled',
  }),

  /// Android reports an Apple ID without an account as `user-not-found`; the
  /// Apple SDK turns it into `user-mismatch` itself.
  differentAccount({
    'account-exists-with-different-credential',
    'credential-already-in-use',
    'email-already-in-use',
    'user-mismatch',
    'user-not-found',
  }),

  broken({
    'admin-restricted-operation',
    'api-not-available',
    'app-not-authorized',
    'failed',
    'internal-error',
    'invalid-cert-hash',
    'invalid-credential',
    'invalid-provider-id',
    'invalid-response',
    'invalid-user-token',
    'keychain-error',
    'missing-or-invalid-nonce',
    'network-request-failed',
    'no-current-user',
    'no-such-provider',
    'not-handled',
    'operation-not-allowed',
    'second-factor-required',
    'too-many-requests',
    'unauthorized-domain',
    'unknown',
    'user-disabled',
    'user-token-expired',
    'web-internal-error',
    'web-network-request-failed',
    'web-storage-unsupported',
    'web-user-interaction-failure',
  });

  new(this.codes);

  final Set<String> codes;
}

extension AppleConfirmationFailureX on FirebaseAuthException {
  /// Reasons that only the message carries: a cancel inside a generic web
  /// error, and on iOS a second request while Apple's sheet is still open,
  /// which shares `operation-not-allowed` with a disabled provider.
  static const _canceledReasons = [
    'user-cancelled',
    'user_cancelled_authorize',
    'request is already in progress',
  ];

  static final _webReason = RegExp('auth/[a-z-]+');

  AppleConfirmationFailure get appleConfirmationFailure {
    if (_canceledReasons.any((message ?? '').contains)) {
      return AppleConfirmationFailure.canceled;
    }
    return AppleConfirmationFailure.values.firstWhere(
      (failure) => failure.codes.contains(code),
      orElse: () => AppleConfirmationFailure.broken,
    );
  }

  /// The code plus the web flow's inner code, without the rest of the message.
  String get appleConfirmationCode {
    final reason = _webReason.firstMatch(message ?? '')?.group(0);
    return reason == null ? code : '$code ($reason)';
  }
}
