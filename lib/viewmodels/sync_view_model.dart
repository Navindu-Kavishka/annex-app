import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/local/outbox_dao.dart';
import '../services/connectivity_watcher.dart';
import '../services/sync_service.dart';

// expose online and sync status
class SyncViewModel extends ChangeNotifier {
  // constructor with dependencies
  SyncViewModel({
    required SyncService service,
    required OutboxDao outbox,
    required ConnectivityWatcher connectivity,
  })  : _service = service,
        _outbox = outbox,
        _connectivity = connectivity;

  // injected services
  final SyncService _service;
  final OutboxDao _outbox;
  final ConnectivityWatcher _connectivity;

  // internal tracking state
  StreamSubscription<bool>? _subscription;
  SyncNotice? _seenNotice;
  String? _houseId;

  // sync status fields
  bool _online = true;
  bool _syncing = false;
  int _pendingCount = 0;
  DateTime? _lastSyncAt;
  int _epoch = 0;
  String? _message;
  String? _errorMessage;

  // public getters
  bool get online => _online;
  bool get syncing => _syncing;
  int get pendingCount => _pendingCount;
  DateTime? get lastSyncAt => _lastSyncAt;
  // count finished sync rounds
  int get epoch => _epoch;
  String? get message => _message;
  String? get errorMessage => _errorMessage;

  // start network watch and badge
  Future<void> start() async {
    _online = await _connectivity.isOnline();
    _subscription = _connectivity.onStatusChange.listen((bool online) {
      _online = online;
      notifyListeners();
      if (online) _syncWhenBack();
    });
    // listen to sync service
    _service.addListener(_readService);
    _lastSyncAt = await _service.lastSyncedAt();
    await refreshPendingCount();
  }

  // set house to sync
  Future<void> useHouse(String? houseId) async {
    if (_houseId == houseId) return;
    _houseId = houseId;
    if (houseId != null) await syncNow();
  }

  // retry while the network settles
  Future<void> _syncWhenBack() async {
    for (int attempt = 0; attempt < 3; attempt++) {
      await syncNow();
      if (_errorMessage == null) return;
      await Future<void>.delayed(const Duration(seconds: 3));
    }
  }

  // run sync now
  Future<void> syncNow() async {
    final String? houseId = _houseId;
    if (houseId == null) return;
    final SyncResult result = await _service.syncNow(houseId);
    _lastSyncAt = await _service.lastSyncedAt();
    // store sync error
    _errorMessage = result.error;
    _online = result.error == null;
    _epoch += 1;
    await refreshPendingCount();
  }

  // count queued changes
  Future<void> refreshPendingCount() async {
    _pendingCount = await _outbox.count();
    notifyListeners();
  }

  // count queued rows for table
  Future<Set<String>> pendingIds(String table) => _outbox.queuedIds(table);

  // clear shown message
  void dismissMessage() {
    _message = null;
    notifyListeners();
  }

  // read sync service state
  void _readService() {
    _syncing = _service.isSyncing;
    final SyncNotice? notice = _service.lastNotice;
    // pick up new notice
    if (notice != null && !identical(notice, _seenNotice)) {
      _seenNotice = notice;
      _message = notice.message;
    }
    notifyListeners();
  }

  // stop listeners on dispose
  @override
  void dispose() {
    _subscription?.cancel();
    _service.removeListener(_readService);
    super.dispose();
  }
}