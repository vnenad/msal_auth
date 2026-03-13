@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:msal_auth/msal_auth.dart';
import 'package:msal_auth/src/core/web/web_single_account_pca.dart';

import 'mock_msal_js.dart';

WebConfig get testConfig => WebConfig(
      clientId: 'test-client-id',
      tenant: 'test-tenant',
      redirectUri: 'http://localhost:8080',
    );

void main() {
  late MockCallTracker tracker;

  tearDown(removeMockMsalAuth);

  group('WebSingleAccountPca', () {
    group('create', () {
      test('initializes WebOAuth and calls init', () async {
        tracker = installMockMsalAuth(
          getAccountResult: createMockJSAccount(),
        );

        final pca = await WebSingleAccountPca.create(config: testConfig);

        expect(pca, isNotNull);
        expect(tracker.callCount('init'), 1);
      });

      test('throws MsalPcaInitException when init fails', () async {
        tracker = installMockMsalAuth(
          initError: createMockJSError(
            errorCode: 'init_failed',
            errorMessage: 'Init failed',
          ),
        );

        expect(
          WebSingleAccountPca.create(config: testConfig),
          throwsA(isA<MsalPcaInitException>()),
        );
      });
    });

    group('currentAccount', () {
      test('returns Account from oauth.getAccount()', () async {
        tracker = installMockMsalAuth(
          getAccountResult: createMockJSAccount(
            homeAccountId: 'test-id',
            username: 'user@test.com',
          ),
        );
        final pca = await WebSingleAccountPca.create(config: testConfig);

        final account = await pca.currentAccount;

        expect(account.id, 'test-id');
        expect(account.username, 'user@test.com');
        expect(account.name, 'Test User');
      });

      test('throws MsalException when no account found', () async {
        tracker = installMockMsalAuth();

        // init succeeds, but getAccount will fail
        // We need getAccount to return non-null during create (init doesn't call getAccount)
        // so this is fine - init doesn't call getAccount
        final pca = await WebSingleAccountPca.create(config: testConfig);

        expect(
          pca.currentAccount,
          throwsA(
            isA<MsalException>().having(
              (e) => e.message,
              'message',
              'No account found',
            ),
          ),
        );
      });
    });

    group('signOut', () {
      test('calls logout and returns true', () async {
        tracker = installMockMsalAuth();
        final pca = await WebSingleAccountPca.create(config: testConfig);

        final result = await pca.signOut();

        expect(result, true);
        expect(tracker.callCount('logout'), 1);
      });
    });

    group('acquireToken', () {
      test('delegates to oauth and returns AuthenticationResult', () async {
        tracker = installMockMsalAuth(
          acquireTokenResult: createMockJSAuthResult(),
        );
        final pca = await WebSingleAccountPca.create(config: testConfig);

        final result = await pca.acquireToken(scopes: ['User.Read']);

        expect(result.accessToken, mockAccessToken);
        expect(result.authenticationScheme, 'Bearer');
        expect(tracker.callCount('acquireToken'), 1);
      });

      test('throws on error', () async {
        tracker = installMockMsalAuth(
          acquireTokenError: createMockJSError(
            errorCode: 'user_cancelled',
            errorMessage: 'Cancelled',
          ),
        );
        final pca = await WebSingleAccountPca.create(config: testConfig);

        expect(
          pca.acquireToken(scopes: ['User.Read']),
          throwsA(isA<MsalUserCancelException>()),
        );
      });
    });

    group('acquireTokenSilent', () {
      test('delegates to oauth and returns AuthenticationResult', () async {
        tracker = installMockMsalAuth(
          acquireTokenSilentResult: createMockJSAuthResult(),
        );
        final pca = await WebSingleAccountPca.create(config: testConfig);

        final result = await pca.acquireTokenSilent(scopes: ['User.Read']);

        expect(result.accessToken, mockAccessToken);
        expect(tracker.callCount('acquireTokenSilent'), 1);
      });

      test('throws on error', () async {
        tracker = installMockMsalAuth(
          acquireTokenSilentError: createMockJSError(
            errorCode: 'interaction_required',
            errorMessage: 'Needs interaction',
            name: 'InteractionRequiredAuthError',
          ),
        );
        final pca = await WebSingleAccountPca.create(config: testConfig);

        expect(
          pca.acquireTokenSilent(scopes: ['User.Read']),
          throwsA(isA<MsalUiRequiredException>()),
        );
      });
    });
  });
}
