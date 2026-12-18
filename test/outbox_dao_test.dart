import 'package:annex/data/local/app_database.dart';
import 'package:annex/data/local/outbox_dao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// outbox dao tests
void main() {
  late AppDatabase database;
  late OutboxDao outbox;

  // use ffi sqlite for tests
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  // fresh in-memory database
  setUp(() async {
    database = await AppDatabase.open(path: inMemoryDatabasePath);
    outbox = OutboxDao(database);
  });

  // close database after each test
  tearDown(() => database.close());

  // queue a new change
  test('a new change is queued with zero attempts', () async {
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.create,
      payload: <String, dynamic>{'id': 'i1', 'name': 'Rice'},
      baseVersion: 1,
    );

    // check queued row
    final List<PendingChange> pending = await outbox.pending();
    expect(pending, hasLength(1));
    expect(pending.single.op, OutboxOp.create);
    expect(pending.single.attempts, 0);
    expect(pending.single.payload['name'], 'Rice');
    expect(await outbox.count(), 1);
  });

  // merge create and edit
  test('create then edit becomes one create with the newest fields', () async {
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.create,
      payload: <String, dynamic>{'id': 'i1', 'name': 'Rice'},
      baseVersion: 1,
    );
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.update,
      payload: <String, dynamic>{'id': 'i1', 'name': 'Rice 5kg'},
      baseVersion: 1,
    );

    // check merged create
    final List<PendingChange> pending = await outbox.pending();
    expect(pending, hasLength(1));
    expect(pending.single.op, OutboxOp.create);
    expect(pending.single.payload['name'], 'Rice 5kg');
  });

  // create then delete cancels out
  test('create then delete sends nothing at all', () async {
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.create,
      payload: <String, dynamic>{'id': 'i1'},
      baseVersion: 1,
    );
    final int result = await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.delete,
      payload: <String, dynamic>{'id': 'i1'},
      baseVersion: 1,
    );

    // check outbox is empty
    expect(result, -1);
    expect(await outbox.count(), 0);
  });

  // tried create keeps later edit apart
  test('an edit after a tried create is queued on its own', () async {
    final int createId = await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.create,
      payload: <String, dynamic>{'id': 'i1', 'name': 'Rice', 'bought': false},
      baseVersion: 1,
    );
    // first send timed out
    await outbox.recordFailure(createId, 'No connection');
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.update,
      payload: <String, dynamic>{'id': 'i1', 'name': 'Rice', 'bought': true},
      baseVersion: 1,
    );

    // check create then update
    final List<PendingChange> pending = await outbox.pending();
    expect(pending.map((PendingChange c) => c.op),
        <String>[OutboxOp.create, OutboxOp.update]);
    expect(pending.first.payload['bought'], false);
    expect(pending.last.payload['bought'], true);
  });

  // keep first base version
  test('two edits keep the first base version', () async {
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.update,
      payload: <String, dynamic>{'id': 'i1', 'name': 'first'},
      baseVersion: 3,
    );
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.update,
      payload: <String, dynamic>{'id': 'i1', 'name': 'second'},
      baseVersion: 9,
    );

    // check base version and name
    final List<PendingChange> pending = await outbox.pending();
    expect(pending, hasLength(1));
    expect(pending.single.baseVersion, 3);
    expect(pending.single.payload['name'], 'second');
  });

  // edit then delete
  test('edit then delete becomes a single delete', () async {
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.update,
      payload: <String, dynamic>{'id': 'i1'},
      baseVersion: 2,
    );
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.delete,
      payload: <String, dynamic>{'id': 'i1', 'deleted': true},
      baseVersion: 2,
    );

    // check single delete
    final List<PendingChange> pending = await outbox.pending();
    expect(pending, hasLength(1));
    expect(pending.single.op, OutboxOp.delete);
  });

  // oldest first order
  test('pending is oldest first, so a create is sent before its update',
      () async {
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.create,
      payload: <String, dynamic>{'id': 'i1'},
      baseVersion: 1,
    );
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i2',
      op: OutboxOp.create,
      payload: <String, dynamic>{'id': 'i2'},
      baseVersion: 1,
    );

    // check order of ids
    final List<PendingChange> pending = await outbox.pending();
    expect(pending.map((PendingChange change) => change.entityId),
        <String>['i1', 'i2']);
  });

  // record failed attempt
  test('a failure counts the attempt and keeps the row', () async {
    final int id = await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.create,
      payload: <String, dynamic>{'id': 'i1'},
      baseVersion: 1,
    );
    await outbox.recordFailure(id, 'server is asleep');

    // check attempts and error
    final PendingChange change = (await outbox.pending()).single;
    expect(change.attempts, 1);
    expect(change.lastError, 'server is asleep');
  });

  // queued ids per entity
  test('queuedIds tells the UI which rows are still waiting', () async {
    await outbox.append(
      entity: 'shopping_items',
      entityId: 'i1',
      op: OutboxOp.create,
      payload: <String, dynamic>{'id': 'i1'},
      baseVersion: 1,
    );

    // check queued ids
    expect(await outbox.queuedIds('shopping_items'), <String>{'i1'});
    expect(await outbox.queuedIds('expenses'), isEmpty);
  });
}
