class LoginResult {
  final String accessToken;
  final String tokenType;
  final int expiresIn;

  const LoginResult({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
  });

  factory LoginResult.fromJson(Map<String, dynamic> json) {
    final accessToken = json['access'] ?? json['accessToken'];
    final tokenType = json['tokenType'] ?? 'Bearer';
    final expiresIn = json['expiresIn'] ?? 300;

    if (accessToken is! String ||
        accessToken.isEmpty ||
        tokenType is! String ||
        expiresIn is! int) {
      throw const FormatException('Resposta de login invalida.');
    }

    return LoginResult(
      accessToken: accessToken,
      tokenType: tokenType,
      expiresIn: expiresIn,
    );
  }
}
