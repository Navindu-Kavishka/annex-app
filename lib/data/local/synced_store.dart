import 'package:sqflite/sqflite.dart';

import 'app_database.dart';
import 'outbox_dao.dart';
import 'synced_tables.dart';

// offline-first write path
class SyncedStore {
  SyncedStore(this._db, this._outbox);

  // database and outbox
  final AppDatabase _db;
  final OutboxDao _outbox;

  // list newest local rows
  Future<List<Map<String, Object?>>> rowsOf(
    SyncedTable table, {
    required String houseId,
    bool includeDeleted = false,
  }) {
    // query rows of the house
    return _db.db.query(
      table.name,
      where: includeDeleted ? 'house_id = ?' : 'house_id = ? AND deleted = 0',
      whereArgs: <Object?>[houseId],
      orderBy: 'updated_at DESC',
    );
  }

  // find one row by id
  Future<Map<String, Object?>?> find(SyncedTable table, String id) async {
    final List<Map<String, Object?>> rows = await _db.db.query(
      table.name,
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  // insert new record
  Future<void> addRecord(SyncedTable table, Map<String, Object?> row) async {
    // insert row and queue create
    await _db.db.transaction((Transaction txn) async {
      await txn.insert(table.name, row, conflictAlgorithm: ConflictAlgorithm.replace);
      await _outbox.append(
        entity: table.name,
        entityId: row['id'] as String,
        op: OutboxOp.create,
        payload: table.toJson(row),
        baseVersion: row['version'] as int? ?? 1,
        executor: txn,
      );
    });
  }

  // update existing record
  Future<void> changeRecord(SyncedTable table, Map<String, Object?> row) async {
    // update row and queue update
    await _db.db.transaction((Transaction txn) async {
      await txn.update(
        table.name,
        row,
        where: 'id = ?',
        whereArgs: <Object?>[row['id']],
      );
      await _outbox.append(
        entity: table.name,
        entityId: row['id'] as String,
        op: OutboxOp.update,
        payload: table.toJson(row),
        baseVersion: row['version'] as int? ?? 1,
        executor: txn,
      );
    });
  }

  // soft delete record
  Future<void> removeRecord(SyncedTable table, Map<String, Object?> row) async {
    // current utc time
    final String now = DateTime.now().toUtc().toIso8601String();
    await _db.db.transaction((Transaction txn) async {
      // mark row as deleted
      await txn.update(
        table.name,
        <String, Object?>{'deleted': 1, 'updated_at': now},
        where: 'id = ?',
        whereArgs: <Object?>[row['id']],
      );
      // queue delete for the server
      await _outbox.append(
        entity: table.name,
        entityId: row['id'] as String,
        op: OutboxOp.delete,
        payload: table.toJson(<String, Object?>{...row, 'deleted': 1, 'updated_at': now}),
        baseVersion: row['version'] as int? ?? 1,
        executor: txn,
      );
    });
  }

  // apply server copy
  Future<void> upsertFromServer(SyncedTable table, Map<String, dynamic> json) async {
    // replace with server copy
    await _db.db.insert(
      table.name,
      table.toRow(json),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // hide deleted record locally
  Future<void> writeLocal(SyncedTable table, Map<String, dynamic> json) =>
      upsertFromServer(table, json);

  Future<void> markDeletedLocally(SyncedTable table, String id) async {
    // hide deleted row
    await _db.db.update(
      table.name,
      <String, Object?>{'deleted': 1, 'updated_at': DateTime.now().toUtc().toIso8601String()},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }
}