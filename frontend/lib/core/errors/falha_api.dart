enum ApiFailureType {
  serverUnavailable,
  timeout,
  invalidCredentials,
  unauthorized,
  invalidJson,
  secureStorage,
  insecureTransport,
  server,
  unknown,
}

class ApiFailure implements Exception {
  final ApiFailureType type;
  final String message;
  final int? statusCode;

  const ApiFailure(this.type, this.message, {this.statusCode});

  @override
  String toString() => message;
}
