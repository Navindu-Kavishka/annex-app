import 'package:annex/core/money.dart';
import 'package:annex/data/local/app_database.dart';
import 'package:annex/data/local/expense_dao.dart';
import 'package:annex/data/local/member_dao.dart';
import 'package:annex/data/local/outbox_dao.dart';
import 'package:annex/data/local/synced_store.dart';
import 'package:annex/data/local/synced_tables.dart';
import 'package:annex/data/repositories/auth_repository.dart';
import 'package:annex/data/repositories/expense_repository.dart';
import 'package:annex/data/repositories/house_repository.dart';
import 'package:annex/data/repositories/member_repository.dart';
import 'package:annex/models/house.dart';
import 'package:annex/models/member.dart';
import 'package:annex/models/user.dart';
import 'package:annex/viewmodels/auth_view_model.dart';
import 'package:annex/viewmodels/expense_view_model.dart';
import 'package:annex/viewmodels/house_view_model.dart';
import 'package:annex/viewmodels/members_view_model.dart';
import 'package:annex/viewmodels/sync_view_model.dart';
import 'package:annex/views/screens/bills/bill_form_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockHouseRepository extends Mock implements HouseRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockSyncViewModel extends Mock implements SyncViewModel {}

/// The form is not testable in a vacuum: it asks three ViewModels for the
/// members, the signed-in user and the bills. This harness builds the real
/// thing on an in-memory SQLite database and only fakes the network.
void main() {
  late AppDatabase database;
  late SyncedStore store;
  late HouseViewModel houses;
  late MembersViewModel members;
  late ExpenseViewModel bills;
  late AuthViewModel auth;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    registerFallbackValue(const House(id: 'h1', name: 'House'));
  });

  setUp(() async {
    database = await AppDatabase.open(path: inMemoryDatabasePath);
    store = SyncedStore(database, OutboxDao(database));

    // Members come from the server, so they are written the read-only way.
    await store.writeLocal(
      SyncedTables.members,
      Member(
        id: 'm1',
        houseId: 'h1',
        userId: 'u1',
        displayName: 'Anupa Perera',
        updatedAt: DateTime.utc(2026, 12, 1),
      ).toJson(),
    );
    await store.writeLocal(
      SyncedTables.members,
      Member(
        id: 'm2',
        houseId: 'h1',
        userId: 'u2',
        displayName: 'Bimal Silva',
        updatedAt: DateTime.utc(2026, 12, 1),
      ).toJson(),
    );

    final _MockHouseRepository houseRepository = _MockHouseRepository();
    when(() => houseRepository.myHouses()).thenAnswer(
      (_) async => <House>[const House(id: 'h1', name: 'Kandy flat')],
    );
    when(() => houseRepository.savedHouseId).thenReturn('h1');
    when(() => houseRepository.rememberHouse(any())).thenAnswer((_) async {});

    houses = HouseViewModel(houseRepository);
    await houses.load();

    members = MembersViewModel(
      repository: MemberRepository(dao: MemberDao(store)),
      houses: houses,
    );
    await members.load();

    auth = AuthViewModel(_MockAuthRepository());
    when(() => auth.user).thenReturn(
      const AppUser(id: 'u1', name: 'Anupa Perera', email: 'anupa@example.com'),
    );

    final _MockSyncViewModel sync = _MockSyncViewModel();
    when(() => sync.pendingIds(any())).thenAnswer((_) async => <String>{});
    bills = ExpenseViewModel(
      repository: ExpenseRepository(
        store: store,
        dao: ExpenseDao(store),
        currentUserId: () => 'u1',
      ),
      houses: houses,
      sync: sync,
    );
    await bills.load();
  });

  tearDown(() => database.close());

  Future<void> pumpForm(WidgetTester tester) async {
    // A phone-sized viewport would leave the share rows outside the list's
    // cache, and `enterText` cannot type into a widget that was never built.
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthViewModel>.value(value: auth),
          ChangeNotifierProvider<HouseViewModel>.value(value: houses),
          ChangeNotifierProvider<MembersViewModel>.value(value: members),
          ChangeNotifierProvider<ExpenseViewModel>.value(value: bills),
        ],
        child: const MaterialApp(home: BillFormScreen()),
      ),
    );
    // One frame to run the seeding callback, one to draw the seeded form.
    await tester.pump();
    await tester.pump();
  }

  testWidgets('TC06: shares that do not add up keep Save disabled', (tester) async {
    await pumpForm(tester);

    await tester.enterText(find.byKey(const ValueKey<String>('bill-title')), 'Gas');
    await tester.enterText(find.byKey(const ValueKey<String>('bill-total')), '1000');
    await tester.tap(find.text('Custom split'));
    await tester.pumpAndSettle();

    // Two members, so the seeded custom split is 500 + 500.
    await tester.enterText(find.byKey(const ValueKey<String>('share-u1')), '400');
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey<String>('share-u2')), '500');
    await tester.pump();

    expect(
      find.text('Shares must add up to ${Money.format(100000)}'),
      findsOneWidget,
    );
    final FilledButton save = tester.widget<FilledButton>(
      find.byKey(const ValueKey<String>('bill-save')),
    );
    expect(save.onPressed, isNull);

    // Fix the number and the button comes back: the test proves the rule
    // rather than just the disabled state.
    await tester.enterText(find.byKey(const ValueKey<String>('share-u1')), '500');
    await tester.pump();
    expect(find.textContaining('Shares must add up'), findsNothing);
    final FilledButton fixed = tester.widget<FilledButton>(
      find.byKey(const ValueKey<String>('bill-save')),
    );
    expect(fixed.onPressed, isNotNull);
  });
}
