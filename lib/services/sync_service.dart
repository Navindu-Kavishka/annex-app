import 'package:flutter/foundation.dart';

import '../data/local/outbox_dao.dart';
import '../data/local/synced_store.dart';
import '../data/local/synced_tables.dart';
import '../data/remote/api_client.dart';
import '../data/remote/api_exception.dart';

// kinds of sync notice
enum SyncNoticeKind { conflict, rejected, missing, failed }

// sync notice for user
class SyncNotice {
  const SyncNotice({
    required this.kind,
    required this.recordLabel,
    required this.message,
    required this.at,
  });

  // notice fields
  final SyncNoticeKind kind;

  // display name of the record
  final String recordLabel;
  final String message;
  final DateTime at;
}

// result of one sync cycle
class SyncResult {
  const SyncResult({
    this.sent = 0,
    this.pulled = 0,
    this.conflicts = 0,
    this.dropped = 0,
    this.failed = 0,
    this.error,
  });

  // result counters
  final int sent;
  final int pulled;
  final int conflicts;
  final int dropped;
  final int failed;
  final String? error;

  // clean sync check
  bool get isClean => failed == 0 && error == null;

  // debug text
  @override
  String toString() =>
      'SyncResult(sent: $sent, pulled: $pulled, conflicts: $conflicts, dropped: $dropped, failed: $failed)';
}

// sync outbox with server
class SyncService extends ChangeNotifier {
  SyncService({
    required ApiClient api,
    required OutboxDao outbox,
    required SyncedStore store,
  })  : _api = api,
        _outbox = outbox,
        _store = store;

  // dependencies
  final ApiClient _api;
  final OutboxDao _outbox;
  final SyncedStore _store;

  // last notice for the user
  SyncNotice? _lastNotice;

  SyncNotice? get lastNotice => _lastNotice;

  // send outbox oldest first
  Future<SyncResult> sendPendingChanges(String houseId) async {
    int sent = 0;
    int conflicts = 0;
    int dropped = 0;
    int failed = 0;
    String? error;

    // load pending changes
    final List<PendingChange> changes = await _outbox.pending();

    for (final PendingChange change in changes) {
      // find the synced table
      final SyncedTable? table = SyncedTables.byName(change.entity);
      if (table == null) {
        await _outbox.recordFailure(change.id, 'Unknown table ${change.entity}');
        failed++;
        continue;
      }
      final String path = '/houses/$houseId/${table.apiPath}';
      try {
        // send create request
        if (change.op == OutboxOp.create) {
          final Map<String, dynamic> saved = await _api.post(path, body: change.payload);
          await _store.upsertFromServer(table, saved);
        } else if (change.op == OutboxOp.update) {
          final Map<String, dynamic> saved =
              await _api.put('$path/${change.entityId}', body: change.payload);
          await _store.upsertFromServer(table, saved);
        } else {
          // send delete request
          await _api.delete('$path/${change.entityId}');
          await _store.markDeletedLocally(table, change.entityId);
        }
        // remove sent change
        await _outbox.remove(change.id);
        sent++;
      } on ApiException catch (problem) {
        // conflict keeps server copy
        if (problem.isConflict) {
          // server copy wins, notify user
          final Map<String, dynamic>? serverCopy = problem.server;
          if (serverCopy != null) {
            await _store.upsertFromServer(table, serverCopy);
          }
          await _outbox.remove(change.id);
          conflicts++;
          final String label = _labelOf(change.payload);
          _showNotice(
            SyncNoticeKind.conflict,
            label,
            '$label was changed by someone else, so we kept their version.',
          );
        } else if (problem.isNetworkProblem || problem.isServerProblem) {
          // keep row and count attempt
          await _outbox.recordFailure(change.id, problem.message);
          failed++;
          error = problem.message;
          break;
        } else if (problem.statusCode == 404) {
          await _outbox.remove(change.id);
          await _store.markDeletedLocally(table, change.entityId);
          dropped++;
          final String label = _labelOf(change.payload);
          _showNotice(
            SyncNoticeKind.missing,
            label,
            '$label is not on the server any more, so we removed it here.',
          );
        } else {
          // drop rejected changes
          await _outbox.remove(change.id);
          dropped++;
          _showNotice(SyncNoticeKind.rejected, _labelOf(change.payload), problem.message);
        }
      }
    }
    // return sync result
    return SyncResult(
      sent: sent,
      conflicts: conflicts,
      dropped: dropped,
      failed: failed,
      error: error,
    );
  }

  // show notice to user
  void _showNotice(SyncNoticeKind kind, String label, String message) {
    _lastNotice = SyncNotice(
      kind: kind,
      recordLabel: label,
      message: message,
      at: DateTime.now(),
    );
    notifyListeners();
  }

  // record label from payload
  String _labelOf(Map<String, dynamic> payload) {
    final Object? name = payload['name'] ?? payload['title'];
    return name is String && name.isNotEmpty ? name : 'This record';
  }
}
