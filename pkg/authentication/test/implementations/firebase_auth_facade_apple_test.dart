import 'package:authentication/exceptions/auth_exceptions.dart';
import 'package:authentication/implementations/firebase_auth_facade.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/auth_dartz.dart';
import '../helpers/auth_mocks.dart';
import '../helpers/fake_logger.dart';

const _appleChannel = MethodChannel(
  'com.aboutyou.dart_packages.sign_in_with_apple',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(registerAuthFallbacks);

  late MockFirebaseAuth firebaseAuth;
  late MockUser user;
  late MockUserCredential userCredential;
  late FakeLogger logger;
  late FirebaseAuthFacade facade;

  setUp(() {
    firebaseAuth = MockFirebaseAuth();
    user = MockUser();
    userCredential = MockUserCredential();
    logger = FakeLogger();
    facade = FirebaseAuthFacade(firebaseAuth: firebaseAuth, loggerBase: logger);

    when(() => user.uid).thenReturn('apple-uid');
    when(() => user.email).thenReturn('user@example.com');
    when(() => user.displayName).thenReturn(null);
    when(() => user.emailVerified).thenReturn(true);
    when(() => user.reload()).thenAnswer((_) async {});
    when(() => user.updateDisplayName(any())).thenAnswer((_) async {});

    when(() => userCredential.user).thenReturn(user);
    when(() => userCredential.additionalUserInfo).thenReturn(null);

    when(() => firebaseAuth.currentUser).thenReturn(user);
    when(() => firebaseAuth.signInWithCredential(any()))
        .thenAnswer((_) async => userCredential);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appleChannel, null);
  });

  group('signInWithApple', () {
    test('returns the current user for a first-time apple sign-in', () async {
      final additional = MockAdditionalUserInfo();
      when(() => additional.isNewUser).thenReturn(true);
      when(() => userCredential.additionalUserInfo).thenReturn(additional);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_appleChannel, (call) async {
            if (call.method == 'performAuthorizationRequest') {
              return {
                'type': 'appleid',
                'authorizationCode': 'auth-code',
                'identityToken': 'identity-token',
                'userIdentifier': 'apple-user',
                'givenName': 'Jane',
                'familyName': 'Doe',
                'email': 'jane@privaterelay.appleid.com',
              };
            }
            return null;
          });

      final result = await facade.signInWithApple();

      expect(result, authRight(user));
      verify(() => user.updateDisplayName('Jane Doe')).called(1);
    });

    test(
      'returns AuthServerErrorException when identityToken is missing',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_appleChannel, (call) async {
              if (call.method == 'performAuthorizationRequest') {
                return {
                  'type': 'appleid',
                  'authorizationCode': 'auth-code',
                  'identityToken': '',
                };
              }
              return null;
            });

        final result = await facade.signInWithApple();

        expect(result, authLeft<User?>(const AuthServerErrorException()));
      },
    );

    test('maps user cancellation to AuthCanceledByUserException', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_appleChannel, (call) async {
            throw PlatformException(
              code: 'authorization-error/canceled',
              message: 'The user canceled the authorization',
            );
          });

      final result = await facade.signInWithApple();

      expect(result, authLeft<User?>(const AuthCanceledByUserException()));
    });

    test(
      'maps unknown apple authorization errors to AuthCanceledByUserException',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_appleChannel, (call) async {
              throw PlatformException(
                code: 'authorization-error/unknown',
                message: 'unknown',
              );
            });

        final result = await facade.signInWithApple();

        expect(result, authLeft<User?>(const AuthCanceledByUserException()));
      },
    );

    test('returns null for returning apple users', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_appleChannel, (call) async {
            if (call.method == 'performAuthorizationRequest') {
              return {
                'type': 'appleid',
                'authorizationCode': 'auth-code',
                'identityToken': 'identity-token',
              };
            }
            return null;
          });

      final result = await facade.signInWithApple();

      expect(result, authRight<User?>(null));
    });

    test('skips display name updates when firebase already has one', () async {
      when(() => user.displayName).thenReturn('Existing Name');

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_appleChannel, (call) async {
            if (call.method == 'performAuthorizationRequest') {
              return {
                'type': 'appleid',
                'authorizationCode': 'auth-code',
                'identityToken': 'identity-token',
                'givenName': 'Jane',
                'familyName': 'Doe',
              };
            }
            return null;
          });

      final result = await facade.signInWithApple();

      expect(result, authRight<User?>(null));
      verifyNever(() => user.updateDisplayName(any()));
    });

    test('maps other apple errors to AuthServerErrorException', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_appleChannel, (call) async {
            throw PlatformException(
              code: 'authorization-error/failed',
              message: 'failed',
            );
          });

      final result = await facade.signInWithApple();

      expect(result, authLeft<User?>(const AuthServerErrorException()));
    });

    test('maps firebase cancellation to AuthCanceledByUserException', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_appleChannel, (call) async {
            if (call.method == 'performAuthorizationRequest') {
              return {
                'type': 'appleid',
                'authorizationCode': 'auth-code',
                'identityToken': 'identity-token',
              };
            }
            return null;
          });
      when(() => firebaseAuth.signInWithCredential(any()))
          .thenThrow(FirebaseAuthException(code: 'user-cancelled'));

      final result = await facade.signInWithApple();

      expect(result, authLeft<User?>(const AuthCanceledByUserException()));
      expect(logger.errorMessages, isEmpty);
      expect(logger.debugMessages, isNotEmpty);
    });

    test('maps account-exists-with-different-credential to '
        'AuthAccountExistsWithDifferentCredentialException', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_appleChannel, (call) async {
            if (call.method == 'performAuthorizationRequest') {
              return {
                'type': 'appleid',
                'authorizationCode': 'auth-code',
                'identityToken': 'identity-token',
              };
            }
            return null;
          });
      final updated = OAuthProvider('apple.com')
          .credential(idToken: 'updated-token');
      when(() => firebaseAuth.signInWithCredential(any())).thenThrow(
        FirebaseAuthException(
          code: 'account-exists-with-different-credential',
          email: 'user@example.com',
          credential: updated,
        ),
      );

      final result = await facade.signInWithApple();

      expect(
        result.swap().toOption().toNullable(),
        isA<AuthAccountExistsWithDifferentCredentialException>()
            .having((e) => e.email, 'email', 'user@example.com')
            .having((e) => e.pendingCredential, 'pendingCredential', updated),
      );
    });

    test(
      'falls back to the apple credential when firebase carries none',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_appleChannel, (call) async {
              if (call.method == 'performAuthorizationRequest') {
                return {
                  'type': 'appleid',
                  'authorizationCode': 'auth-code',
                  'identityToken': 'identity-token',
                };
              }
              return null;
            });
        when(() => firebaseAuth.signInWithCredential(any())).thenThrow(
          FirebaseAuthException(
            code: 'account-exists-with-different-credential',
          ),
        );

        final result = await facade.signInWithApple();

        expect(
          result.swap().toOption().toNullable(),
          isA<AuthAccountExistsWithDifferentCredentialException>()
              .having((e) => e.email, 'email', isNull)
              .having(
                (e) => e.pendingCredential,
                'pendingCredential',
                isA<OAuthCredential>()
                    .having((c) => c.providerId, 'providerId', 'apple.com')
                    .having((c) => c.idToken, 'idToken', 'identity-token'),
              ),
        );
      },
    );

    test('maps other firebase errors to AuthServerErrorException', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_appleChannel, (call) async {
            if (call.method == 'performAuthorizationRequest') {
              return {
                'type': 'appleid',
                'authorizationCode': 'auth-code',
                'identityToken': 'identity-token',
              };
            }
            return null;
          });
      when(() => firebaseAuth.signInWithCredential(any()))
          .thenThrow(FirebaseAuthException(code: 'network-request-failed'));

      final result = await facade.signInWithApple();

      expect(result, authLeft<User?>(const AuthServerErrorException()));
      expect(logger.errorMessages, isNotEmpty);
    });
  });

  group('revokeAppleSignIn', () {
    late MockUserCredential reauthenticated;
    late MockAdditionalUserInfo additional;

    MockUserInfo providerOf(String providerId) {
      final info = MockUserInfo();
      when(() => info.providerId).thenReturn(providerId);
      return info;
    }

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      reauthenticated = MockUserCredential();
      additional = MockAdditionalUserInfo();
      when(() => additional.authorizationCode).thenReturn('fresh-code');
      when(() => reauthenticated.additionalUserInfo).thenReturn(additional);
      final providers = [
        providerOf('password'),
        providerOf(AppleAuthProvider.PROVIDER_ID),
      ];
      when(() => user.providerData).thenReturn(providers);
      when(() => user.reauthenticateWithProvider(any()))
          .thenAnswer((_) async => reauthenticated);
      when(() => firebaseAuth.revokeTokenWithAuthorizationCode(any()))
          .thenAnswer((_) async {});
    });

    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('returns NoSignedInUserException when signed out', () async {
      when(() => firebaseAuth.currentUser).thenReturn(null);

      expect(
        await facade.revokeAppleSignIn(),
        authSome(const NoSignedInUserException()),
      );
    });

    test('does nothing for an account without Apple', () async {
      final google = providerOf(GoogleAuthProvider.PROVIDER_ID);
      when(() => user.providerData).thenReturn([google]);

      expect(await facade.revokeAppleSignIn(), authNone());
      verifyNever(() => user.reauthenticateWithProvider(any()));
      verifyNever(() => firebaseAuth.revokeTokenWithAuthorizationCode(any()));
    });

    test('does nothing on platforms without Apple revocation', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

      expect(await facade.revokeAppleSignIn(), authNone());
      verifyNever(() => user.reauthenticateWithProvider(any()));
      verifyNever(() => firebaseAuth.revokeTokenWithAuthorizationCode(any()));
      verifyNever(() => firebaseAuth.revokeAccessToken(any()));
    });

    test(
      'reauthenticates with Apple and revokes the fresh authorization code',
      () async {
        expect(await facade.revokeAppleSignIn(), authNone());

        final provider =
            verify(() => user.reauthenticateWithProvider(captureAny()))
                    .captured
                    .single
                as AuthProvider;
        expect(provider.providerId, AppleAuthProvider.PROVIDER_ID);
        verify(
          () => firebaseAuth.revokeTokenWithAuthorizationCode('fresh-code'),
        ).called(1);
        verifyNever(() => firebaseAuth.setSettings());
      },
    );

    for (final code in [null, '']) {
      test('returns AuthServerErrorException without a code ($code)', () async {
        when(() => additional.authorizationCode).thenReturn(code);

        expect(
          await facade.revokeAppleSignIn(),
          authSome(const AuthServerErrorException()),
        );
        verifyNever(() => firebaseAuth.revokeTokenWithAuthorizationCode(any()));
        expect(logger.errorMessages, isNotEmpty);
      });
    }

    for (final code in [
      'canceled',
      'web-context-canceled',
      'web-context-cancelled',
      'user-cancelled',
    ]) {
      test('maps $code to AuthCanceledByUserException', () async {
        when(() => user.reauthenticateWithProvider(any()))
            .thenThrow(FirebaseAuthException(code: code));

        final result = await facade.revokeAppleSignIn();

        expect(
          result.toNullable(),
          isA<AuthCanceledByUserException>().having(
            (e) => e.innerCode,
            'innerCode',
            code,
          ),
        );
        verifyNever(() => firebaseAuth.revokeTokenWithAuthorizationCode(any()));
        expect(logger.errorMessages, isEmpty);
        expect(logger.debugMessages, isNotEmpty);
      });
    }

    test('maps user-mismatch to AuthUserMismatchException', () async {
      when(() => user.reauthenticateWithProvider(any()))
          .thenThrow(FirebaseAuthException(code: 'user-mismatch'));

      final result = await facade.revokeAppleSignIn();

      expect(
        result.toNullable(),
        isA<AuthUserMismatchException>().having(
          (e) => e.innerCode,
          'innerCode',
          'user-mismatch',
        ),
      );
    });

    test(
      'a failed revocation is never read as a cancel or a mismatch',
      () async {
        for (final code in ['canceled', 'user-mismatch', 'user-not-found']) {
          when(() => firebaseAuth.revokeTokenWithAuthorizationCode(any()))
              .thenThrow(FirebaseAuthException(code: code));

          final result = await facade.revokeAppleSignIn();

          expect(
            result.toNullable(),
            isA<FirebaseAuthRawException>().having(
              (e) => e.innerCode,
              'innerCode',
              code,
            ),
          );
        }
      },
    );

    test('wraps a failed revocation in FirebaseAuthRawException', () async {
      when(() => firebaseAuth.revokeTokenWithAuthorizationCode(any()))
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));

      final result = await facade.revokeAppleSignIn();

      expect(
        result.toNullable(),
        isA<FirebaseAuthRawException>().having(
          (e) => e.innerCode,
          'innerCode',
          'invalid-credential',
        ),
      );
      expect(logger.errorMessages, isNotEmpty);
    });
  });
  group('revokeAppleSignIn on Android', () {
    late MockUserCredential reauthenticated;
    late MockAdditionalUserInfo additional;

    MockUserInfo providerOf(String providerId) {
      final info = MockUserInfo();
      when(() => info.providerId).thenReturn(providerId);
      return info;
    }

    OAuthCredential appleCredential({String? accessToken}) =>
        OAuthProvider(AppleAuthProvider.PROVIDER_ID)
            .credential(idToken: 'id-token', accessToken: accessToken);

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      reauthenticated = MockUserCredential();
      additional = MockAdditionalUserInfo();
      when(() => additional.authorizationCode).thenReturn(null);
      when(() => reauthenticated.additionalUserInfo).thenReturn(additional);
      when(() => reauthenticated.credential)
          .thenReturn(appleCredential(accessToken: 'apple-access-token'));
      final providers = [providerOf(AppleAuthProvider.PROVIDER_ID)];
      when(() => user.providerData).thenReturn(providers);
      when(() => user.reauthenticateWithProvider(any()))
          .thenAnswer((_) async => reauthenticated);
      when(() => firebaseAuth.revokeAccessToken(any()))
          .thenAnswer((_) async {});
      when(() => firebaseAuth.setSettings()).thenAnswer((_) async {});
    });

    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('does nothing for an account without Apple', () async {
      final google = providerOf(GoogleAuthProvider.PROVIDER_ID);
      when(() => user.providerData).thenReturn([google]);

      expect(await facade.revokeAppleSignIn(), authNone());
      verifyNever(() => user.reauthenticateWithProvider(any()));
      verifyNever(() => firebaseAuth.revokeAccessToken(any()));
    });

    test(
      'reauthenticates with Apple and revokes the fresh access token',
      () async {
        expect(await facade.revokeAppleSignIn(), authNone());

        final provider =
            verify(() => user.reauthenticateWithProvider(captureAny()))
                    .captured
                    .single
                as AuthProvider;
        expect(provider.providerId, AppleAuthProvider.PROVIDER_ID);
        verify(() => firebaseAuth.revokeAccessToken('apple-access-token'))
            .called(1);
        verifyNever(() => firebaseAuth.revokeTokenWithAuthorizationCode(any()));
      },
    );

    test(
      'applies the custom auth domain to native auth before reauthenticating',
      () async {
        expect(await facade.revokeAppleSignIn(), authNone());

        verifyInOrder([
          () => firebaseAuth.setSettings(),
          () => user.reauthenticateWithProvider(any()),
          () => firebaseAuth.revokeAccessToken('apple-access-token'),
        ]);
      },
    );

    test(
      'stops before reauthenticating when applying the auth domain fails',
      () async {
        when(() => firebaseAuth.setSettings())
            .thenThrow(FirebaseAuthException(code: 'internal-error'));

        final result = await facade.revokeAppleSignIn();

        expect(
          result.toNullable(),
          isA<FirebaseAuthRawException>().having(
            (e) => e.innerCode,
            'innerCode',
            'internal-error',
          ),
        );
        verifyNever(() => user.reauthenticateWithProvider(any()));
        verifyNever(() => firebaseAuth.revokeAccessToken(any()));
      },
    );

    test(
      'revokes the access token even when an authorization code is present',
      () async {
        when(() => additional.authorizationCode).thenReturn('fresh-code');

        expect(await facade.revokeAppleSignIn(), authNone());

        verify(() => firebaseAuth.revokeAccessToken('apple-access-token'))
            .called(1);
        verifyNever(() => firebaseAuth.revokeTokenWithAuthorizationCode(any()));
      },
    );

    for (final (label, accessToken, hasCredential) in [
      ('no credential', null, false),
      ('no access token', null, true),
      ('an empty access token', '', true),
    ]) {
      test('returns AuthServerErrorException with $label', () async {
        when(() => reauthenticated.credential).thenReturn(
          hasCredential ? appleCredential(accessToken: accessToken) : null,
        );

        expect(
          await facade.revokeAppleSignIn(),
          authSome(const AuthServerErrorException()),
        );
        verifyNever(() => firebaseAuth.revokeAccessToken(any()));
        expect(logger.errorMessages, isNotEmpty);
      });
    }

    for (final code in ['web-context-canceled', 'canceled']) {
      test('maps $code to AuthCanceledByUserException', () async {
        when(() => user.reauthenticateWithProvider(any()))
            .thenThrow(FirebaseAuthException(code: code));

        final result = await facade.revokeAppleSignIn();

        expect(
          result.toNullable(),
          isA<AuthCanceledByUserException>().having(
            (e) => e.innerCode,
            'innerCode',
            code,
          ),
        );
        verifyNever(() => firebaseAuth.revokeAccessToken(any()));
        expect(logger.errorMessages, isEmpty);
        expect(logger.debugMessages, isNotEmpty);
      });
    }

    test('maps user-mismatch to AuthUserMismatchException', () async {
      when(() => user.reauthenticateWithProvider(any()))
          .thenThrow(FirebaseAuthException(code: 'user-mismatch'));

      final result = await facade.revokeAppleSignIn();

      expect(result.toNullable(), isA<AuthUserMismatchException>());
      verifyNever(() => firebaseAuth.revokeAccessToken(any()));
    });

    test(
      'wraps a failed re-authentication in FirebaseAuthRawException',
      () async {
        when(() => user.reauthenticateWithProvider(any()))
            .thenThrow(FirebaseAuthException(code: 'network-request-failed'));

        final result = await facade.revokeAppleSignIn();

        expect(
          result.toNullable(),
          isA<FirebaseAuthRawException>().having(
            (e) => e.innerCode,
            'innerCode',
            'network-request-failed',
          ),
        );
        verifyNever(() => firebaseAuth.revokeAccessToken(any()));
        expect(logger.errorMessages, isNotEmpty);
      },
    );

    for (final code in [
      'user-not-found',
      'credential-already-in-use',
      'account-exists-with-different-credential',
      'email-already-in-use',
    ]) {
      test('maps $code to AuthUserMismatchException', () async {
        when(() => user.reauthenticateWithProvider(any()))
            .thenThrow(FirebaseAuthException(code: code));

        final result = await facade.revokeAppleSignIn();

        expect(
          result.toNullable(),
          isA<AuthUserMismatchException>().having(
            (e) => e.innerCode,
            'innerCode',
            code,
          ),
        );
        verifyNever(() => firebaseAuth.revokeAccessToken(any()));
      });
    }

    for (final reason in [
      '{"code":"auth/user-cancelled","message":"Denied."}',
      'error=user_cancelled_authorize',
    ]) {
      test('reads a cancel from the message ($reason)', () async {
        when(() => user.reauthenticateWithProvider(any())).thenThrow(
          FirebaseAuthException(
            code: 'web-internal-error',
            message:
                'There was an internal error in the web widget. [ $reason ]',
          ),
        );

        final result = await facade.revokeAppleSignIn();

        expect(result.toNullable(), isA<AuthCanceledByUserException>());
        verifyNever(() => firebaseAuth.revokeAccessToken(any()));
        expect(logger.errorMessages, isEmpty);
      });
    }

    test('logs the code of an unlisted confirmation error', () async {
      when(() => user.reauthenticateWithProvider(any())).thenThrow(
        FirebaseAuthException(code: 'brand-new-code', message: 'secret-value'),
      );

      final result = await facade.revokeAppleSignIn();

      expect(result.toNullable(), isA<FirebaseAuthRawException>());
      expect(
        logger.errorMessages.single,
        allOf(contains('brand-new-code'), isNot(contains('secret-value'))),
      );
    });

    test(
      'a failed revocation is never read as a cancel or a mismatch',
      () async {
        for (final code in ['canceled', 'user-mismatch', 'user-not-found']) {
          when(() => firebaseAuth.revokeAccessToken(any()))
              .thenThrow(FirebaseAuthException(code: code));

          final result = await facade.revokeAppleSignIn();

          expect(
            result.toNullable(),
            isA<FirebaseAuthRawException>().having(
              (e) => e.innerCode,
              'innerCode',
              code,
            ),
          );
        }
      },
    );

    test('wraps a failed revocation in FirebaseAuthRawException', () async {
      when(() => firebaseAuth.revokeAccessToken(any()))
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));

      final result = await facade.revokeAppleSignIn();

      expect(
        result.toNullable(),
        isA<FirebaseAuthRawException>().having(
          (e) => e.innerCode,
          'innerCode',
          'invalid-credential',
        ),
      );
      expect(logger.errorMessages, isNotEmpty);
    });
  });
}
