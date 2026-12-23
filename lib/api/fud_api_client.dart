import 'dart:async';
import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../motion/motion_sample.dart';
import 'token_storage.dart';

typedef SessionExpiredCallback = void Function();
typedef RefreshTokensCallback = Future<StoredTokens?> Function();

/// Dio interceptor that attaches Bearer tokens and serializes concurrent 401 token
/// refreshes so refresh-token rotation never triggers false reuse alerts.
class AuthRefreshInterceptor extends QueuedInterceptor {
  AuthRefreshInterceptor({
    required this.dio,
    required this.refreshDio,
    required this.tokenStorage,
    this.refreshTokens,
    this.onSessionExpired,
  });

  final Dio dio;
  final Dio refreshDio;
  final TokenStorage tokenStorage;
  final RefreshTokensCallback? refreshTokens;
  final SessionExpiredCallback? onSessionExpired;

  static const _retryFlag = '_fudRetriedAfterRefresh';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final tokens = await tokenStorage.readTokens();
    if (tokens != null && !options.headers.containsKey('Authorization')) {
      options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final reqOptions = err.requestOptions;
    final alreadyRetried = reqOptions.extra[_retryFlag] == true;
    final isAuthEndpoint = reqOptions.path.contains('/auth/refresh') ||
        reqOptions.path.contains('/auth/email/') ||
        reqOptions.path.contains('/auth/google');

    if (statusCode != 401 || alreadyRetried || isAuthEndpoint) {
      if (statusCode == 403 &&
          (err.response?.data?.toString().toLowerCase().contains('suspended') ?? false)) {
        await tokenStorage.clearTokens();
        onSessionExpired?.call();
      }
      return handler.next(err);
    }

    final stored = await tokenStorage.readTokens();
    if (stored == null) {
      onSessionExpired?.call();
      return handler.next(err);
    }

    try {
      final refreshed = refreshTokens != null
          ? await refreshTokens!()
          : await _performRefreshDirectly(stored.refreshToken);

      if (refreshed == null) {
        return handler.next(err);
      }

      final retryOptions = reqOptions.copyWith(
        headers: {
          ...reqOptions.headers,
          'Authorization': 'Bearer ${refreshed.accessToken}',
        },
        extra: {
          ...reqOptions.extra,
          _retryFlag: true,
        },
      );

      final retried = await dio.fetch<dynamic>(retryOptions);
      return handler.resolve(retried);
    } catch (_) {
      await tokenStorage.clearTokens();
      onSessionExpired?.call();
      return handler.next(err);
    }
  }

  Future<StoredTokens?> _performRefreshDirectly(String refreshToken) async {
    final refreshResponse = await refreshDio.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
    );
    final body = refreshResponse.data;
    final nextAccess = body?['accessToken'] as String?;
    final nextRefresh = body?['refreshToken'] as String?;

    if (nextAccess == null || nextRefresh == null) {
      await tokenStorage.clearTokens();
      onSessionExpired?.call();
      return null;
    }

    final nextTokens = StoredTokens(accessToken: nextAccess, refreshToken: nextRefresh);
    await tokenStorage.saveTokens(nextTokens);
    return nextTokens;
  }
}

class FudApiClient {
  FudApiClient({
    required this.config,
    required this.tokenStorage,
    this.onSessionExpired,
    Dio? dio,
    Dio? refreshDio,
  })  : _dio = dio ?? _createBaseDio(config.apiBaseUrl),
        _refreshDio = refreshDio ?? _createBaseDio(config.apiBaseUrl) {
    _dio.interceptors.add(
      AuthRefreshInterceptor(
        dio: _dio,
        refreshDio: _refreshDio,
        tokenStorage: tokenStorage,
        refreshTokens: refreshSessionTokens,
        onSessionExpired: onSessionExpired,
      ),
    );
  }

  final AppConfig config;
  final TokenStorage tokenStorage;
  final SessionExpiredCallback? onSessionExpired;
  final Dio _dio;
  final Dio _refreshDio;
  Future<StoredTokens?>? _inFlightRefresh;

  Dio get rawDio => _dio;

  /// Coalesced token refresh shared by REST 401 retries and Socket.IO reconnects
  /// so concurrent refreshes never collide on single-use refresh token rotation.
  Future<StoredTokens?> refreshSessionTokens() {
    return _inFlightRefresh ??= _executeRefresh().whenComplete(() {
      _inFlightRefresh = null;
    });
  }

  Future<bool> refreshAccessToken() async {
    final tokens = await refreshSessionTokens();
    return tokens != null;
  }

  Future<StoredTokens?> _executeRefresh() async {
    final stored = await tokenStorage.readTokens();
    if (stored == null) {
      onSessionExpired?.call();
      return null;
    }

    try {
      final refreshResponse = await _refreshDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': stored.refreshToken},
      );
      final body = refreshResponse.data;
      final nextAccess = body?['accessToken'] as String?;
      final nextRefresh = body?['refreshToken'] as String?;

      if (nextAccess == null || nextRefresh == null) {
        await tokenStorage.clearTokens();
        onSessionExpired?.call();
        return null;
      }

      final nextTokens = StoredTokens(accessToken: nextAccess, refreshToken: nextRefresh);
      await tokenStorage.saveTokens(nextTokens);
      return nextTokens;
    } catch (_) {
      await tokenStorage.clearTokens();
      onSessionExpired?.call();
      return null;
    }
  }

  static Dio _createBaseDio(String baseUrl) {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
  }

  // --- Auth ---
  Future<void> requestEmailOtp({
    required String email,
    required String deviceId,
  }) async {
    await _dio.post<void>(
      '/auth/email/otp/request',
      data: {'email': email, 'deviceId': deviceId},
    );
  }

  Future<AuthSession> verifyEmailOtp({
    required String email,
    required String code,
    required String deviceId,
    String? intendedRole,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/email/otp/verify',
      data: {
        'email': email,
        'code': code,
        'deviceId': deviceId,
        'intendedRole': ?intendedRole,
      },
    );
    final session = AuthSession.fromJson(res.data!);
    await tokenStorage.saveTokens(
      StoredTokens(accessToken: session.accessToken, refreshToken: session.refreshToken),
    );
    return session;
  }

  Future<AuthSession> signInWithGoogle({
    required String idToken,
    String? deviceId,
    String? intendedRole,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/google',
      data: {
        'idToken': idToken,
        'deviceId': ?deviceId,
        'intendedRole': ?intendedRole,
      },
    );
    final session = AuthSession.fromJson(res.data!);
    await tokenStorage.saveTokens(
      StoredTokens(accessToken: session.accessToken, refreshToken: session.refreshToken),
    );
    return session;
  }

  Future<FudUser> getMe() async {
    final res = await _dio.get<Map<String, dynamic>>('/auth/me');
    return FudUser.fromJson(res.data!['user'] as Map<String, dynamic>);
  }

  Future<void> logout() async {
    final tokens = await tokenStorage.readTokens();
    if (tokens != null) {
      try {
        await _dio.post<void>(
          '/auth/logout',
          data: {'refreshToken': tokens.refreshToken},
        );
      } catch (_) {
        // Always clear local tokens even if network is offline
      }
    }
    await tokenStorage.clearTokens();
  }

  // --- Campus & Off-Campus Zones, Places & Fares ---
  Future<List<CampusZone>> listCampusZones() async {
    final res = await _dio.get<List<dynamic>>('/campus/zones');
    return (res.data ?? const [])
        .map((e) => CampusZone.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CampusPlace>> listCampusPlaces({String? query, bool quickOnly = false}) async {
    final res = await _dio.get<List<dynamic>>(
      '/campus/places',
      queryParameters: {
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        if (quickOnly) 'quickOnly': 'true',
      },
    );
    return (res.data ?? const [])
        .map((e) => CampusPlace.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<NearestPlaceMatch> findNearestCampusPlace({
    required double lat,
    required double lng,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/campus/places/nearest',
      queryParameters: {'lat': lat.toStringAsFixed(7), 'lng': lng.toStringAsFixed(7)},
    );
    return NearestPlaceMatch.fromJson(res.data!);
  }

  Future<FareQuote> getFareQuote({
    String? originZoneId,
    String? destinationZoneId,
    String? originPlaceId,
    String? destinationPlaceId,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/campus/fares/quote',
      queryParameters: {
        'originZoneId': ?originZoneId,
        'destinationZoneId': ?destinationZoneId,
        'originPlaceId': ?originPlaceId,
        'destinationPlaceId': ?destinationPlaceId,
      },
    );
    return FareQuote.fromJson(res.data!);
  }

  Future<List<NearbyBikeMarker>> getNearbyBikes({
    required double lat,
    required double lng,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/campus/nearby-bikes',
      queryParameters: {'lat': lat.toStringAsFixed(7), 'lng': lng.toStringAsFixed(7)},
    );
    final rawList = (res.data?['bikes'] as List<dynamic>?) ?? const [];
    return rawList.map((e) => NearbyBikeMarker.fromJson(e as Map<String, dynamic>)).toList();
  }

  // --- Trips & Motion Telemetry ---
  Future<TripModel?> getActiveTrip() async {
    final res = await _dio.get<Map<String, dynamic>>('/trips/active');
    final raw = res.data?['activeTrip'];
    if (raw == null) return null;
    return TripModel.fromJson(raw as Map<String, dynamic>);
  }

  Future<List<TripModel>> getTripHistory() async {
    final res = await _dio.get<List<dynamic>>('/trips/history');
    return (res.data ?? const [])
        .map((e) => TripModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> uploadMotionBatch(List<MotionSample> samples) async {
    if (samples.isEmpty) return;
    await _dio.post<void>(
      '/telemetry/motion',
      data: {
        'samples': samples.map((s) => s.toJson()).toList(),
      },
    );
  }

  // --- Wallet ---
  Future<WalletSummary> getWalletSummary() async {
    final res = await _dio.get<Map<String, dynamic>>('/wallet/summary');
    return WalletSummary.fromJson(res.data!);
  }

  Future<TopUpInitResponse> initWalletTopUp(int amountKobo) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/wallet/topup/init',
      data: {'amountKobo': amountKobo},
    );
    return TopUpInitResponse.fromJson(res.data!);
  }
}
