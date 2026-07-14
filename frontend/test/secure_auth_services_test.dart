import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quem_e_o_impostor/core/errors/falha_api.dart';
import 'package:quem_e_o_impostor/core/services/servico_token_seguro.dart';
import 'package:quem_e_o_impostor/features/secure_auth/services/servico_autenticacao_api.dart';
import 'package:quem_e_o_impostor/features/secure_auth/services/servico_dados_protegidos.dart';

void main() {
  group('AuthApiService', () {
    test('desserializa access token do contrato SimpleJWT', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/token/');
        expect(request.bodyFields['username'], 'aluno');
        expect(request.bodyFields['password'], 'Senha@123');
        return http.Response(
          jsonEncode({
            'access': 'header.payload.signature',
            'refresh': 'refresh.payload.signature',
          }),
          200,
        );
      });
      final service = AuthApiService(client: client);

      final result = await service.login(
        username: 'aluno',
        password: 'Senha@123',
      );

      expect(result.accessToken, 'header.payload.signature');
      expect(result.tokenType, 'Bearer');
      service.dispose();
    });

    test('traduz 401 de login para credenciais invalidas', () async {
      final service = AuthApiService(
        client: MockClient((_) async => http.Response('{}', 401)),
      );

      expect(
        () => service.login(username: 'aluno', password: 'errada'),
        throwsA(
          isA<ApiFailure>().having(
            (failure) => failure.type,
            'type',
            ApiFailureType.invalidCredentials,
          ),
        ),
      );
      service.dispose();
    });

    test('trata JSON de login invalido', () async {
      final service = AuthApiService(
        client: MockClient((_) async => http.Response('nao-json', 200)),
      );

      expect(
        () => service.login(username: 'aluno', password: 'Senha@123'),
        throwsA(
          isA<ApiFailure>().having(
            (failure) => failure.type,
            'type',
            ApiFailureType.invalidJson,
          ),
        ),
      );
      service.dispose();
    });

    test('trata servidor indisponivel', () async {
      final service = AuthApiService(
        client: MockClient((_) async {
          throw http.ClientException('offline');
        }),
      );

      expect(
        () => service.login(username: 'aluno', password: 'Senha@123'),
        throwsA(
          isA<ApiFailure>().having(
            (failure) => failure.type,
            'type',
            ApiFailureType.serverUnavailable,
          ),
        ),
      );
      service.dispose();
    });
  });

  group('ProtectedDataService', () {
    test(
      'envia Bearer recuperado do armazenamento e le tres atributos',
      () async {
        final storage = _MemoryTokenStorage('jwt-seguro');
        final client = MockClient((request) async {
          expect(request.url.path, '/api/categorias/');
          expect(request.headers['Authorization'], 'Bearer jwt-seguro');
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'nome': 'Comidas',
                'palavras': ['Pizza', 'Cuscuz'],
              },
            ]),
            200,
          );
        });
        final service = ProtectedDataService(
          client: client,
          tokenStorage: storage,
        );

        final categories = await service.fetchCategories();

        expect(categories.single.id, 1);
        expect(categories.single.nome, 'Comidas');
        expect(categories.single.palavras, ['Pizza', 'Cuscuz']);
        service.dispose();
      },
    );

    test('apaga token e sinaliza sessao expirada ao receber 401', () async {
      final storage = _MemoryTokenStorage('jwt-expirado');
      final service = ProtectedDataService(
        client: MockClient((_) async => http.Response('{}', 401)),
        tokenStorage: storage,
      );

      await expectLater(
        service.fetchCategories(),
        throwsA(
          isA<ApiFailure>().having(
            (failure) => failure.type,
            'type',
            ApiFailureType.unauthorized,
          ),
        ),
      );
      expect(storage.token, isNull);
      service.dispose();
    });

    test('trata resposta protegida com JSON invalido', () async {
      final service = ProtectedDataService(
        client: MockClient((_) async => http.Response('{invalido', 200)),
        tokenStorage: _MemoryTokenStorage('jwt'),
      );

      await expectLater(
        service.fetchCategories(),
        throwsA(
          isA<ApiFailure>().having(
            (failure) => failure.type,
            'type',
            ApiFailureType.invalidJson,
          ),
        ),
      );
      service.dispose();
    });

    test('trata falha na leitura do armazenamento seguro', () async {
      final service = ProtectedDataService(
        client: MockClient((_) async => http.Response('[]', 200)),
        tokenStorage: _FailingTokenStorage(),
      );

      await expectLater(
        service.fetchCategories(),
        throwsA(
          isA<ApiFailure>().having(
            (failure) => failure.type,
            'type',
            ApiFailureType.secureStorage,
          ),
        ),
      );
      service.dispose();
    });
  });
}

class _MemoryTokenStorage implements TokenStorage {
  String? token;

  _MemoryTokenStorage(this.token);

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String token) async => this.token = token;
}

class _FailingTokenStorage implements TokenStorage {
  @override
  Future<void> deleteToken() async {
    throw const SecureStorageFailure('falha ao remover');
  }

  @override
  Future<String?> readToken() async {
    throw const SecureStorageFailure('falha ao ler');
  }

  @override
  Future<void> saveToken(String token) async {
    throw const SecureStorageFailure('falha ao salvar');
  }
}
