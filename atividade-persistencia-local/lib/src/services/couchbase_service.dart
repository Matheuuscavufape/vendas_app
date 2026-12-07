import 'package:cbl/cbl.dart';

class CouchbaseService {
  AsyncDatabase? _database;
  final String databaseName;
  final String? directory;

  CouchbaseService({this.databaseName = 'vendas_app', this.directory});

  AsyncDatabase get database {
    final db = _database;
    if (db == null) {
      throw StateError('Database not initialized. Make sure init() is called first.');
    }
    return db;
  }

  Future<void> init() async {
    if (_database != null) return;

    final database = await Database.openAsync(
      databaseName,
      DatabaseConfiguration(directory: directory),
    );
    try {
      for (final name in ['clients', 'categories', 'products', 'orders']) {
        await database.createCollection(name);
      }
      _database = database;
    } catch (_) {
      await database.close();
      rethrow;
    }
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
