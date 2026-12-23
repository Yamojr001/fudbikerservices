import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fud_core/fud_core.dart';

class _MockAdapter implements HttpClientAdapter {
  _MockAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  group('AuthRefreshInterceptor', () {
    test('refreshes expired token on 401 and transparently replays original request', () async {
      final storage = InMemoryTokenStorage();
      await storage.saveTokens(
        const StoredTokens(accessToken: 'expired_access', refreshToken: 'old_refresh'),
      );

      final mainDio = Dio(BaseOptions(baseUrl: 'https://test.local/api/v1'));
      final refreshDio = Dio(BaseOptions(baseUrl: 'https://test.local/api/v1'));

      var mainCalls = 0;
      mainDio.httpClientAdapter = _MockAdapter((options) async {
        mainCalls += 1;
        if (options.headers['Authorization'] == 'Bearer expired_access') {
          return ResponseBody.fromString(
            jsonEncode({'message': 'Token expired'}),
            401,
            headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
          );
        }
        expect(options.headers['Authorization'], 'Bearer fresh_access');
        return ResponseBody.fromString(
          jsonEncode({
            'user': {
              'id': 'u_1',
              'email': 'yusuf@fud.edu.ng',
              'role': 'STUDENT',
              'status': 'ACTIVE',
            }
          }),
          200,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        );
      });

      refreshDio.httpClientAdapter = _MockAdapter((options) async {
        expect(options.path, '/auth/refresh');
        return ResponseBody.fromString(
          jsonEncode({
            'accessToken': 'fresh_access',
            'refreshToken': 'fresh_refresh',
          }),
          200,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        );
      });

      final client = FudApiClient(
        config: AppConfig.forEnvironment(FudEnvironment.dev, baseAppName: 'Test'),
        tokenStorage: storage,
        dio: mainDio,
        refreshDio: refreshDio,
      );

      final user = await client.getMe();
      expect(mainCalls, 2);
      expect(user.email, 'yusuf@fud.edu.ng');
      final saved = await storage.readTokens();
      expect(saved?.accessToken, 'fresh_access');
      expect(saved?.refreshToken, 'fresh_refresh');
    });

    test('coalesces concurrent refreshAccessToken calls into a single /auth/refresh request',
        () async {
      final storage = InMemoryTokenStorage();
      await storage.saveTokens(
        const StoredTokens(accessToken: 'expired_access', refreshToken: 'r_1'),
      );

      final mainDio = Dio(BaseOptions(baseUrl: 'https://test.local/api/v1'));
      final refreshDio = Dio(BaseOptions(baseUrl: 'https://test.local/api/v1'));
      var refreshCalls = 0;

      refreshDio.httpClientAdapter = _MockAdapter((options) async {
        refreshCalls += 1;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return ResponseBody.fromString(
          jsonEncode({
            'accessToken': 'access_2',
            'refreshToken': 'refresh_2',
          }),
          200,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        );
      });

      final client = FudApiClient(
        config: AppConfig.forEnvironment(FudEnvironment.dev, baseAppName: 'Test'),
        tokenStorage: storage,
        dio: mainDio,
        refreshDio: refreshDio,
      );

      final results = await Future.wait([
        client.refreshAccessToken(),
        client.refreshAccessToken(),
        client.refreshAccessToken(),
      ]);

      expect(results, [true, true, true]);
      expect(refreshCalls, 1);
      final saved = await storage.readTokens();
      expect(saved?.accessToken, 'access_2');
      expect(saved?.refreshToken, 'refresh_2');
    });
  });

  group('FudSocketClient exponential backoff', () {
    test('grows exponentially and caps at 30 seconds', () {
      expect(FudSocketClient.backoffDelayForAttempt(0), const Duration(seconds: 1));
      expect(FudSocketClient.backoffDelayForAttempt(1), const Duration(seconds: 2));
      expect(FudSocketClient.backoffDelayForAttempt(2), const Duration(seconds: 4));
      expect(FudSocketClient.backoffDelayForAttempt(3), const Duration(seconds: 8));
      expect(FudSocketClient.backoffDelayForAttempt(4), const Duration(seconds: 16));
      expect(FudSocketClient.backoffDelayForAttempt(5), const Duration(seconds: 30));
      expect(FudSocketClient.backoffDelayForAttempt(12), const Duration(seconds: 30));
    });
  });
}
