import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

// sync key/value store
class SyncMetaDao {
  SyncMetaDao(this._db);

  final AppDatabase _db;

  // read value by key
  Future<String?> read(String key) async {
    final List<Map<String, Object?>> rows = await _db.db.query(
      'sync_meta',
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    // return value or null
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  // save or replace value
  Future<void> write(String key, String value) async {
    await _db.db.insert(
      'sync_meta',
      <String, Object?>{'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // read stored date
  Future<DateTime?> readDate(String key) async {
    final String? value = await read(key);
    return value == null ? null : DateTime.tryParse(value);
  }

  // save date as utc string
  Future<void> writeDate(String key, DateTime value) =>
      write(key, value.toUtc().toIso8601String());
}
