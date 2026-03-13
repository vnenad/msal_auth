// This code is adapted from https://github.com/earlybyte/aad_oauth
// Copyright (c) 2020 Earlybyte GmbH
// Licensed under the MIT License
@JS('msalAuth')
library;

import 'dart:js_interop';

import '../../models/models.dart';
import '../../models/web/js_account.dart';
import '../../models/web/js_authentication_result.dart';
import 'msalconfig.dart';

@JS('init')
external JSPromise jsInit(JSMsalConfig config);

@JS('acquireToken')
external JSPromise<JSAuthenticationResult?> jsAcquireToken(
  JSArray<JSString> scopes,
  JSString prompt,
  JSString? loginHint,
  JSBoolean useRedirect,
);

@JS('acquireTokenSilent')
external JSPromise<JSAuthenticationResult?> jsAcquireTokenSilent(
  JSArray<JSString> scopes,
  JSString? identifier,
);

@JS('getAccount')
external JSAccount? jsGetAccount(JSString? identifier);

@JS('getAccounts')
external JSArray<JSAccount> jsGetAccounts();

@JS('logout')
external JSPromise jsLogout(
  JSString? identifier,
  // ignore: avoid_positional_boolean_parameters
  JSBoolean showPopup,
);

/// Extension type for accessing MSAL.js error properties.
extension type _JSMsalError._(JSObject _) implements JSObject {
  external JSString? get errorCode;
  external JSString? get errorMessage;
  external JSString? get name;
}

/// Converts a JS error from MSAL.js into the appropriate [MsalException].
MsalException _convertJsError(Object error) {
  try {
    // ignore: invalid_runtime_check_with_js_interop_types
    final jsError = _JSMsalError._(error as JSObject);
    final errorCode = jsError.errorCode?.toDart ?? '';
    final errorMessage = jsError.errorMessage?.toDart ??
        jsError.name?.toDart ??
        'Unknown error';

    if (errorCode == 'user_cancelled') {
      return MsalUserCancelException(message: errorMessage);
    }

    final name = jsError.name?.toDart ?? '';
    if (name == 'InteractionRequiredAuthError' ||
        errorCode == 'interaction_required') {
      return MsalUiRequiredException(message: errorMessage);
    }

    if (name == 'ServerError' || name == 'ServerException') {
      return MsalServerException(message: errorMessage);
    }

    return MsalClientException(errorCode: errorCode, message: errorMessage);
  } catch (_) {
    return MsalException(message: error.toString());
  }
}

class WebOAuth {
  WebOAuth(this.config);

  final WebConfig config;

  Future<void> init() async {
    try {
      await jsInit(
        JSMsalConfig.fromWebConfig(config),
      ).toDart;
    } catch (e) {
      throw MsalPcaInitException(message: 'Failed to initialize MSAL: $e');
    }
  }

  Future<AuthenticationResult> acquireToken({
    required List<String> scopes,
    Prompt prompt = Prompt.whenRequired,
    String? loginHint,
    bool webUseRedirect = false,
  }) async {
    try {
      final jsAuthenticationResult = await jsAcquireToken(
        scopes.map((scope) => scope.toJS).toList().toJS,
        prompt.name.toJS,
        loginHint?.toJS,
        webUseRedirect.toJS,
      ).toDart;

      if (jsAuthenticationResult == null) {
        throw MsalException(message: 'No authentication result');
      }
      return jsAuthenticationResult.toDart;
    } on MsalException {
      rethrow;
    } catch (e) {
      throw _convertJsError(e);
    }
  }

  Future<AuthenticationResult> acquireTokenSilent({
    required List<String> scopes,
    String? identifier,
  }) async {
    try {
      final jsAuthenticationResult = await jsAcquireTokenSilent(
        scopes.map((scope) => scope.toJS).toList().toJS,
        identifier?.toJS,
      ).toDart;

      if (jsAuthenticationResult == null) {
        throw MsalException(message: 'No authentication result');
      }
      return jsAuthenticationResult.toDart;
    } on MsalException {
      rethrow;
    } catch (e) {
      throw _convertJsError(e);
    }
  }

  Future<Account> getAccount([String? identifier]) async {
    final jsAccount = jsGetAccount(identifier?.toJS);
    if (jsAccount == null) {
      throw MsalException(message: 'No account found');
    }
    return jsAccount.toDart;
  }

  Future<List<Account>> getAccounts() async {
    return jsGetAccounts()
        .toDart
        .map((jsAccount) => jsAccount.toDart)
        .toList();
  }

  Future<void> logout([String? identifier]) async {
    try {
      await jsLogout(identifier?.toJS, false.toJS).toDart;
    } catch (e) {
      throw _convertJsError(e);
    }
  }
}
