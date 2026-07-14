import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quem_e_o_impostor/core/database/banco_partidas.dart';
import 'package:quem_e_o_impostor/core/models/partida.dart';
import 'package:quem_e_o_impostor/core/repositories/repositorio_partidas.dart';
import 'package:quem_e_o_impostor/core/services/servico_armazenamento.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late PartidaDatabaseService database;

  setUpAll(sqfliteFfiInit);

  setUp(() {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
    database = PartidaDatabaseService(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'cria automaticamente a tabela partidas com os campos esperados',
    () async {
      final db = await database.database;

      final columns = await db.rawQuery(
        'PRAGMA table_info(${PartidaDatabaseService.tableName})',
      );

      expect(
        columns.map((column) => column['name']),
        containsAll([
          'id',
          'jogadores',
          'categoria',
          'palavra',
          'impostor',
          'data',
          'observacao',
          'favorito',
        ]),
      );
    },
  );

  test('executa CRUD completo e reconstrói Partida com fromMap', () async {
    final original = _match(
      categoria: 'Comidas',
      palavra: 'Cuscuz',
      observacao: 'Rodada equilibrada',
    );

    final id = await database.insert(original);
    var stored = (await database.list()).single;
    expect(stored.id, id);
    expect(stored.jogadores, ['Ana', 'Bruno', 'Caio']);
    expect(stored.categoria, 'Comidas');
    expect(stored.observacao, 'Rodada equilibrada');

    await database.update(
      stored.copyWith(observacao: 'Editada depois', favorito: true),
    );
    stored = (await database.list()).single;
    expect(stored.observacao, 'Editada depois');
    expect(stored.favorito, isTrue);

    expect(await database.delete(id), 1);
    expect(await database.list(), isEmpty);
  });

  test('busca local usa SQL LIKE e combina filtro de favoritos', () async {
    await database.insert(
      _match(
        categoria: 'Animais',
        palavra: 'Gato',
        observacao: 'Ana venceu',
        favorito: true,
      ),
    );
    await database.insert(
      _match(
        categoria: 'Lugares',
        palavra: 'Praia',
        observacao: 'Rodada curta',
      ),
    );

    expect((await database.list(search: 'ana')).length, 2);
    expect((await database.list(search: 'gato')).single.categoria, 'Animais');
    expect((await database.list(search: 'venceu')).single.palavra, 'Gato');
    expect((await database.list(favoritesOnly: true)).single.palavra, 'Gato');
    expect(await database.list(search: 'praia', favoritesOnly: true), isEmpty);
  });

  test('migra uma única vez o histórico legado do SharedPreferences', () async {
    final legacy = _match(
      categoria: 'Objetos',
      palavra: 'Caneta',
      observacao: 'Registro legado',
    );
    SharedPreferences.setMockInitialValues({
      'historico_partidas': [jsonEncode(legacy.toJson())],
    });
    final repository = PartidaRepository(
      database: database,
      legacyStorage: StorageService(),
    );

    await repository.initialize();
    await repository.initialize();

    final matches = await repository.list();
    expect(matches.single.palavra, 'Caneta');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('historico_partidas'), isNull);
    expect(prefs.getBool('historico_migrado_para_sqlite'), isTrue);
  });
}

Partida _match({
  required String categoria,
  required String palavra,
  required String observacao,
  bool favorito = false,
}) {
  return Partida(
    jogadores: const ['Ana', 'Bruno', 'Caio'],
    categoria: categoria,
    palavra: palavra,
    impostor: 'Bruno',
    data: DateTime.utc(2026, 7, 1, 10, 30),
    observacao: observacao,
    favorito: favorito,
  );
}
