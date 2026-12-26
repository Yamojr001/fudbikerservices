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
        reqOptions.path.contains('/auth/pin/login') ||
        reqOptions.path.contains('/auth/account/check') ||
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
  Future<int> requestEmailOtp({
    required String email,
    required String deviceId,
    String? intendedRole,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/email/otp/request',
      data: {
        'email': email,
        'deviceId': deviceId,
        'intendedRole': ?intendedRole,
      },
    );
    return (res.data?['resendAfterSeconds'] as num?)?.toInt() ?? 60;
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
    await tokenStorage.saveCachedUser(session.user);
    return session;
  }

  Future<AccountCheckResult> checkAccount(String email) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/account/check',
      data: {'email': email.trim().toLowerCase()},
    );
    return AccountCheckResult.fromJson(res.data ?? const {});
  }

  Future<AuthSession> loginWithPin({
    required String email,
    required String pin,
    String? deviceId,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/pin/login',
      data: {
        'email': email.trim().toLowerCase(),
        'pin': pin.trim(),
        'deviceId': ?deviceId,
      },
    );
    final session = AuthSession.fromJson(res.data!);
    await tokenStorage.saveTokens(
      StoredTokens(accessToken: session.accessToken, refreshToken: session.refreshToken),
    );
    await tokenStorage.saveCachedUser(session.user);
    await tokenStorage.saveLocalPinDigest(_computeLocalPinDigest(session.user.email, pin.trim()));
    return session;
  }

  Future<bool> setLoginPin({
    required String pin,
    String? currentPin,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/pin/set',
      data: {
        'pin': pin.trim(),
        if (currentPin != null && currentPin.trim().isNotEmpty) 'currentPin': currentPin.trim(),
      },
    );
    final cached = await tokenStorage.readCachedUser();
    if (cached != null) {
      await tokenStorage.saveCachedUser(cached.copyWith(hasPin: true));
      await tokenStorage.saveLocalPinDigest(_computeLocalPinDigest(cached.email, pin.trim()));
    }
    return (res.data?['hasPin'] as bool?) ?? true;
  }

  /// Verifies a PIN against the locally stored offline digest when the device has no signal after reboot.
  Future<bool> verifyOfflinePin(String email, String pin) async {
    final stored = await tokenStorage.readLocalPinDigest();
    if (stored == null || stored.isEmpty) return false;
    return stored == _computeLocalPinDigest(email, pin.trim());
  }

  static String _computeLocalPinDigest(String email, String pin) {
    final input = '${email.trim().toLowerCase()}::$pin::fud-bike-pin-v1';
    var hash = 0x811c9dc5;
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return '${input.length}:${hash.toRadixString(16)}:${pin.codeUnits.fold<int>(17, (a, b) => (a * 31 + b) & 0x7FFFFFFF)}';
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
    await tokenStorage.saveCachedUser(session.user);
    return session;
  }

  Future<FudUser> getMe() async {
    final res = await _dio.get<Map<String, dynamic>>('/auth/me');
    final user = FudUser.fromJson(res.data!['user'] as Map<String, dynamic>);
    await tokenStorage.saveCachedUser(user);
    return user;
  }

  /// Restores a persisted login session reliably across phone power-off, restarts, and brief
  /// offline periods. Only clears the session on explicit 401/403 revocation or suspension.
  Future<FudUser?> restorePersistentSession() async {
    final tokens = await tokenStorage.readTokens();
    if (tokens == null) return null;

    try {
      return await getMe();
    } on DioException catch (err) {
      final status = err.response?.statusCode;
      if (status == 401) {
        await tokenStorage.clearTokens();
        return null;
      }
      if (status == 403) {
        final cached = await tokenStorage.readCachedUser();
        if (cached != null) {
          return cached.copyWith(status: UserStatus.suspended);
        }
        await tokenStorage.clearTokens();
        return null;
      }
      // Network/timeout error after power-on or restart -> keep user logged in with cached profile!
      return tokenStorage.readCachedUser();
    } catch (_) {
      return tokenStorage.readCachedUser();
    }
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
    VehicleType? vehicleType,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/campus/nearby-bikes',
      queryParameters: {
        'lat': lat.toStringAsFixed(7),
        'lng': lng.toStringAsFixed(7),
        if (vehicleType != null) 'vehicleType': vehicleType.apiValue,
      },
    );
    final rawList = (res.data?['bikes'] as List<dynamic>?) ?? const [];
    return rawList.map((e) => NearbyBikeMarker.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<CandidateRider>> getCandidateBikers({
    required double lat,
    required double lng,
    int limit = 5,
    VehicleType? vehicleType,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/campus/candidate-bikers',
      queryParameters: {
        'lat': lat.toStringAsFixed(7),
        'lng': lng.toStringAsFixed(7),
        'limit': limit,
        if (vehicleType != null) 'vehicleType': vehicleType.apiValue,
      },
    );
    final rawList = (res.data?['riders'] as List<dynamic>?) ?? const [];
    return rawList.map((e) => CandidateRider.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> rateTrip({
    required String tripId,
    required int rating,
    String? note,
  }) async {
    await _dio.post<void>(
      '/trips/$tripId/rate',
      data: {
        'rating': rating,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
  }

  Future<void> reportTripIncident({
    required String tripId,
    required String description,
    double? lat,
    double? lng,
  }) async {
    await _dio.post<void>(
      '/trips/$tripId/report',
      data: {
        'description': description.trim(),
        'lat': ?lat,
        'lng': ?lng,
      },
    );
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

  // --- Wallet & Transactions ---
  Future<WalletSummary> getWalletSummary() async {
    final res = await _dio.get<Map<String, dynamic>>('/wallet/summary');
    return WalletSummary.fromJson(res.data!);
  }

  Future<WalletTransactionsPageData> getWalletTransactions({
    String? type,
    String? direction,
    int limit = 60,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/wallet/transactions',
      queryParameters: {
        if (type != null && type.isNotEmpty && type != 'ALL') 'type': type,
        if (direction != null && direction.isNotEmpty && direction != 'ALL')
          'direction': direction,
        'limit': limit,
      },
    );
    return WalletTransactionsPageData.fromJson(res.data!);
  }

  Future<TopUpInitResponse> initWalletTopUp(int amountKobo) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/wallet/topup/init',
      data: {'amountKobo': amountKobo},
    );
    return TopUpInitResponse.fromJson(res.data!);
  }
}
