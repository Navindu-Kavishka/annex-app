import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

// local database and schema version
class AppDatabase {
  AppDatabase(this.db);

  final Database db;

  // schema version and file name
  // bump schema version
  static const int schemaVersion = 7;
  static const String fileName = 'annex.db';

  // open database file
  static Future<AppDatabase> open({String? path}) async {
    final String dbPath = path ?? p.join(await getDatabasesPath(), fileName);
    final Database database = await openDatabase(
      dbPath,
      version: schemaVersion,
      onCreate: createSchema,
      // run upgrades on old databases
      onUpgrade: upgradeSchema,
    );
    return AppDatabase(database);
  }

  // close database
  Future<void> close() => db.close();

  // create version 1 then upgrade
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
    await upgradeSchema(db, 1, version);
  }

  // upgrade schema per version
  static Future<void> upgradeSchema(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // version 2 shopping fields
      await db.execute("ALTER TABLE shopping_items ADD COLUMN quantity TEXT NOT NULL DEFAULT ''");
      await db.execute("ALTER TABLE shopping_items ADD COLUMN note TEXT NOT NULL DEFAULT ''");
      await db.execute("ALTER TABLE shopping_items ADD COLUMN added_by TEXT NOT NULL DEFAULT ''");
      await db.execute('ALTER TABLE shopping_items ADD COLUMN bought INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE shopping_items ADD COLUMN bought_by TEXT');
      await db.execute(
        'CREATE INDEX idx_shopping_house ON shopping_items (house_id, deleted, updated_at)',
      );
    }
    // upgrade to version 3
    if (oldVersion < 3) {
      // add bills table
      await db.execute('''
        CREATE TABLE expenses (
          id TEXT PRIMARY KEY,
          house_id TEXT NOT NULL,
          title TEXT NOT NULL,
          category TEXT NOT NULL DEFAULT 'other',
          amount_cents INTEGER NOT NULL,
          paid_by TEXT NOT NULL,
          date TEXT NOT NULL,
          split_type TEXT NOT NULL DEFAULT 'equal',
          shares TEXT NOT NULL DEFAULT '[]',
          note TEXT NOT NULL DEFAULT '',
          created_by TEXT NOT NULL DEFAULT '',
          version INTEGER NOT NULL DEFAULT 1,
          updated_at TEXT NOT NULL,
          deleted INTEGER NOT NULL DEFAULT 0
        )
      ''');
      // index bills by house and date
      await db.execute(
        'CREATE INDEX idx_expenses_house ON expenses (house_id, deleted, date)',
      );
    }
    // upgrade to version 4
    if (oldVersion < 4) {
      // store members offline
      await db.execute('''
        CREATE TABLE members (
          id TEXT PRIMARY KEY,
          house_id TEXT NOT NULL,
          user_id TEXT NOT NULL,
          display_name TEXT NOT NULL,
          role TEXT NOT NULL DEFAULT 'member',
          active INTEGER NOT NULL DEFAULT 1,
          joined_at TEXT NOT NULL DEFAULT '',
          version INTEGER NOT NULL DEFAULT 1,
          updated_at TEXT NOT NULL,
          deleted INTEGER NOT NULL DEFAULT 0
        )
      ''');
      // index members by house
      await db.execute(
        'CREATE INDEX idx_members_house ON members (house_id, deleted)',
      );
    }
    // version 5 migration
    if (oldVersion < 5) {
      // store settlements
      await db.execute('''
        CREATE TABLE settlements (
          id TEXT PRIMARY KEY,
          house_id TEXT NOT NULL,
          from_user_id TEXT NOT NULL,
          to_user_id TEXT NOT NULL,
          amount_cents INTEGER NOT NULL,
          date TEXT NOT NULL,
          note TEXT NOT NULL DEFAULT '',
          created_by TEXT NOT NULL DEFAULT '',
          version INTEGER NOT NULL DEFAULT 1,
          updated_at TEXT NOT NULL,
          deleted INTEGER NOT NULL DEFAULT 0
        )
      ''');
      // index settlements by house
      await db.execute(
        'CREATE INDEX idx_settlements_house ON settlements (house_id, deleted)',
      );
    }
    // version 6 migration
    if (oldVersion < 6) {
      // version 6 chore wheel
      await db.execute('''
        CREATE TABLE chores (
          id TEXT PRIMARY KEY,
          house_id TEXT NOT NULL,
          title TEXT NOT NULL,
          frequency TEXT NOT NULL DEFAULT 'weekly',
          rotation TEXT NOT NULL DEFAULT '[]',
          current_index INTEGER NOT NULL DEFAULT 0,
          last_done_by TEXT,
          last_done_at TEXT,
          created_by TEXT NOT NULL DEFAULT '',
          version INTEGER NOT NULL DEFAULT 1,
          updated_at TEXT NOT NULL,
          deleted INTEGER NOT NULL DEFAULT 0
        )
      ''');
      // index chores by house
      await db.execute(
        'CREATE INDEX idx_chores_house ON chores (house_id, deleted)',
      );
      // chore logs table
      await db.execute('''
        CREATE TABLE chore_logs (
          id TEXT PRIMARY KEY,
          house_id TEXT NOT NULL,
          chore_id TEXT NOT NULL,
          done_by TEXT NOT NULL,
          done_at TEXT NOT NULL,
          version INTEGER NOT NULL DEFAULT 1,
          updated_at TEXT NOT NULL,
          deleted INTEGER NOT NULL DEFAULT 0
        )
      ''');
      // index chore logs by chore
      await db.execute(
        'CREATE INDEX idx_chore_logs_house ON chore_logs (house_id, chore_id)',
      );
    }
    // upgrade to version 7
    if (oldVersion < 7) {
      // version 7 punch list table
      await db.execute('''
        CREATE TABLE issues (
          id TEXT PRIMARY KEY,
          house_id TEXT NOT NULL,
          title TEXT NOT NULL,
          description TEXT NOT NULL DEFAULT '',
          priority TEXT NOT NULL DEFAULT 'medium',
          status TEXT NOT NULL DEFAULT 'open',
          reported_by TEXT NOT NULL DEFAULT '',
          version INTEGER NOT NULL DEFAULT 1,
          updated_at TEXT NOT NULL,
          deleted INTEGER NOT NULL DEFAULT 0
        )
      ''');
      // index issues by house
      await db.execute(
        'CREATE INDEX idx_issues_house ON issues (house_id, deleted, status)',
      );
    }
  }
}