import 'package:firebase_auth/firebase_auth.dart';

extension FirebaseAuthExceptionCodes on FirebaseAuthException {
  static const _rejectedPasswordCodes = {
    'wrong-password',
    'invalid-credential',
    'INVALID_LOGIN_CREDENTIALS',
  };

  bool get isRejectedPassword => _rejectedPasswordCodes.any(code.contains);

  bool get isUnknownUserOrRejectedPassword =>
      code.contains('user-not-found') || isRejectedPassword;
}
