import '../data/local/app_database.dart';
import '../data/local/chore_dao.dart';
import '../data/local/expense_dao.dart';
import '../data/local/issue_dao.dart';
import '../data/local/member_dao.dart';
import '../data/local/outbox_dao.dart';
import '../data/local/settlement_dao.dart';
import '../data/local/shopping_dao.dart';
import '../data/local/sync_meta_dao.dart';
import '../data/local/synced_store.dart';
import '../data/remote/api_client.dart';
import '../data/remote/auth_api.dart';
import '../data/remote/houses_api.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/chore_repository.dart';
import '../data/repositories/expense_repository.dart';
import '../data/repositories/house_repository.dart';
import '../data/repositories/issue_repository.dart';
import '../data/repositories/member_repository.dart';
import '../data/repositories/settlement_repository.dart';
import '../data/repositories/shopping_repository.dart';
import '../services/connectivity_watcher.dart';
import '../services/session_store.dart';
import '../services/sync_service.dart';
import '../viewmodels/auth_view_model.dart';
import '../viewmodels/balance_view_model.dart';
import '../viewmodels/chore_view_model.dart';
import '../viewmodels/expense_view_model.dart';
import '../viewmodels/house_view_model.dart';
import '../viewmodels/issue_view_model.dart';
import '../viewmodels/members_view_model.dart';
import '../viewmodels/shopping_view_model.dart';
import '../viewmodels/sync_view_model.dart';

// build app dependencies
class AppServices {
  // private constructor
  AppServices._({
    // database and sync service
    required this.database,
    required this.api,
    required this.session,
    required this.syncService,
    required this.auth,
    required this.houses,
    required this.sync,
    required this.members,
    required this.bills,
    required this.balances,
    required this.chores,
    required this.issues,
    required this.shopping,
  });

  // local database
  final AppDatabase database;
  // shared services and viewmodels
  final ApiClient api;
  final SessionStore session;
  final SyncService syncService;
  final AuthViewModel auth;
  final HouseViewModel houses;
  final SyncViewModel sync;
  final MembersViewModel members;
  final ExpenseViewModel bills;
  final BalanceViewModel balances;
  final ChoreViewModel chores;
  final IssueViewModel issues;
  // shopping list view model
  final ShoppingViewModel shopping;

  // open local storage and database
  static Future<AppServices> start() async {
    // load saved session
    final SessionStore session = SessionStore();
    await session.load();

    // api client with token
    final ApiClient api = ApiClient()..useToken(() => session.token);
    // open local database
    final AppDatabase database = await AppDatabase.open();
    final OutboxDao outbox = OutboxDao(database);
    final SyncedStore store = SyncedStore(database, outbox);
    final SyncMetaDao meta = SyncMetaDao(database);

    // build repositories
    final AuthRepository authRepository = AuthRepository(
      api: AuthApi(api),
      session: session,
    );
    final HouseRepository houseRepository = HouseRepository(
      api: HousesApi(api),
      session: session,
    );
    // member repository setup
    final MemberRepository memberRepository = MemberRepository(
      dao: MemberDao(store),
    );
    // expense repository setup
    final ExpenseRepository expenseRepository = ExpenseRepository(
      store: store,
      dao: ExpenseDao(store),
      currentUserId: () => authRepository.currentUser?.id ?? '',
    );
    // settlement repository
    final SettlementRepository settlementRepository = SettlementRepository(
      store: store,
      dao: SettlementDao(store),
      currentUserId: () => authRepository.currentUser?.id ?? '',
    );
    // chore repository setup
    final ChoreRepository choreRepository = ChoreRepository(
      store: store,
      dao: ChoreDao(store),
      currentUserId: () => authRepository.currentUser?.id ?? '',
    );
    // issue repository setup
    final IssueRepository issueRepository = IssueRepository(
      store: store,
      dao: IssueDao(store),
      currentUserId: () => authRepository.currentUser?.id ?? '',
    );
    // shopping repository setup
    final ShoppingRepository shoppingRepository = ShoppingRepository(
      store: store,
      dao: ShoppingDao(store),
      currentUserId: () => authRepository.currentUser?.id ?? '',
    );
    // sync service setup
    final SyncService syncService = SyncService(
      api: api,
      outbox: outbox,
      store: store,
      meta: meta,
    );

    // build view models
    final AuthViewModel auth = AuthViewModel(authRepository);
    final HouseViewModel houses = HouseViewModel(houseRepository);
    // sync view model
    final SyncViewModel sync = SyncViewModel(
      service: syncService,
      outbox: outbox,
      connectivity: ConnectivityWatcher(),
    );
    // members view model
    final MembersViewModel members = MembersViewModel(
      repository: memberRepository,
      houses: houses,
    );
    // bills view model
    final ExpenseViewModel bills = ExpenseViewModel(
      repository: expenseRepository,
      houses: houses,
      sync: sync,
    );
    // balances view model
    final BalanceViewModel balances = BalanceViewModel(
      expenses: expenseRepository,
      settlements: settlementRepository,
      members: memberRepository,
      houses: houses,
      sync: sync,
    );
    // chore view model
    final ChoreViewModel chores = ChoreViewModel(
      repository: choreRepository,
      houses: houses,
      sync: sync,
    );
    // issue view model
    final IssueViewModel issues = IssueViewModel(
      repository: issueRepository,
      houses: houses,
      sync: sync,
    );
    // shopping view model setup
    final ShoppingViewModel shopping = ShoppingViewModel(
      repository: shoppingRepository,
      houses: houses,
      sync: sync,
    );
    // create the viewmodels
    return AppServices._(
      // pass database
      database: database,
      api: api,
      session: session,
      // pass sync and view models
      syncService: syncService,
      auth: auth,
      houses: houses,
      sync: sync,
      members: members,
      bills: bills,
      balances: balances,
      chores: chores,
      issues: issues,
      shopping: shopping,
    );
  }

  // start network work
  Future<void> boot() async {
    // restore login and load houses
    await auth.restore();
    await houses.load();
    // follow selected house changes
    houses.addListener(_syncSelectedHouse);
    await sync.start();
    await sync.useHouse(houses.selectedHouseId);
    await members.load();
    await balances.load();
    await chores.load();
    await issues.load();
  }

  // sync the selected house
  void _syncSelectedHouse() {
    sync.useHouse(houses.selectedHouseId);
  }

  // clean up viewmodels
  void dispose() {
    // stop listening and syncing
    houses.removeListener(_syncSelectedHouse);
    sync.dispose();
    members.dispose();
    bills.dispose();
    balances.dispose();
    chores.dispose();
    issues.dispose();
    // dispose shopping view model
    shopping.dispose();
    houses.dispose();
    auth.dispose();
  }
}