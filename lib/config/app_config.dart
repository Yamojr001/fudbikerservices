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

  factory AppConfig.forEnvironment(
    FudEnvironment env, {
    required String baseAppName,
  }) {
    const definedApiUrl = String.fromEnvironment('API_BASE_URL');
    const definedSocketUrl = String.fromEnvironment('SOCKET_URL');

    switch (env) {
      case FudEnvironment.dev:
        // Works out of the box on iOS Simulator, macOS, Web, and physical/emulated Android
        // devices with `adb reverse tcp:4000 tcp:4000`. Override with --dart-define if needed.
        return AppConfig(
          environment: env,
          apiBaseUrl: definedApiUrl.isNotEmpty
              ? definedApiUrl
              : 'http://127.0.0.1:4000/api/v1',
          socketUrl: definedSocketUrl.isNotEmpty
              ? definedSocketUrl
              : 'http://127.0.0.1:4000',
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
