import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

// local database and schema version
class AppDatabase {
  AppDatabase(this.db);

  final Database db;

  // schema version and file name
  static const int schemaVersion = 1;
  static const String fileName = 'annex.db';

  // open database file
  static Future<AppDatabase> open({String? path}) async {
    final String dbPath = path ?? p.join(await getDatabasesPath(), fileName);
    final Database database = await openDatabase(
      dbPath,
      version: schemaVersion,
      onCreate: createSchema,
    );
    return AppDatabase(database);
  }

  // close database
  Future<void> close() => db.close();

  // create every table
  static Future<void> createSchema(Database db, int version) async {
    // outbox queue table
    await db.execute('''
      CREATE TABLE outbox (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        op TEXT NOT NULL,
        payload TEXT NOT NULL,
        base_version INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        last_error TEXT
      )
    ''');
    // sync bookkeeping table
    await db.execute('''
      CREATE TABLE sync_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    // shopping items table
    await db.execute('''
      CREATE TABLE shopping_items (
        id TEXT PRIMARY KEY,
        house_id TEXT NOT NULL,
        name TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL,
        deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }
}
