import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:quem_e_o_impostor/core/errors/falha_api.dart';
import 'package:quem_e_o_impostor/core/models/categoria.dart';
import 'package:quem_e_o_impostor/core/services/configuracao_api.dart';
import 'package:quem_e_o_impostor/core/services/servico_token_seguro.dart';

class ProtectedDataService {
  final http.Client _client;
  final TokenStorage _tokenStorage;

  ProtectedDataService({http.Client? client, TokenStorage? tokenStorage})
    : _client = client ?? http.Client(),
      _tokenStorage = tokenStorage ?? SecureTokenStorage();

  Future<List<Categoria>> fetchCategories() async {
    try {
      final token = await _tokenStorage.readToken();
      if (token == null || token.isEmpty) {
        throw const ApiFailure(
          ApiFailureType.unauthorized,
          'Sessao nao encontrada. Entre novamente.',
          statusCode: 401,
        );
      }

      final response = await _client
          .get(
            ApiConfig.uri('/api/categorias/'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode == 401) {
        await _tokenStorage.deleteToken();
        throw const ApiFailure(
          ApiFailureType.unauthorized,
          'Token invalido ou expirado. Entre novamente.',
          statusCode: 401,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiFailure(
          ApiFailureType.server,
          'Falha ao consultar dados (status ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw const FormatException('A resposta protegida nao e uma lista.');
      }

      return decoded.map<Categoria>((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Item protegido invalido.');
        }
        return Categoria.fromJson(item);
      }).toList();
    } on SecureStorageFailure catch (error) {
      throw ApiFailure(ApiFailureType.secureStorage, error.message);
    } on ApiFailure {
      rethrow;
    } on TimeoutException {
      throw const ApiFailure(
        ApiFailureType.timeout,
        'A consulta excedeu o tempo limite. Tente novamente.',
      );
    } on SocketException {
      throw const ApiFailure(
        ApiFailureType.serverUnavailable,
        'Servidor indisponivel. Confira se a API esta em execucao.',
      );
    } on http.ClientException {
      throw const ApiFailure(
        ApiFailureType.serverUnavailable,
        'Falha de comunicacao com a API.',
      );
    } on FormatException {
      throw const ApiFailure(
        ApiFailureType.invalidJson,
        'A API retornou dados JSON invalidos.',
      );
    } on TypeError {
      throw const ApiFailure(
        ApiFailureType.invalidJson,
        'A API retornou campos em formato invalido.',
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
