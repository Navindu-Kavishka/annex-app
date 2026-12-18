import 'package:annex/data/local/app_database.dart';
import 'package:annex/data/local/outbox_dao.dart';
import 'package:annex/data/local/shopping_dao.dart';
import 'package:annex/data/local/sync_meta_dao.dart';
import 'package:annex/data/local/synced_store.dart';
import 'package:annex/data/local/synced_tables.dart';
import 'package:annex/data/remote/api_client.dart';
import 'package:annex/data/remote/api_exception.dart';
import 'package:annex/data/repositories/shopping_repository.dart';
import 'package:annex/models/shopping_item.dart';
import 'package:annex/services/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// fake api client
class MockApiClient extends Mock implements ApiClient {}

void main() {
  // shared test objects
  late AppDatabase database;
  late OutboxDao outbox;
  late SyncedStore store;
  late SyncMetaDao meta;
  late MockApiClient api;
  late ShoppingRepository repository;
  late SyncService sync;

  // use ffi sqlite for tests
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  // fresh database before each test
  setUp(() async {
    database = await AppDatabase.open(path: inMemoryDatabasePath);
    outbox = OutboxDao(database);
    store = SyncedStore(database, outbox);
    meta = SyncMetaDao(database);
    api = MockApiClient();
    // shopping repository with user u1
    repository = ShoppingRepository(
      store: store,
      dao: ShoppingDao(store),
      currentUserId: () => 'u1',
    );
    sync = SyncService(api: api, outbox: outbox, store: store, meta: meta);
  });

  // close database after each test
  tearDown(() => database.close());

  // mark row as known to server
  Future<ShoppingItem> existingItem({int version = 3}) async {
    await store.upsertFromServer(SyncedTables.shoppingItems, <String, dynamic>{
      'id': 'i1',
      'houseId': 'h1',
      'name': 'Rice',
      'quantity': '',
      'note': '',
      'addedBy': 'u2',
      'bought': false,
      'version': version,
      'updatedAt': '2026-12-06T08:00:00.000Z',
      'deleted': false,
    });
    return ShoppingItem.fromRow((await store.find(SyncedTables.shoppingItems, 'i1'))!);
  }

  // successful send test
  test('a 2xx saves the server copy and clears the queue', () async {
    final ShoppingItem item = await repository.addItem(houseId: 'h1', name: 'Rice');
    when(() => api.post('/houses/h1/shopping-items', body: any(named: 'body')))
        .thenAnswer((_) async => <String, dynamic>{
              'id': item.id,
              'houseId': 'h1',
              'name': 'Rice',
              'version': 1,
              'updatedAt': '2026-12-06T10:00:00.000Z',
              'deleted': false,
            });

    // send queued changes
    final SyncResult result = await sync.sendPendingChanges('h1');

    expect(result.sent, 1);
    expect(result.failed, 0);
    expect(await outbox.count(), 0);
    final Map<String, Object?> row =
        (await store.find(SyncedTables.shoppingItems, item.id))!;
    expect(row['version'], 1);
  });

  // version conflict test
  test('a 409 keeps the server version and reports a conflict', () async {
    final ShoppingItem item = await existingItem();
    await repository.editItem(item, name: 'Rice 5kg');
    when(() => api.put('/houses/h1/shopping-items/i1', body: any(named: 'body')))
        .thenThrow(const ApiException(
      statusCode: 409,
      code: 'version_conflict',
      message: 'Someone changed this first',
      server: <String, dynamic>{
        'id': 'i1',
        'houseId': 'h1',
        'name': 'Rice 2kg',
        'version': 4,
        'updatedAt': '2026-12-06T09:00:00.000Z',
        'deleted': false,
      },
    ));

    // send and check conflict
    final SyncResult result = await sync.sendPendingChanges('h1');

    expect(result.conflicts, 1);
    expect(await outbox.count(), 0);
    final Map<String, Object?> row =
        (await store.find(SyncedTables.shoppingItems, 'i1'))!;
    expect(row['name'], 'Rice 2kg');
    expect(row['version'], 4);
    expect(sync.lastNotice?.kind, SyncNoticeKind.conflict);
  });

  // server error test
  test('a 5xx keeps the row and counts the attempt', () async {
    final ShoppingItem item = await existingItem();
    await repository.editItem(item, name: 'Rice 5kg');
    when(() => api.put('/houses/h1/shopping-items/i1', body: any(named: 'body')))
        .thenThrow(const ApiException(
      statusCode: 503,
      code: 'server_error',
      message: 'Service unavailable',
    ));

    final SyncResult result = await sync.sendPendingChanges('h1');

    expect(result.failed, 1);
    expect(await outbox.count(), 1);
    // check attempt count
    final PendingChange queued = (await outbox.pending()).single;
    expect(queued.attempts, 1);
    final Map<String, Object?> row =
        (await store.find(SyncedTables.shoppingItems, 'i1'))!;
    expect(row['name'], 'Rice 5kg'); // keep user edit
  });

  // network timeout test
  test('a timeout is treated like a 5xx', () async {
    final ShoppingItem item = await existingItem();
    await repository.editItem(item, name: 'Rice 5kg');
    when(() => api.put('/houses/h1/shopping-items/i1', body: any(named: 'body')))
        .thenThrow(const ApiException(
      statusCode: 0,
      code: 'network_error',
      message: 'No connection.',
    ));

    final SyncResult result = await sync.sendPendingChanges('h1');

    expect(result.failed, 1);
    expect(result.error, 'No connection.');
    expect(await outbox.count(), 1);
  });

  // validation error test
  test('a 400 drops the queue row instead of retrying forever', () async {
    final ShoppingItem item = await existingItem();
    await repository.editItem(item, name: 'Rice 5kg');
    when(() => api.put('/houses/h1/shopping-items/i1', body: any(named: 'body')))
        .thenThrow(const ApiException(
      statusCode: 400,
      code: 'validation_failed',
      message: 'Name is too long',
      fields: <String, String>{'name': 'Name is too long'},
    ));

    final SyncResult result = await sync.sendPendingChanges('h1');

    expect(result.dropped, 1);
    expect(await outbox.count(), 0);
    expect(sync.lastNotice?.kind, SyncNoticeKind.rejected);
  });

  // delete already gone test
  test('a 404 on delete is a success and the row disappears locally', () async {
    final ShoppingItem item = await existingItem();
    await repository.removeItem(item);
    when(() => api.delete('/houses/h1/shopping-items/i1'))
        .thenThrow(const ApiException(
      statusCode: 404,
      code: 'not_found',
      message: 'Gone',
    ));

    final SyncResult result = await sync.sendPendingChanges('h1');

    expect(result.dropped, 1);
    expect(await outbox.count(), 0);
    // check row marked deleted
    final Map<String, Object?> row =
        (await store.find(SyncedTables.shoppingItems, 'i1'))!;
    expect(row['deleted'], 1);
    expect(await repository.itemsForHouse('h1'), isEmpty);
  });

  // pull changes test
  test('pull stores rows and remembers the server time', () async {
    when(() => api.getObject('/houses/h1/changes', query: any(named: 'query')))
        .thenAnswer((_) async => <String, dynamic>{
              'serverTime': '2026-12-06T11:00:00.000Z',
              'shoppingItems': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 'i5',
                  'houseId': 'h1',
                  'name': 'Soap',
                  'version': 2,
                  'updatedAt': '2026-12-06T10:30:00.000Z',
                  'deleted': false,
                },
              ],
            });

    // pull latest changes
    final SyncResult result = await sync.pullLatestChanges('h1');

    expect(result.pulled, 1);
    expect(await meta.read('lastSyncAt'), '2026-12-06T11:00:00.000Z');
    final List<ShoppingItem> items = await repository.itemsForHouse('h1');
    expect(items.single.name, 'Soap');
  });

  // pending change protection test
  test('pull never overwrites a row that still has a pending change', () async {
    final ShoppingItem mine = await repository.addItem(houseId: 'h1', name: 'Rice 5kg');
    when(() => api.getObject('/houses/h1/changes', query: any(named: 'query')))
        .thenAnswer((_) async => <String, dynamic>{
              'serverTime': '2026-12-06T11:00:00.000Z',
              'shoppingItems': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': mine.id,
                  'houseId': 'h1',
                  'name': 'Rice',
                  'version': 1,
                  'updatedAt': '2026-12-06T09:00:00.000Z',
                  'deleted': false,
                },
              ],
            });

    // pull and check local edit
    await sync.pullLatestChanges('h1');

    final Map<String, Object?> row =
        (await store.find(SyncedTables.shoppingItems, mine.id))!;
    expect(row['name'], 'Rice 5kg');
  });
}
