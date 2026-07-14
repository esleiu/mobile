import 'package:path/path.dart' as path;
import 'package:quem_e_o_impostor/core/models/partida.dart';
import 'package:sqflite/sqflite.dart';

class PartidaDatabaseService {
  static const databaseName = 'impostor95.db';
  static const databaseVersion = 1;
  static const tableName = 'partidas';

  static final PartidaDatabaseService instance = PartidaDatabaseService();

  final DatabaseFactory _databaseFactory;
  final String? _customDatabasePath;
  Database? _database;

  PartidaDatabaseService({DatabaseFactory? factory, String? databasePath})
    : _databaseFactory = factory ?? databaseFactory,
      _customDatabasePath = databasePath;

  Future<Database> get database async {
    final current = _database;
    if (current != null && current.isOpen) return current;

    final databasePath =
        _customDatabasePath ??
        path.join(await getDatabasesPath(), databaseName);
    _database = await _databaseFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        onCreate: _onCreate,
      ),
    );
    return _database!;
  }

  Future<void> _onCreate(Database database, int version) async {
    await database.execute('''
      CREATE TABLE $tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        jogadores TEXT NOT NULL,
        categoria TEXT NOT NULL,
        palavra TEXT NOT NULL,
        impostor TEXT NOT NULL,
        data TEXT NOT NULL,
        observacao TEXT NOT NULL DEFAULT '',
        favorito INTEGER NOT NULL DEFAULT 0 CHECK (favorito IN (0, 1))
      )
    ''');
    await database.execute(
      'CREATE INDEX idx_partidas_data ON $tableName(data DESC)',
    );
    await database.execute(
      'CREATE INDEX idx_partidas_categoria ON $tableName(categoria)',
    );
  }

  Future<void> initialize() async {
    await database;
  }

  Future<int> insert(Partida partida) async {
    final db = await database;
    return db.insert(
      tableName,
      partida.toInsertMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<void> insertLegacy(List<Partida> partidas) async {
    if (partidas.isEmpty) return;
    final db = await database;
    await db.transaction((transaction) async {
      final batch = transaction.batch();
      for (final partida in partidas.reversed) {
        batch.insert(tableName, partida.toInsertMap());
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Partida>> list({
    String search = '',
    bool favoritesOnly = false,
  }) async {
    final db = await database;
    final filters = <String>[];
    final arguments = <Object?>[];
    final normalizedSearch = search.trim().toLowerCase();

    if (normalizedSearch.isNotEmpty) {
      const searchableColumns = [
        'categoria',
        'palavra',
        'impostor',
        'jogadores',
        'observacao',
      ];
      filters.add(
        '(${searchableColumns.map((column) => 'LOWER($column) LIKE ?').join(' OR ')})',
      );
      arguments.addAll(
        List<Object?>.filled(searchableColumns.length, '%$normalizedSearch%'),
      );
    }

    if (favoritesOnly) {
      filters.add('favorito = ?');
      arguments.add(1);
    }

    final rows = await db.query(
      tableName,
      where: filters.isEmpty ? null : filters.join(' AND '),
      whereArgs: arguments.isEmpty ? null : arguments,
      orderBy: 'data DESC, id DESC',
    );
    return rows.map(Partida.fromMap).toList();
  }

  Future<int> update(Partida partida) async {
    final id = partida.id;
    if (id == null) {
      throw ArgumentError('A partida precisa de id para ser atualizada.');
    }
    final values = partida.toMap()..remove('id');
    final db = await database;
    return db.update(tableName, values, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> delete(int id) async {
    final db = await database;
    return db.delete(tableName, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteAll() async {
    final db = await database;
    return db.delete(tableName);
  }

  Future<int> count() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM $tableName',
    );
    return (result.first['total'] as int?) ?? 0;
  }

  Future<void> close() async {
    final current = _database;
    if (current != null && current.isOpen) await current.close();
    _database = null;
  }
}
