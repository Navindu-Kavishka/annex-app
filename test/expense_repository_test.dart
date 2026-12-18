import 'package:annex/data/local/app_database.dart';
import 'package:annex/data/local/expense_dao.dart';
import 'package:annex/data/local/outbox_dao.dart';
import 'package:annex/data/local/synced_store.dart';
import 'package:annex/data/repositories/expense_repository.dart';
import 'package:annex/models/expense.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Bills go through the outbox like everything else, so these tests check the
/// row **and** the queued change: what the phone knows, and what it owes the
/// server.
void main() {
  late AppDatabase database;
  late OutboxDao outbox;
  late ExpenseRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await AppDatabase.open(path: inMemoryDatabasePath);
    outbox = OutboxDao(database);
    repository = ExpenseRepository(
      store: SyncedStore(database, outbox),
      dao: ExpenseDao(SyncedStore(database, outbox)),
      currentUserId: () => 'u1',
    );
  });

  tearDown(() => database.close());

  Future<Expense> addRent() {
    return repository.addBill(
      houseId: 'h1',
      title: '  Rent  ',
      category: 'rent',
      amountCents: 300000,
      paidBy: 'u1',
      date: DateTime.utc(2026, 12, 1),
      splitType: 'equal',
      shares: const <ExpenseShare>[
        ExpenseShare(userId: 'u1', amountCents: 100000),
        ExpenseShare(userId: 'u2', amountCents: 100000),
        ExpenseShare(userId: 'u3', amountCents: 100000),
      ],
    );
  }

  test('a new bill is stored locally and queued as one create', () async {
    final Expense bill = await addRent();

    final Expense? saved = await repository.findById(bill.id);
    expect(saved, isNotNull);
    expect(saved!.title, 'Rent', reason: 'the repository trims');
    expect(saved.shareTotalCents, 300000);
    expect(saved.shares, hasLength(3));

    final PendingChange queued = (await outbox.pending()).single;
    expect(queued.op, OutboxOp.create);
    expect(queued.entityId, bill.id);
    expect(queued.payload['amountCents'], 300000);
    // Shares travel as a list, not as three columns: the API expects JSON.
    expect(queued.payload['shares'], isA<List<dynamic>>());
  });

  test('TC08: deleting a bill offline marks it deleted and queues a DELETE',
      () async {
    final Expense bill = await addRent();
    await outbox.clear();

    await repository.removeBill(bill);

    expect(await repository.billsForHouse('h1'), isEmpty);
    final PendingChange queued = (await outbox.pending()).single;
    expect(queued.op, OutboxOp.delete);
    expect(queued.entityId, bill.id);
    // The row is still there, so "undo" and the next pull can both work.
    expect(await repository.findById(bill.id), isNotNull);
  });

  test('an edit keeps the version the user saw, so the server can say no',
      () async {
    final Expense bill = await addRent();
    await outbox.clear();

    await repository.editBill(bill, title: 'Rent December', amountCents: 310000);

    final PendingChange queued = (await outbox.pending()).single;
    expect(queued.op, OutboxOp.update);
    expect(queued.baseVersion, bill.version);
    expect(queued.payload['title'], 'Rent December');
  });

  test('the list only shows this house and only live rows', () async {
    await addRent();
    await repository.addBill(
      houseId: 'other-house',
      title: 'Someone else',
      category: 'food',
      amountCents: 10000,
      paidBy: 'u9',
      date: DateTime.utc(2026, 12, 2),
      splitType: 'equal',
      shares: const <ExpenseShare>[ExpenseShare(userId: 'u9', amountCents: 10000)],
    );

    final List<Expense> rent = await repository.billsForHouse('h1');
    expect(rent.single.title, 'Rent');
  });
}
