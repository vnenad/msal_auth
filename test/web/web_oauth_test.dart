@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:msal_auth/msal_auth.dart';
import 'package:msal_auth/src/core/web/web_oauth.dart';

import 'mock_msal_js.dart';

WebConfig get testConfig => WebConfig(
      clientId: 'test-client-id',
      tenant: 'test-tenant',
      redirectUri: 'http://localhost:8080',
    );

void main() {
  late MockCallTracker tracker;

  tearDown(removeMockMsalAuth);

  group('WebOAuth', () {
    group('init', () {
      test('calls jsInit with correct config', () async {
        tracker = installMockMsalAuth();
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        expect(tracker.callCount('init'), 1);
        final call = tracker.lastCall('init')!;
        final config = call.args[0]! as JSObject;
        expect(
          (config as dynamic).clientId.toString(),
          'test-client-id',
        );
      });

      test('throws MsalPcaInitException on JS error', () async {
        tracker = installMockMsalAuth(
          initError: createMockJSError(
            errorCode: 'init_failed',
            errorMessage: 'Init failed',
          ),
        );
        final oauth = WebOAuth(testConfig);

        expect(
          oauth.init(),
          throwsA(isA<MsalPcaInitException>()),
        );
      });
    });

    group('acquireToken', () {
      test('returns parsed AuthenticationResult on success', () async {
        tracker = installMockMsalAuth(
          acquireTokenResult: createMockJSAuthResult(),
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        final result = await oauth.acquireToken(scopes: ['User.Read']);

        expect(result.accessToken, mockAccessToken);
        expect(result.idToken, mockIdToken);
        expect(result.authority, mockAuthority);
        expect(result.tenantId, mockTenantId);
        expect(result.correlationId, mockCorrelationId);
        expect(result.authenticationScheme, 'Bearer');
        expect(
          result.expiresOn,
          DateTime.fromMillisecondsSinceEpoch(mockExpiresOnMs),
        );
        expect(result.scopes, ['User.Read']);
        expect(result.account.id, mockAccountId);
        expect(result.account.username, mockUsername);
        expect(result.account.name, mockDisplayName);
      });

      test('passes scopes, prompt, loginHint, and webUseRedirect', () async {
        tracker = installMockMsalAuth(
          acquireTokenResult: createMockJSAuthResult(),
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        await oauth.acquireToken(
          scopes: ['User.Read', 'Mail.Read'],
          prompt: Prompt.login,
          loginHint: 'user@example.com',
          webUseRedirect: true,
        );

        expect(tracker.callCount('acquireToken'), 1);
        final call = tracker.lastCall('acquireToken')!;

        // Verify scopes
        final scopes = (call.args[0]! as JSArray<JSString>)
            .toDart
            .map((s) => s.toDart)
            .toList();
        expect(scopes, ['User.Read', 'Mail.Read']);

        // Verify prompt
        expect((call.args[1]! as JSString).toDart, 'login');

        // Verify loginHint
        expect((call.args[2]! as JSString).toDart, 'user@example.com');

        // Verify webUseRedirect
        expect((call.args[3]! as JSBoolean).toDart, true);
      });

      test('throws MsalException when result is null', () async {
        tracker = installMockMsalAuth();
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        expect(
          oauth.acquireToken(scopes: ['User.Read']),
          throwsA(
            isA<MsalException>().having(
              (e) => e.message,
              'message',
              'No authentication result',
            ),
          ),
        );
      });

      test('maps user_cancelled error to MsalUserCancelException', () async {
        tracker = installMockMsalAuth(
          acquireTokenError: createMockJSError(
            errorCode: 'user_cancelled',
            errorMessage: 'User cancelled the flow',
          ),
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        expect(
          oauth.acquireToken(scopes: ['User.Read']),
          throwsA(
            isA<MsalUserCancelException>().having(
              (e) => e.message,
              'message',
              'User cancelled the flow',
            ),
          ),
        );
      });

      test(
        'maps InteractionRequiredAuthError to MsalUiRequiredException',
        () async {
          tracker = installMockMsalAuth(
            acquireTokenError: createMockJSError(
              errorCode: 'interaction_required',
              errorMessage: 'Interaction required',
              name: 'InteractionRequiredAuthError',
            ),
          );
          final oauth = WebOAuth(testConfig);
          await oauth.init();

          expect(
            oauth.acquireToken(scopes: ['User.Read']),
            throwsA(isA<MsalUiRequiredException>()),
          );
        },
      );

      test('maps ServerError to MsalServerException', () async {
        tracker = installMockMsalAuth(
          acquireTokenError: createMockJSError(
            errorCode: 'server_error',
            errorMessage: 'Server error occurred',
            name: 'ServerError',
          ),
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        expect(
          oauth.acquireToken(scopes: ['User.Read']),
          throwsA(isA<MsalServerException>()),
        );
      });

      test('maps generic JS error to MsalClientException', () async {
        tracker = installMockMsalAuth(
          acquireTokenError: createMockJSError(
            errorCode: 'some_error',
            errorMessage: 'Something went wrong',
            name: 'BrowserAuthError',
          ),
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        expect(
          oauth.acquireToken(scopes: ['User.Read']),
          throwsA(
            isA<MsalClientException>().having(
              (e) => e.errorCode,
              'errorCode',
              'some_error',
            ),
          ),
        );
      });
    });

    group('acquireTokenSilent', () {
      test('returns parsed AuthenticationResult on success', () async {
        tracker = installMockMsalAuth(
          acquireTokenSilentResult: createMockJSAuthResult(),
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        final result = await oauth.acquireTokenSilent(scopes: ['User.Read']);

        expect(result.accessToken, mockAccessToken);
        expect(result.authenticationScheme, 'Bearer');
        expect(result.account.id, mockAccountId);
      });

      test('passes scopes and identifier', () async {
        tracker = installMockMsalAuth(
          acquireTokenSilentResult: createMockJSAuthResult(),
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        await oauth.acquireTokenSilent(
          scopes: ['User.Read'],
          identifier: 'account-123',
        );

        expect(tracker.callCount('acquireTokenSilent'), 1);
        final call = tracker.lastCall('acquireTokenSilent')!;
        final scopes = (call.args[0]! as JSArray<JSString>)
            .toDart
            .map((s) => s.toDart)
            .toList();
        expect(scopes, ['User.Read']);
        expect((call.args[1]! as JSString).toDart, 'account-123');
      });

      test('throws MsalException when result is null', () async {
        tracker = installMockMsalAuth();
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        expect(
          oauth.acquireTokenSilent(scopes: ['User.Read']),
          throwsA(
            isA<MsalException>().having(
              (e) => e.message,
              'message',
              'No authentication result',
            ),
          ),
        );
      });

      test('maps user_cancelled error to MsalUserCancelException', () async {
        tracker = installMockMsalAuth(
          acquireTokenSilentError: createMockJSError(
            errorCode: 'user_cancelled',
            errorMessage: 'User cancelled',
          ),
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        expect(
          oauth.acquireTokenSilent(scopes: ['User.Read']),
          throwsA(isA<MsalUserCancelException>()),
        );
      });

      test(
        'maps interaction_required error to MsalUiRequiredException',
        () async {
          tracker = installMockMsalAuth(
            acquireTokenSilentError: createMockJSError(
              errorCode: 'interaction_required',
              errorMessage: 'Interaction required',
              name: 'InteractionRequiredAuthError',
            ),
          );
          final oauth = WebOAuth(testConfig);
          await oauth.init();

          expect(
            oauth.acquireTokenSilent(scopes: ['User.Read']),
            throwsA(isA<MsalUiRequiredException>()),
          );
        },
      );
    });

    group('getAccount', () {
      test('returns parsed Account when found', () async {
        tracker = installMockMsalAuth(
          getAccountResult: createMockJSAccount(),
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        final account = await oauth.getAccount();

        expect(account.id, mockAccountId);
        expect(account.username, mockUsername);
        expect(account.name, mockDisplayName);
      });

      test('passes identifier to JS', () async {
        tracker = installMockMsalAuth(
          getAccountResult: createMockJSAccount(),
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        await oauth.getAccount('my-account-id');

        expect(tracker.callCount('getAccount'), 1);
        final call = tracker.lastCall('getAccount')!;
        expect((call.args[0]! as JSString).toDart, 'my-account-id');
      });

      test('throws MsalException when account is null', () async {
        tracker = installMockMsalAuth();
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        expect(
          oauth.getAccount(),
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
      test('returns list of parsed Accounts', () async {
        tracker = installMockMsalAuth(
          getAccountsResult: [
            createMockJSAccount(
              homeAccountId: 'id-1',
              username: 'user1@example.com',
              name: 'User One',
            ),
            createMockJSAccount(
              homeAccountId: 'id-2',
              username: 'user2@example.com',
              name: 'User Two',
            ),
          ],
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        final accounts = await oauth.getAccounts();

        expect(accounts, hasLength(2));
        expect(accounts[0].id, 'id-1');
        expect(accounts[0].username, 'user1@example.com');
        expect(accounts[1].id, 'id-2');
        expect(accounts[1].name, 'User Two');
      });

      test('returns empty list when no accounts', () async {
        tracker = installMockMsalAuth(getAccountsResult: []);
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        final accounts = await oauth.getAccounts();
        expect(accounts, isEmpty);
      });
    });

    group('logout', () {
      test('calls jsLogout with identifier and showPopup=false', () async {
        tracker = installMockMsalAuth();
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        await oauth.logout('account-123');

        expect(tracker.callCount('logout'), 1);
        final call = tracker.lastCall('logout')!;
        expect((call.args[0]! as JSString).toDart, 'account-123');
        expect((call.args[1]! as JSBoolean).toDart, false);
      });

      test('calls jsLogout with null identifier when not provided', () async {
        tracker = installMockMsalAuth();
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        await oauth.logout();

        expect(tracker.callCount('logout'), 1);
        final call = tracker.lastCall('logout')!;
        expect(call.args[0], isNull);
      });

      test('converts JS error to MsalException on failure', () async {
        tracker = installMockMsalAuth(
          logoutError: createMockJSError(
            errorCode: 'logout_failed',
            errorMessage: 'Logout failed',
          ),
        );
        final oauth = WebOAuth(testConfig);
        await oauth.init();

        expect(
          oauth.logout(),
          throwsA(isA<MsalClientException>()),
        );
      });
    });
  });
}
