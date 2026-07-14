class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static const bool allowInsecureDevelopmentHttp = bool.fromEnvironment(
    'ALLOW_INSECURE_HTTP',
    defaultValue: true,
  );

  static const Duration requestTimeout = Duration(seconds: 8);

  static Uri uri(String path) {
    final base = Uri.parse(baseUrl);
    if (base.scheme != 'https' && !allowInsecureDevelopmentHttp) {
      throw StateError('A API deve utilizar HTTPS fora do ambiente local.');
    }
    return base.resolve(path);
  }

  static bool get isUsingHttps => Uri.parse(baseUrl).scheme == 'https';
}
