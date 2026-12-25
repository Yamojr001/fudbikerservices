import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/fud_api_client.dart';
import '../api/token_storage.dart';
import '../auth/biometric_auth_service.dart';
import '../config/app_config.dart';
import '../notifications/fud_alert_service.dart';
import '../realtime/fud_socket_client.dart';

/// Must be overridden at the root `ProviderScope` in each Flutter app's flavor entrypoint.
final appConfigProvider = Provider<AppConfig>((ref) {
  throw UnimplementedError('Override appConfigProvider in ProviderScope');
});

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return SecureTokenStorage();
});

final biometricAuthServiceProvider = Provider<BiometricAuthService>((ref) {
  return BiometricAuthService();
});

final fudAlertServiceProvider = Provider<FudAlertService>((ref) {
  return FudAlertService();
});

final fudApiClientProvider = Provider<FudApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final storage = ref.watch(tokenStorageProvider);
  return FudApiClient(config: config, tokenStorage: storage);
});

final fudSocketClientProvider = Provider<FudSocketClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final storage = ref.watch(tokenStorageProvider);
  final api = ref.watch(fudApiClientProvider);
  final client = FudSocketClient(
    config: config,
    tokenStorage: storage,
    onRefreshToken: api.refreshAccessToken,
  );
  ref.onDispose(client.dispose);
  return client;
});
