## 2.0.0

#### Breaking changes:

* `AuthFacade` gains `linkWithCredential(credential:)`; every implementation must add it. It links the credential to the signed-in user, returns `NoSignedInUserException` when signed out, `AuthLinkCredentialExpiredException` for `invalid-credential` and `credential-already-in-use` (start the sign-in again), and `FirebaseAuthRawException` for any other Firebase error. `FakeAuthFacade` links whenever a user is signed in.
* `signInWithGoogle` and `signInWithApple` return `AuthAccountExistsWithDifferentCredentialException` instead of `AuthServerErrorException` for `account-exists-with-different-credential`. It carries the `email` and the `pendingCredential` to link once the player has signed in with the existing method; Apple falls back to its own credential when Firebase sends none.

## 1.0.0

#### What's new:

* First version

