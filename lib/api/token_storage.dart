import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_model.dart';

class StoredTokens {
  const StoredTokens({
    required this.accessToken,
    required this.refreshToken,
  });

  final String accessToken;
  final String refreshToken;
}

abstract class TokenStorage {
  Future<StoredTokens?> readTokens();
  Future<void> saveTokens(StoredTokens tokens);
  Future<void> clearTokens();

  Future<FudUser?> readCachedUser() async => null;
  Future<void> saveCachedUser(FudUser user) async {}
  Future<void> clearCachedUser() async {}

  Future<String?> readLastEmail() async => null;
  Future<void> saveLastEmail(String email) async {}

  Future<bool> isBiometricEnabled() async => false;
  Future<void> setBiometricEnabled(bool enabled) async {}

  Future<bool> isAppLockEnabled() async => false;
  Future<void> setAppLockEnabled(bool enabled) async {}

  Future<String?> readLocalPinDigest() async => null;
  Future<void> saveLocalPinDigest(String digest) async {}
}

/// Persists short-lived access tokens, 90-day refresh tokens, cached session profile,
/// and biometric/PIN unlock settings in platform secure storage (Android Keystore / iOS Keychain)
/// so users remain logged in reliably across device power-off and restarts.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  static const _accessKey = 'fud_bike_access_token';
  static const _refreshKey = 'fud_bike_refresh_token';
  static const _cachedUserKey = 'fud_bike_cached_user_json';
  static const _lastEmailKey = 'fud_bike_last_email';
  static const _biometricKey = 'fud_bike_biometric_enabled';
  static const _appLockKey = 'fud_bike_app_lock_enabled';
  static const _pinDigestKey = 'fud_bike_local_pin_digest';

  final FlutterSecureStorage _storage;

  @override
  Future<StoredTokens?> readTokens() async {
    final access = await _storage.read(key: _accessKey);
    final refresh = await _storage.read(key: _refreshKey);
    if (access == null || access.isEmpty || refresh == null || refresh.isEmpty) {
      return null;
    }
    return StoredTokens(accessToken: access, refreshToken: refresh);
  }

  @override
  Future<void> saveTokens(StoredTokens tokens) async {
    await Future.wait([
      _storage.write(key: _accessKey, value: tokens.accessToken),
      _storage.write(key: _refreshKey, value: tokens.refreshToken),
    ]);
  }

  @override
  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: _accessKey),
      _storage.delete(key: _refreshKey),
      _storage.delete(key: _cachedUserKey),
    ]);
  }

  @override
  Future<FudUser?> readCachedUser() async {
    final raw = await _storage.read(key: _cachedUserKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return FudUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveCachedUser(FudUser user) async {
    await _storage.write(key: _cachedUserKey, value: jsonEncode(user.toJson()));
    await _storage.write(key: _lastEmailKey, value: user.email);
  }

  @override
  Future<void> clearCachedUser() async {
    await _storage.delete(key: _cachedUserKey);
  }

  @override
  Future<String?> readLastEmail() => _storage.read(key: _lastEmailKey);

  @override
  Future<void> saveLastEmail(String email) =>
      _storage.write(key: _lastEmailKey, value: email.trim().toLowerCase());

  @override
  Future<bool> isBiometricEnabled() async =>
      (await _storage.read(key: _biometricKey)) == 'true';

  @override
  Future<void> setBiometricEnabled(bool enabled) =>
      _storage.write(key: _biometricKey, value: enabled ? 'true' : 'false');

  @override
  Future<bool> isAppLockEnabled() async =>
      (await _storage.read(key: _appLockKey)) == 'true';

  @override
  Future<void> setAppLockEnabled(bool enabled) =>
      _storage.write(key: _appLockKey, value: enabled ? 'true' : 'false');

  @override
  Future<String?> readLocalPinDigest() => _storage.read(key: _pinDigestKey);

  @override
  Future<void> saveLocalPinDigest(String digest) =>
      _storage.write(key: _pinDigestKey, value: digest);
}

class InMemoryTokenStorage implements TokenStorage {
  StoredTokens? _tokens;
  FudUser? _cachedUser;
  String? _lastEmail;
  bool _biometricEnabled = false;
  bool _appLockEnabled = false;
  String? _pinDigest;

  @override
  Future<StoredTokens?> readTokens() async => _tokens;

  @override
  Future<void> saveTokens(StoredTokens tokens) async {
    _tokens = tokens;
  }

  @override
  Future<void> clearTokens() async {
    _tokens = null;
    _cachedUser = null;
  }

  @override
  Future<FudUser?> readCachedUser() async => _cachedUser;

  @override
  Future<void> saveCachedUser(FudUser user) async {
    _cachedUser = user;
    _lastEmail = user.email;
  }

  @override
  Future<void> clearCachedUser() async {
    _cachedUser = null;
  }

  @override
  Future<String?> readLastEmail() async => _lastEmail;

  @override
  Future<void> saveLastEmail(String email) async {
    _lastEmail = email.trim().toLowerCase();
  }

  @override
  Future<bool> isBiometricEnabled() async => _biometricEnabled;

  @override
  Future<void> setBiometricEnabled(bool enabled) async {
    _biometricEnabled = enabled;
  }

  @override
  Future<bool> isAppLockEnabled() async => _appLockEnabled;

  @override
  Future<void> setAppLockEnabled(bool enabled) async {
    _appLockEnabled = enabled;
  }

  @override
  Future<String?> readLocalPinDigest() async => _pinDigest;

  @override
  Future<void> saveLocalPinDigest(String digest) async {
    _pinDigest = digest;
  }
}
