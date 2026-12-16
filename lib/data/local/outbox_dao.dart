import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

// api change types
class OutboxOp {
  const OutboxOp._();

  // operation names
  static const String create = 'create';
  static const String update = 'update';
  static const String delete = 'delete';
}

// decoded outbox row
class PendingChange {
  // constructor
  const PendingChange({
    required this.id,
    required this.entity,
    required this.entityId,
    required this.op,
    required this.payload,
    required this.baseVersion,
    required this.attempts,
    this.lastError,
  });

  // change fields
  final int id;
  final String entity; // the sqflite table name, e.g. 'shopping_items'
  final String entityId;
  final String op; // create | update | delete
  final Map<String, dynamic> payload;
  final int baseVersion; // the version the user edited
  final int attempts;
  final String? lastError;

  // build from database row
  factory PendingChange.fromRow(Map<String, Object?> row) {
    return PendingChange(
      id: row['id'] as int,
      entity: row['entity'] as String,
      entityId: row['entity_id'] as String,
      op: row['op'] as String,
      payload: Map<String, dynamic>.from(jsonDecode(row['payload'] as String) as Map),
      baseVersion: row['base_version'] as int? ?? 1,
      attempts: row['attempts'] as int? ?? 0,
      lastError: row['last_error'] as String?,
    );
  }
}

// outbox queue of pending changes
class OutboxDao {
  // constructor
  OutboxDao(this._db);

  final AppDatabase _db;

  // return outbox row id
  Future<int> append({
    required String entity,
    required String entityId,
    required String op,
    required Map<String, dynamic> payload,
    required int baseVersion,
    DatabaseExecutor? executor,
  }) async {
    // find last queued change
    final DatabaseExecutor db = executor ?? _db.db;
    final List<Map<String, Object?>> last = await db.query(
      'outbox',
      columns: <String>['id', 'op', 'attempts'],
      where: 'entity = ? AND entity_id = ?',
      whereArgs: <Object?>[entity, entityId],
      orderBy: 'id DESC',
      limit: 1,
    );

    // merge with earlier change
    if (last.isNotEmpty) {
      final int lastId = last.first['id'] as int;
      final String lastOp = last.first['op'] as String;
      // a tried create may already be on the server
      final bool createSent = (last.first['attempts'] as int) > 0;

      // merge create and edit
      if (lastOp == OutboxOp.create && !createSent && op == OutboxOp.update) {
        await db.update(
          'outbox',
          <String, Object?>{'payload': jsonEncode(payload)},
          where: 'id = ?',
          whereArgs: <Object?>[lastId],
        );
        return lastId;
      }

      // drop create then delete
      if (lastOp == OutboxOp.create && !createSent && op == OutboxOp.delete) {
        await db.delete(
          'outbox',
          where: 'entity = ? AND entity_id = ?',
          whereArgs: <Object?>[entity, entityId],
        );
        return -1;
      }

      // merge several edits
      if (lastOp == OutboxOp.update && op == OutboxOp.update) {
        await db.update(
          'outbox',
          <String, Object?>{'payload': jsonEncode(payload)},
          where: 'id = ?',
          whereArgs: <Object?>[lastId],
        );
        return lastId;
      }

      // turn edit then delete into delete
      if (lastOp == OutboxOp.update && op == OutboxOp.delete) {
        await db.update(
          'outbox',
          <String, Object?>{'op': OutboxOp.delete, 'payload': jsonEncode(payload)},
          where: 'id = ?',
          whereArgs: <Object?>[lastId],
        );
        return lastId;
      }
    }

    // add new outbox row
    return db.insert('outbox', <String, Object?>{
      'entity': entity,
      'entity_id': entityId,
      'op': op,
      'payload': jsonEncode(payload),
      'base_version': baseVersion,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'attempts': 0,
    });
  }

  // read oldest changes first
  Future<List<PendingChange>> pending({int limit = 200}) async {
    final List<Map<String, Object?>> rows = await _db.db.query(
      'outbox',
      orderBy: 'id ASC',
      limit: limit,
    );
    return rows.map(PendingChange.fromRow).toList();
  }

  // count queued changes
  Future<int> count() async {
    final List<Map<String, Object?>> rows =
        await _db.db.rawQuery('SELECT COUNT(*) AS n FROM outbox');
    return (rows.first['n'] as int?) ?? 0;
  }

  // ids with pending changes
  Future<Set<String>> queuedIds(String entity) async {
    final List<Map<String, Object?>> rows = await _db.db.query(
      'outbox',
      columns: <String>['entity_id'],
      where: 'entity = ?',
      whereArgs: <Object?>[entity],
    );
    return rows.map((Map<String, Object?> row) => row['entity_id'] as String).toSet();
  }

  // remove sent change
  Future<void> remove(int id) async {
    await _db.db.delete('outbox', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  // keep failed row for retry
  Future<void> recordFailure(int id, String error) async {
    await _db.db.rawUpdate(
      'UPDATE outbox SET attempts = attempts + 1, last_error = ? WHERE id = ?',
      <Object?>[error, id],
    );
  }

  // empty the outbox
  Future<void> clear() async {
    await _db.db.delete('outbox');
  }
}
