import 'package:annex/data/local/app_database.dart';
import 'package:annex/data/local/outbox_dao.dart';
import 'package:annex/data/local/shopping_dao.dart';
import 'package:annex/data/local/synced_store.dart';
import 'package:annex/data/local/synced_tables.dart';
import 'package:annex/data/repositories/shopping_repository.dart';
import 'package:annex/models/shopping_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  // shared test objects
  late AppDatabase database;
  late OutboxDao outbox;
  late SyncedStore store;
  late ShoppingRepository repository;

  // use ffi sqlite for tests
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  // fresh in-memory database per test
  setUp(() async {
    database = await AppDatabase.open(path: inMemoryDatabasePath);
    outbox = OutboxDao(database);
    store = SyncedStore(database, outbox);
    repository = ShoppingRepository(
      store: store,
      dao: ShoppingDao(store),
      currentUserId: () => 'u1',
    );
  });

  // close database after each test
  tearDown(() => database.close());

  // add item test
  test('adding an item writes it locally and queues one create', () async {
    final ShoppingItem item = await repository.addItem(
      houseId: 'h1',
      name: '  Rice  ',
      quantity: '5 kg',
    );

    // check saved item
    final List<ShoppingItem> saved = await repository.itemsForHouse('h1');
    expect(saved, hasLength(1));
    expect(saved.single.name, 'Rice');
    expect(saved.single.addedBy, 'u1');
    expect(saved.single.id, isNotEmpty);

    // check queued create
    final PendingChange queued = (await outbox.pending()).single;
    expect(queued.op, OutboxOp.create);
    expect(queued.entityId, item.id);
    expect(queued.payload['name'], 'Rice');
    expect(queued.payload['houseId'], 'h1');
  });

  // toggle bought test
  test('ticking an item updates the same queued create', () async {
    final ShoppingItem item = await repository.addItem(houseId: 'h1', name: 'Rice');
    await repository.toggleBought(item);

    final ShoppingItem saved = (await repository.itemsForHouse('h1')).single;
    expect(saved.bought, isTrue);
    expect(saved.boughtBy, 'u1');

    // check create was updated
    final PendingChange queued = (await outbox.pending()).single;
    expect(queued.op, OutboxOp.create);
    expect(queued.payload['bought'], isTrue);
  });

  // soft delete test
  test('deleting a synced item is a soft delete plus a queued delete', () async {
    await store.upsertFromServer(SyncedTables.shoppingItems, <String, dynamic>{
      'id': 'i9',
      'houseId': 'h1',
      'name': 'Soap',
      'version': 2,
      'updatedAt': '2026-12-06T10:00:00.000Z',
      'deleted': false,
    });
    final ShoppingItem item = ShoppingItem.fromRow(
      (await store.find(SyncedTables.shoppingItems, 'i9'))!,
    );

    // remove the item
    await repository.removeItem(item);

    expect(await repository.itemsForHouse('h1'), isEmpty);
    final Map<String, Object?>? row = await store.find(SyncedTables.shoppingItems, 'i9');
    expect(row?['deleted'], 1);

    // check queued delete
    final PendingChange queued = (await outbox.pending()).single;
    expect(queued.op, OutboxOp.delete);
    expect(queued.baseVersion, 2);
  });

  // list order test
  test('the list is newest first and hides deleted rows', () async {
    await store.upsertFromServer(SyncedTables.shoppingItems, <String, dynamic>{
      'id': 'old',
      'houseId': 'h1',
      'name': 'Old',
      'version': 1,
      'updatedAt': '2026-12-06T08:00:00.000Z',
    });
    await store.upsertFromServer(SyncedTables.shoppingItems, <String, dynamic>{
      'id': 'new',
      'houseId': 'h1',
      'name': 'New',
      'version': 1,
      'updatedAt': '2026-12-06T09:00:00.000Z',
    });
    await store.upsertFromServer(SyncedTables.shoppingItems, <String, dynamic>{
      'id': 'gone',
      'houseId': 'h1',
      'name': 'Gone',
      'version': 2,
      'updatedAt': '2026-12-06T10:00:00.000Z',
      'deleted': true,
    });

    // check newest first order
    final List<ShoppingItem> items = await repository.itemsForHouse('h1');
    expect(items.map((ShoppingItem item) => item.name), <String>['New', 'Old']);
  });
}
