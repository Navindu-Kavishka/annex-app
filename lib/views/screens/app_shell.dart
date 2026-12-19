import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/balance_view_model.dart';
import '../../viewmodels/chore_view_model.dart';
import '../../viewmodels/expense_view_model.dart';
import '../../viewmodels/house_view_model.dart';
import '../../viewmodels/issue_view_model.dart';
import '../../viewmodels/members_view_model.dart';
import '../../viewmodels/sync_view_model.dart';
import '../widgets/offline_banner.dart';
// build tab frame with sync notices
class AppShell extends StatefulWidget {
  // shell constructor
  const AppShell({super.key, required this.shell});

  // navigation shell
  final StatefulNavigationShell shell;

  // build tab frame
  @override
  State<AppShell> createState() => _AppShellState();
}
// app shell state
class _AppShellState extends State<AppShell> {
  SyncViewModel? _sync;
  int _epoch = 0;
  // listen to sync view model
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final SyncViewModel sync = context.read<SyncViewModel>();
    if (identical(sync, _sync)) return;
    _sync?.removeListener(_onSyncChanged);
    _sync = sync..addListener(_onSyncChanged);
  }
  // show snackbar after frame
  void _onSyncChanged() {
    final SyncViewModel? sync = _sync;
    // reload data after new sync
    if (sync != null && sync.epoch != _epoch) {
      _epoch = sync.epoch;
      WidgetsBinding.instance.addPostFrameCallback((_) => _reloadData());
    }
    final String? message = sync?.message;
    if (sync == null || message == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      sync.dismissMessage();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
      );
    });
  }
  // stop listening on dispose
  @override
  void dispose() {
    _sync?.removeListener(_onSyncChanged);
    super.dispose();
  }

  // reload lists after sync
  Future<void> _reloadData() async {
    // stop if screen is gone
    if (!mounted) return;
    final MembersViewModel members = context.read<MembersViewModel>();
    final ExpenseViewModel bills = context.read<ExpenseViewModel>();
    final ChoreViewModel chores = context.read<ChoreViewModel>();
    final IssueViewModel issues = context.read<IssueViewModel>();
    final BalanceViewModel balances = context.read<BalanceViewModel>();
    final HouseViewModel houses = context.read<HouseViewModel>();
    // offline start kept only id and name, fetch the full house now
    if (houses.selectedHouse?.inviteCode.isEmpty ?? false) await houses.load();
    // reload every list from sqlite
    await members.load();
    await bills.load();
    await chores.load();
    await issues.load();
    await balances.load();
  }

  @override
  Widget build(BuildContext context) {
    // tab navigation shell
    final StatefulNavigationShell shell = widget.shell;
    // back on another tab goes to home first, back on home leaves the app
    return PopScope(
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) shell.goBranch(0);
      },
      child: Scaffold(
        // tabs with offline strip
        body: Column(
          children: <Widget>[
            Expanded(child: shell),
            const OfflineBanner(),
          ],
        ),
        // bottom navigation bar
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          // switch tab
          onDestinationSelected: (int index) => shell.goBranch(
            index,
            initialLocation: index == shell.currentIndex,
          ),
          // tab list
          destinations: const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            // bills tab
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Bills',
            ),
            // chores tab
            NavigationDestination(
              icon: Icon(Icons.cleaning_services_outlined),
              selectedIcon: Icon(Icons.cleaning_services),
              label: 'Chores',
            ),
            // shopping tab
            NavigationDestination(
              icon: Icon(Icons.shopping_cart_outlined),
              selectedIcon: Icon(Icons.shopping_cart),
              label: 'Shopping',
            ),
            // more tab
            NavigationDestination(
              icon: Icon(Icons.more_horiz_outlined),
              selectedIcon: Icon(Icons.more_horiz),
              label: 'More',
            ),
          ],
        ),
      ),
    );
  }
}