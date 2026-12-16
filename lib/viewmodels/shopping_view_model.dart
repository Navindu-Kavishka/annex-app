import 'package:flutter/foundation.dart';

import '../data/local/synced_tables.dart';
import '../data/repositories/shopping_repository.dart';
import '../models/shopping_item.dart';
import 'house_view_model.dart';
import 'sync_view_model.dart';

// shopping screen state
class ShoppingViewModel extends ChangeNotifier {
  ShoppingViewModel({
    required ShoppingRepository repository,
    required HouseViewModel houses,
    required SyncViewModel sync,
  })  : _repository = repository,
        _houses = houses,
        _sync = sync {
    // reload after each sync
    _sync.addListener(_onSync);
  }

  // injected dependencies
  final ShoppingRepository _repository;
  final HouseViewModel _houses;
  final SyncViewModel _sync;
  bool _wasSyncing = false;

  // screen state
  List<ShoppingItem> _items = const <ShoppingItem>[];
  Set<String> _pendingIds = const <String>{};
  bool _loading = false;
  String? _errorMessage;

  // public getters
  List<ShoppingItem> get items => _items;
  bool get loading => _loading;
  String? get errorMessage => _errorMessage;
  int get itemsLeft => _items.where((ShoppingItem item) => !item.bought).length;

  // check if item not synced
  bool isPending(String id) => _pendingIds.contains(id);

  // load items for selected house
  Future<void> load() async {
    final String? houseId = _houses.selectedHouseId;
    if (houseId == null) {
      _items = const <ShoppingItem>[];
      notifyListeners();
      return;
    }
    _loading = _items.isEmpty;
    notifyListeners();
    // fetch items and pending ids
    _items = await _repository.itemsForHouse(houseId);
    _pendingIds = await _sync.pendingIds(SyncedTables.shoppingItems.name);
    _loading = false;
    notifyListeners();
  }

  // add new item
  Future<void> addItem(String name, {String quantity = '', String note = ''}) async {
    final String? houseId = _houses.selectedHouseId;
    if (houseId == null || name.trim().isEmpty) return;
    await _repository.addItem(
      houseId: houseId,
      name: name,
      quantity: quantity,
      note: note,
    );
    await _afterWrite();
  }

  // tick item as bought
  Future<void> toggleBought(ShoppingItem item) async {
    await _repository.toggleBought(item);
    await _afterWrite();
  }

  // edit item details
  Future<void> editItem(
    ShoppingItem item, {
    required String name,
    String quantity = '',
    String note = '',
  }) async {
    await _repository.editItem(item, name: name, quantity: quantity, note: note);
    await _afterWrite();
  }

  // delete item
  Future<void> remove(ShoppingItem item) async {
    await _repository.removeItem(item);
    await _afterWrite();
  }

  // reload list and push outbox
  Future<void> _afterWrite() async {
    await load();
    await _sync.syncNow();
  }

  // reload when a sync finishes
  void _onSync() {
    if (_wasSyncing && !_sync.syncing) load();
    _wasSyncing = _sync.syncing;
  }

  // stop listening on dispose
  @override
  void dispose() {
    _sync.removeListener(_onSync);
    super.dispose();
  }
}
