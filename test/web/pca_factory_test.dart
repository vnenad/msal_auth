@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:msal_auth/msal_auth.dart';
import 'package:msal_auth/src/core/web/pca_factory.dart';

import 'mock_msal_js.dart';

void main() {
  tearDown(removeMockMsalAuth);

  group('Web PCA Factory', () {
    group('createSingleAccountPca', () {
      test('throws MsalPcaInitException when webConfig is null', () {
        expect(
          createSingleAccountPca(
            clientId: 'test',
          ),
          throwsA(
            isA<MsalPcaInitException>().having(
              (e) => e.message,
              'message',
              'WebConfig is required for web platform',
            ),
          ),
        );
      });

      test('creates WebSingleAccountPca when webConfig is provided', () async {
        installMockMsalAuth();

        final pca = await createSingleAccountPca(
          clientId: 'test',
          webConfig: WebConfig(
            clientId: 'test-client-id',
            tenant: 'test-tenant',
            redirectUri: 'http://localhost:8080',
          ),
        );

        expect(pca, isNotNull);
      });
    });

    group('createMultipleAccountPca', () {
      test('throws MsalPcaInitException when webConfig is null', () {
        expect(
          createMultipleAccountPca(
            clientId: 'test',
          ),
          throwsA(
            isA<MsalPcaInitException>().having(
              (e) => e.message,
              'message',
              'WebConfig is required for web platform',
            ),
          ),
        );
      });

      test('creates WebMultipleAccountPca when webConfig is provided',
          () async {
        installMockMsalAuth();

        final pca = await createMultipleAccountPca(
          clientId: 'test',
          webConfig: WebConfig(
            clientId: 'test-client-id',
            tenant: 'test-tenant',
            redirectUri: 'http://localhost:8080',
          ),
        );

        expect(pca, isNotNull);
      });
    });
  });
}
