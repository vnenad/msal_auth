@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:msal_auth/msal_auth.dart';
import 'package:msal_auth/src/core/web/web_multiple_platform_pca.dart';

import 'mock_msal_js.dart';

WebConfig get testConfig => WebConfig(
      clientId: 'test-client-id',
      tenant: 'test-tenant',
      redirectUri: 'http://localhost:8080',
    );

void main() {
  late MockCallTracker tracker;

  tearDown(removeMockMsalAuth);

  group('WebMultipleAccountPca', () {
    group('create', () {
      test('initializes WebOAuth and calls init', () async {
        tracker = installMockMsalAuth();

        final pca = await WebMultipleAccountPca.create(config: testConfig);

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
          WebMultipleAccountPca.create(config: testConfig),
          throwsA(isA<MsalPcaInitException>()),
        );
      });
    });

    group('getAccount', () {
      test('returns Account for given identifier', () async {
        tracker = installMockMsalAuth(
          getAccountResult: createMockJSAccount(
            homeAccountId: 'specific-id',
            username: 'specific@test.com',
            name: 'Specific User',
          ),
        );
        final pca = await WebMultipleAccountPca.create(config: testConfig);

        final account = await pca.getAccount(identifier: 'specific-id');

        expect(account.id, 'specific-id');
        expect(account.username, 'specific@test.com');

        // Verify identifier was passed to JS
        final call = tracker.lastCall('getAccount')!;
        expect((call.args[0]! as JSString).toDart, 'specific-id');
      });

      test('throws MsalException when account not found', () async {
        tracker = installMockMsalAuth();
        final pca = await WebMultipleAccountPca.create(config: testConfig);

        expect(
          pca.getAccount(identifier: 'nonexistent'),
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

    group('getAccounts', () {
      test('returns list of Accounts', () async {
        tracker = installMockMsalAuth(
          getAccountsResult: [
            createMockJSAccount(
              homeAccountId: 'id-1',
              username: 'user1@test.com',
              name: 'User One',
            ),
            createMockJSAccount(
              homeAccountId: 'id-2',
              username: 'user2@test.com',
              name: 'User Two',
            ),
          ],
        );
        final pca = await WebMultipleAccountPca.create(config: testConfig);

        final accounts = await pca.getAccounts();

        expect(accounts, hasLength(2));
        expect(accounts[0].id, 'id-1');
        expect(accounts[1].id, 'id-2');
      });

      test('returns empty list when no accounts', () async {
        tracker = installMockMsalAuth(getAccountsResult: []);
        final pca = await WebMultipleAccountPca.create(config: testConfig);

        final accounts = await pca.getAccounts();
        expect(accounts, isEmpty);
      });
    });

    group('removeAccount', () {
      test('calls logout with identifier and returns true', () async {
        tracker = installMockMsalAuth();
        final pca = await WebMultipleAccountPca.create(config: testConfig);

        final result = await pca.removeAccount(identifier: 'account-to-remove');

        expect(result, true);
        expect(tracker.callCount('logout'), 1);
        final call = tracker.lastCall('logout')!;
        expect((call.args[0]! as JSString).toDart, 'account-to-remove');
      });
    });

    group('acquireToken', () {
      test('delegates to oauth and returns AuthenticationResult', () async {
        tracker = installMockMsalAuth(
          acquireTokenResult: createMockJSAuthResult(),
        );
        final pca = await WebMultipleAccountPca.create(config: testConfig);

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
        final pca = await WebMultipleAccountPca.create(config: testConfig);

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
        final pca = await WebMultipleAccountPca.create(config: testConfig);

        final result = await pca.acquireTokenSilent(
          scopes: ['User.Read'],
          identifier: 'account-123',
        );

        expect(result.accessToken, mockAccessToken);
        expect(tracker.callCount('acquireTokenSilent'), 1);

        // Verify identifier was passed
        final call = tracker.lastCall('acquireTokenSilent')!;
        expect((call.args[1]! as JSString).toDart, 'account-123');
      });

      test('throws on error', () async {
        tracker = installMockMsalAuth(
          acquireTokenSilentError: createMockJSError(
            errorCode: 'interaction_required',
            errorMessage: 'Needs interaction',
            name: 'InteractionRequiredAuthError',
          ),
        );
        final pca = await WebMultipleAccountPca.create(config: testConfig);

        expect(
          pca.acquireTokenSilent(scopes: ['User.Read']),
          throwsA(isA<MsalUiRequiredException>()),
        );
      });
    });
  });
}
