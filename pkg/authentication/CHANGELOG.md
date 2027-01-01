## 3.1.0

#### What's new:

* `revokeAppleSignIn` revokes on Android too. For an account with an `apple.com` provider it re-authenticates with `reauthenticateWithProvider(AppleAuthProvider())` (the Firebase web flow) and revokes the fresh Apple access token from the returned `OAuthCredential` with `FirebaseAuth.revokeAccessToken`, since FlutterFire on Android carries no authorization code and `revokeTokenWithAuthorizationCode` is Apple-platforms only. Before re-authenticating it calls `setSettings()`, the host call that applies the Dart `customAuthDomain` to the native `FirebaseAuth`; the user calls behind `reauthenticateWithProvider` do not apply it, so after a cold start the web flow would otherwise open the `firebaseapp.com` handler. It returns `AuthServerErrorException` when Apple returns no access token. Other platforms still return `none()`.
* New `AppleConfirmationFailure` lists every code the Apple confirmation is known to return on Android and iOS, in three groups: `canceled`, `differentAccount` and `broken`. `revokeAppleSignIn` returns `AuthCanceledByUserException`, `AuthUserMismatchException` and `FirebaseAuthRawException` for them; an unlisted code counts as `broken`. `FirebaseAuthException.appleConfirmationFailure` gives the group.

#### Fixes:

* Confirming on Android with an Apple ID that has no account returns `AuthUserMismatchException`. Android reports it as `user-not-found`, where iOS already says `user-mismatch`.
* Any error whose message contains `user-cancelled` or `user_cancelled_authorize` counts as a cancel, whatever its code. Android reports Apple's `user_cancelled_authorize` answer as `user-cancelled` today, which already counted; this covers it if it ever arrives inside a generic web error.
* On iOS, a second request while Apple's sheet is still open counts as a cancel. It shares the code `operation-not-allowed` with a disabled provider, so the message decides.
* Only the confirmation can return a cancel or a mismatch. An error from the revocation itself is always a `FirebaseAuthRawException`.
* The log lines name the error code and no longer repeat the message.

## 3.0.5

#### Fixes:

* `validatePassword`, and with it `Password`, accepts any characters in a password of 6 or more. It used to refuse passwords that look like markup or a script, so a valid password such as `onion=soup` could not be typed to register or sign in.

## 3.0.4

#### Fixes:

* `Password.toString()` returns `Password(***)`. It used to print the typed password, so one log line or one `toString` of an object holding a `Password` leaked it.

## 3.0.3

#### Fixes:

* `validateEmailAddress`, and with it `EmailAddress`, accepts an address with capital letters or surrounding spaces and returns it trimmed and in lower case, so `Maria@Example.com` is valid and signs in, registers and resets the password of the same account as `maria@example.com`. Firebase Authentication already compares and stores addresses in lower case; before this, a capital letter before the `@` was refused as `InvalidEmailException` and a leading or trailing space failed the check. A really invalid address is still refused.

## 3.0.2

#### Fixes:

* `reAuthenticateWithPassword` returns `InvalidPasswordException` for `invalid-credential` and `INVALID_LOGIN_CREDENTIALS` as well as `wrong-password`, so a wrong current password reads "Invalid password" instead of a raw Firebase error now that re-authentication returns `invalid-credential`. Both facades share the code check with `signInWithEmailAndPassword` through the new `FirebaseAuthExceptionCodes` extension; `FakeAuthFacade` maps the same codes.

## 3.0.1

#### Fixes:

* `build_runner` builds again: every package's `json_serializable` floor is now `^6.15.2`, since 6.14 clashes with `source_helper` 1.4 (`toStringNonNullable` and `qualifiedName` defined in two extensions). The regenerated `TransKeys` gains the three keys it was missing: `authAccountExistsWithDifferentCredentialExceptionMessageKey`, `authLinkCredentialExpiredExceptionMessageKey` and `authUserMismatchExceptionMessageKey`.

## 3.0.0

#### Breaking changes:

* `AuthFacade` gains `revokeAppleSignIn()`; every implementation must add it. For a signed-in account with an `apple.com` provider on iOS it re-authenticates with Apple (`reauthenticateWithProvider(AppleAuthProvider())`, the native sheet) and revokes the fresh authorization code with `FirebaseAuth.revokeTokenWithAuthorizationCode`, as App Store guideline 5.1.1(v) asks before an account is deleted. It returns `none()` when the account has no Apple provider and on every other platform, `NoSignedInUserException` when signed out, `AuthCanceledByUserException` when the user dismisses the Apple sheet, the new `AuthUserMismatchException` when they confirm with a different Apple ID, `AuthServerErrorException` when Apple returns no authorization code, and `FirebaseAuthRawException` for any other Firebase error. `FakeAuthFacade` succeeds whenever a user is signed in.

## 2.0.0

#### Breaking changes:

* `AuthFacade` gains `linkWithCredential(credential:)`; every implementation must add it. It links the credential to the signed-in user, returns `NoSignedInUserException` when signed out, `AuthLinkCredentialExpiredException` for `invalid-credential` and `credential-already-in-use` (start the sign-in again), and `FirebaseAuthRawException` for any other Firebase error. `FakeAuthFacade` links whenever a user is signed in.
* `signInWithGoogle` and `signInWithApple` return `AuthAccountExistsWithDifferentCredentialException` instead of `AuthServerErrorException` for `account-exists-with-different-credential`. It carries the `email` and the `pendingCredential` to link once the player has signed in with the existing method; Apple falls back to its own credential when Firebase sends none.

## 1.0.0

#### What's new:

* First version

