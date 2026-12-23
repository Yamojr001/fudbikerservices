import 'package:flutter/foundation.dart';

enum FudEnvironment {
  dev,
  staging,
  prod,
}

class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.socketUrl,
    required this.appName,
  });

  final FudEnvironment environment;
  final String apiBaseUrl;
  final String socketUrl;
  final String appName;

  static String get _defaultDevOrigin {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // Android Emulator maps host loopback to 10.0.2.2
      return 'http://10.0.2.2:4000';
    }
    // iOS Simulator, macOS, and Web reach the local backend on 127.0.0.1
    return 'http://127.0.0.1:4000';
  }

  factory AppConfig.forEnvironment(
    FudEnvironment env, {
    required String baseAppName,
  }) {
    const definedApiUrl = String.fromEnvironment('API_BASE_URL');
    const definedSocketUrl = String.fromEnvironment('SOCKET_URL');

    switch (env) {
      case FudEnvironment.dev:
        final origin = _defaultDevOrigin;
        return AppConfig(
          environment: env,
          apiBaseUrl: definedApiUrl.isNotEmpty ? definedApiUrl : '$origin/api/v1',
          socketUrl: definedSocketUrl.isNotEmpty ? definedSocketUrl : origin,
          appName: '$baseAppName (Dev)',
        );
      case FudEnvironment.staging:
        return AppConfig(
          environment: env,
          apiBaseUrl: definedApiUrl.isNotEmpty
              ? definedApiUrl
              : 'https://staging-api.fudbike.edu.ng/api/v1',
          socketUrl: definedSocketUrl.isNotEmpty
              ? definedSocketUrl
              : 'https://staging-api.fudbike.edu.ng',
          appName: '$baseAppName (Staging)',
        );
      case FudEnvironment.prod:
        return AppConfig(
          environment: env,
          apiBaseUrl: definedApiUrl.isNotEmpty
              ? definedApiUrl
              : 'https://api.fudbike.edu.ng/api/v1',
          socketUrl: definedSocketUrl.isNotEmpty
              ? definedSocketUrl
              : 'https://api.fudbike.edu.ng',
          appName: baseAppName,
        );
    }
  }
}
