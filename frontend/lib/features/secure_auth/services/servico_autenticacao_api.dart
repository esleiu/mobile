import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:quem_e_o_impostor/core/errors/falha_api.dart';
import 'package:quem_e_o_impostor/core/services/configuracao_api.dart';
import 'package:quem_e_o_impostor/features/secure_auth/models/resultado_login.dart';

class AuthApiService {
  final http.Client _client;

  AuthApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<LoginResult> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _client
          .post(
            ApiConfig.uri('/api/token/'),
            headers: const {'Accept': 'application/json'},
            body: {'username': username, 'password': password},
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode == 401) {
        throw const ApiFailure(
          ApiFailureType.invalidCredentials,
          'Usuario ou senha invalidos.',
          statusCode: 401,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiFailure(
          ApiFailureType.server,
          'A autenticacao falhou no servidor (status ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('JSON de login inesperado.');
      }
      return LoginResult.fromJson(decoded);
    } on ApiFailure {
      rethrow;
    } on TimeoutException {
      throw const ApiFailure(
        ApiFailureType.timeout,
        'A conexao excedeu o tempo limite. Tente novamente.',
      );
    } on SocketException {
      throw const ApiFailure(
        ApiFailureType.serverUnavailable,
        'Servidor indisponivel. Confira a rede e tente novamente.',
      );
    } on http.ClientException {
      throw const ApiFailure(
        ApiFailureType.serverUnavailable,
        'Nao foi possivel conectar ao servidor.',
      );
    } on FormatException {
      throw const ApiFailure(
        ApiFailureType.invalidJson,
        'O servidor retornou um JSON invalido.',
      );
    } on StateError {
      throw const ApiFailure(
        ApiFailureType.insecureTransport,
        'Conexao HTTP bloqueada. Configure uma URL HTTPS.',
      );
    }
  }

  void dispose() => _client.close();
}
