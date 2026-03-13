@JS()
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Test data constants for mock MSAL responses.
const mockAccessToken = 'mock-access-token-123';
const mockIdToken = 'mock-id-token-456';
const mockAuthority = 'https://login.microsoftonline.com/test-tenant';
const mockTenantId = 'test-tenant-id';
const mockCorrelationId = 'test-correlation-id';
const mockAccountId = 'home-account-id-789';
const mockUsername = 'testuser@example.com';
const mockDisplayName = 'Test User';
final mockExpiresOnMs = DateTime(2026).millisecondsSinceEpoch;

/// Creates a mock JS account object matching the shape expected by JSAccount.
JSObject createMockJSAccount({
  String homeAccountId = mockAccountId,
  String username = mockUsername,
  String name = mockDisplayName,
}) {
  final obj = JSObject();
  obj['homeAccountId'] = homeAccountId.toJS;
  obj['username'] = username.toJS;
  obj['name'] = name.toJS;
  return obj;
}

/// Creates a mock JS authentication result matching the shape expected by
/// JSAuthenticationResult (with expiresOn as milliseconds, matching
/// normalizeAuthResult from msalv3.js).
JSObject createMockJSAuthResult({
  String accessToken = mockAccessToken,
  int? expiresOn,
  String idToken = mockIdToken,
  String authority = mockAuthority,
  String tenantId = mockTenantId,
  List<String> scopes = const ['User.Read'],
  String correlationId = mockCorrelationId,
  JSObject? account,
}) {
  final obj = JSObject();
  obj['accessToken'] = accessToken.toJS;
  obj['expiresOn'] = (expiresOn ?? mockExpiresOnMs).toJS;
  obj['idToken'] = idToken.toJS;
  obj['authority'] = authority.toJS;
  obj['tenantId'] = tenantId.toJS;
  obj['scopes'] = scopes.map((s) => s.toJS).toList().toJS;
  obj['correlationId'] = correlationId.toJS;
  obj['account'] = account ?? createMockJSAccount();
  return obj;
}

/// Creates a mock JS error with MSAL.js error shape.
JSObject createMockJSError({
  String? errorCode,
  String? errorMessage,
  String? name,
}) {
  final obj = JSObject();
  if (errorCode != null) obj['errorCode'] = errorCode.toJS;
  if (errorMessage != null) obj['errorMessage'] = errorMessage.toJS;
  if (name != null) obj['name'] = name.toJS;
  return obj;
}

/// Tracks calls made to mock JS functions.
class MockCallTracker {
  final List<({String method, List<JSAny?> args})> calls = [];

  void record(String method, [List<JSAny?> args = const []]) {
    calls.add((method: method, args: args));
  }

  int callCount(String method) =>
      calls.where((c) => c.method == method).length;

  ({String method, List<JSAny?> args})? lastCall(String method) {
    final matching = calls.where((c) => c.method == method);
    return matching.isEmpty ? null : matching.last;
  }

  void clear() => calls.clear();
}

/// Installs a mock `msalAuth` object on the global scope.
///
/// The mock has configurable behavior:
/// - [initResult] / [initError]: control init() behavior
/// - [acquireTokenResult] / [acquireTokenError]: control acquireToken() behavior
/// - [acquireTokenSilentResult] / [acquireTokenSilentError]: control acquireTokenSilent()
/// - [getAccountResult]: what getAccount() returns (null = no account)
/// - [getAccountsResult]: what getAccounts() returns
/// - [logoutError]: if set, logout() throws
///
/// Returns a [MockCallTracker] to inspect which JS functions were called.
MockCallTracker installMockMsalAuth({
  JSObject? acquireTokenResult,
  JSObject? acquireTokenError,
  JSObject? acquireTokenSilentResult,
  JSObject? acquireTokenSilentError,
  JSObject? getAccountResult,
  List<JSObject>? getAccountsResult,
  JSObject? initError,
  JSObject? logoutError,
}) {
  final tracker = MockCallTracker();

  final mockInit = (JSObject config) {
    tracker.record('init', [config]);
    if (initError != null) {
      return JSPromise<JSAny?>((JSFunction resolve, JSFunction reject) {
        reject.callAsFunction(null, initError);
      }.toJS,);
    }
    return JSPromise<JSAny?>((JSFunction resolve, JSFunction reject) {
      resolve.callAsFunction();
    }.toJS,);
  }.toJS;

  final mockAcquireToken =
      (JSArray<JSString> scopes, JSString prompt, JSString? loginHint,
          JSBoolean useRedirect,) {
    tracker.record('acquireToken', [scopes, prompt, loginHint, useRedirect]);
    if (acquireTokenError != null) {
      return JSPromise<JSAny?>((JSFunction resolve, JSFunction reject) {
        reject.callAsFunction(null, acquireTokenError);
      }.toJS,);
    }
    return JSPromise<JSAny?>((JSFunction resolve, JSFunction reject) {
      resolve.callAsFunction(null, acquireTokenResult);
    }.toJS,);
  }.toJS;

  final mockAcquireTokenSilent =
      (JSArray<JSString> scopes, JSString? identifier) {
    tracker.record('acquireTokenSilent', [scopes, identifier]);
    if (acquireTokenSilentError != null) {
      return JSPromise<JSAny?>((JSFunction resolve, JSFunction reject) {
        reject.callAsFunction(null, acquireTokenSilentError);
      }.toJS,);
    }
    return JSPromise<JSAny?>((JSFunction resolve, JSFunction reject) {
      resolve.callAsFunction(null, acquireTokenSilentResult);
    }.toJS,);
  }.toJS;

  final mockGetAccount = (JSString? identifier) {
    tracker.record('getAccount', [identifier]);
    return getAccountResult;
  }.toJS;

  final mockGetAccounts = () {
    tracker.record('getAccounts');
    return (getAccountsResult ?? <JSObject>[]).toJS;
  }.toJS;

  final mockLogout = (JSString? identifier, JSBoolean showPopup) {
    tracker.record('logout', [identifier, showPopup]);
    if (logoutError != null) {
      return JSPromise<JSAny?>((JSFunction resolve, JSFunction reject) {
        reject.callAsFunction(null, logoutError);
      }.toJS,);
    }
    return JSPromise<JSAny?>((JSFunction resolve, JSFunction reject) {
      resolve.callAsFunction();
    }.toJS,);
  }.toJS;

  final msalAuth = JSObject();
  msalAuth['init'] = mockInit;
  msalAuth['acquireToken'] = mockAcquireToken;
  msalAuth['acquireTokenSilent'] = mockAcquireTokenSilent;
  msalAuth['getAccount'] = mockGetAccount;
  msalAuth['getAccounts'] = mockGetAccounts;
  msalAuth['logout'] = mockLogout;

  globalContext['msalAuth'] = msalAuth;

  return tracker;
}

/// Removes the mock `msalAuth` from the global scope.
void removeMockMsalAuth() {
  globalContext.delete('msalAuth'.toJS);
}
