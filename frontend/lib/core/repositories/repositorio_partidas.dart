import 'package:quem_e_o_impostor/core/database/banco_partidas.dart';
import 'package:quem_e_o_impostor/core/models/partida.dart';
import 'package:quem_e_o_impostor/core/services/servico_armazenamento.dart';

class PartidaRepository {
  final PartidaDatabaseService _database;
  final StorageService _legacyStorage;
  bool _initialized = false;

  PartidaRepository({
    PartidaDatabaseService? database,
    StorageService? legacyStorage,
  }) : _database = database ?? PartidaDatabaseService.instance,
       _legacyStorage = legacyStorage ?? StorageService();

  Future<void> initialize() async {
    if (_initialized) return;
    await _database.initialize();
    await _migrateLegacyHistory();
    _initialized = true;
  }

  Future<void> _migrateLegacyHistory() async {
    if (await _legacyStorage.historicoMigradoParaSqlite()) return;

    final legacyMatches = await _legacyStorage.carregarHistoricoLegado();
    if (legacyMatches.isNotEmpty && await _database.count() == 0) {
      await _database.insertLegacy(legacyMatches);
    }
    await _legacyStorage.finalizarMigracaoHistoricoSqlite();
  }

  Future<int> insert(Partida partida) async {
    await initialize();
    return _database.insert(partida);
  }

  Future<List<Partida>> list({
    String search = '',
    bool favoritesOnly = false,
  }) async {
    await initialize();
    return _database.list(search: search, favoritesOnly: favoritesOnly);
  }

  Future<int> update(Partida partida) async {
    await initialize();
    return _database.update(partida);
  }

  Future<int> delete(int id) async {
    await initialize();
    return _database.delete(id);
  }

  Future<int> deleteAll() async {
    await initialize();
    return _database.deleteAll();
  }
}
