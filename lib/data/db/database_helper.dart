import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'migrations/migration_v1.dart';
import 'seed/seed_data.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _dbName = 'saqyak_lidarak.db';
  static const int _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await MigrationV1.createSchema(db);
        await SeedData.seed(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // ترقيات مستقبلية v2, v3 ...
      },
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}