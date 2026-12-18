import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/money.dart';
import '../../../core/theme.dart';
import '../../../models/chore.dart';
import '../../../models/house.dart';
import '../../../viewmodels/auth_view_model.dart';
import '../../../viewmodels/balance_view_model.dart';
import '../../../viewmodels/chore_view_model.dart';
import '../../../viewmodels/expense_view_model.dart';
import '../../../viewmodels/house_view_model.dart';
import '../../../viewmodels/issue_view_model.dart';
import '../../../viewmodels/members_view_model.dart';
import '../../../viewmodels/shopping_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/balance_card.dart';
import '../../widgets/sync_status_badge.dart';

// show house dashboard
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // load all data on open
  @override
  void initState() {
    super.initState();
    // refresh dashboard cards once
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ShoppingViewModel>().load();
      context.read<ExpenseViewModel>().load();
      context.read<BalanceViewModel>().load();
      context.read<ChoreViewModel>().load();
      context.read<IssueViewModel>().load();
    });
  }

  // pull to refresh
  Future<void> _refresh() async {
    await context.read<SyncViewModel>().syncNow();
    if (!mounted) return;
    await context.read<ShoppingViewModel>().load();
    if (!mounted) return;
    await context.read<ExpenseViewModel>().load();
    if (!mounted) return;
    await context.read<BalanceViewModel>().load();
    if (!mounted) return;
    await context.read<ChoreViewModel>().load();
    if (!mounted) return;
    await context.read<IssueViewModel>().load();
  }

  // build the dashboard
  @override
  Widget build(BuildContext context) {
    final HouseViewModel houses = context.watch<HouseViewModel>();
    final SyncViewModel sync = context.watch<SyncViewModel>();
    final ShoppingViewModel shopping = context.watch<ShoppingViewModel>();
    final ExpenseViewModel bills = context.watch<ExpenseViewModel>();
    final BalanceViewModel balances = context.watch<BalanceViewModel>();
    final ChoreViewModel chores = context.watch<ChoreViewModel>();
    final IssueViewModel issues = context.watch<IssueViewModel>();
    final MembersViewModel members = context.watch<MembersViewModel>();
    final AuthViewModel auth = context.watch<AuthViewModel>();
    // current house and user
    final House? house = houses.selectedHouse;
    final ThemeData theme = Theme.of(context);
    final String myId = auth.user?.id ?? '';
    final List<Chore> myChores = chores.myTurn(myId);

    // app bar with sync badge
    return Scaffold(
      appBar: AppBar(
        title: Text(house?.name ?? 'Annex'),
        actions: const <Widget>[SyncStatusBadge()],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: <Widget>[
            // house info card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: const Text('🏠', style: TextStyle(fontSize: 20)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            house?.name ?? 'No house yet',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${members.members.length} housemate(s)'
                            '${house != null && house.address.isNotEmpty ? ' · ${house.address}' : ''}',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // dashboard custom widget
            GestureDetector(
              onTap: () => context.go('/balances'),
              child: BalanceCard(
                balances: balances.balances,
                members: balances.members,
                currentUserId: myId,
                compact: true,
              ),
            ),
            const SizedBox(height: 12),
            // my turn chores card
            if (myChores.isNotEmpty)
              Card(
                color: theme.colorScheme.tertiaryContainer,
                child: ListTile(
                  leading: Icon(
                    Icons.cleaning_services_outlined,
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                  title: Text(
                    'Your turn: ${myChores.first.title}',
                    style: TextStyle(color: theme.colorScheme.onTertiaryContainer),
                  ),
                  subtitle: Text(
                    myChores.length == 1
                        ? 'One chore has your name on it'
                        : '${myChores.length} chores have your name on them',
                    style: TextStyle(color: theme.colorScheme.onTertiaryContainer),
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                  onTap: () => context.go('/chores'),
                ),
              ),
            const SizedBox(height: 12),
            // sync status card
            Card(
              child: ListTile(
                leading: Icon(
                  sync.online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                  color: sync.online ? theme.colorScheme.primary : AnnexColors.of(context).offline,
                ),
                title: Text(sync.online ? 'Online' : 'Offline'),
                subtitle: Text(_syncSubtitle(sync)),
                trailing: sync.syncing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : TextButton(onPressed: sync.syncNow, child: const Text('Sync now')),
              ),
            ),
            const SizedBox(height: 20),
            // house section heading
            Text('This house', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            // shopping list link
            Card(
              child: ListTile(
                leading: const Icon(Icons.shopping_cart_outlined),
                title: const Text('Shopping list'),
                subtitle: Text('${shopping.itemsLeft} to buy'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/shopping'),
              ),
            ),
            // bills link
            Card(
              child: ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: const Text('Bills'),
                subtitle: Text(
                  bills.loading
                      ? 'Loading…'
                      : '${bills.all.length} bill(s) · '
                          '${Money.format(bills.totalCents)} in total',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/bills'),
              ),
            ),
            // balances link
            Card(
              child: ListTile(
                leading: const Icon(Icons.pie_chart_outline),
                title: const Text('Balances'),
                subtitle: Text(
                  balances.balances.transfers.isEmpty
                      ? 'Nobody owes anybody'
                      : '${balances.balances.transfers.length} payment(s) to clear it',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/balances'),
              ),
            ),
            // chores link
            Card(
              child: ListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: const Text('Chores'),
                subtitle: Text(
                  chores.chores.isEmpty
                      ? 'No chores yet'
                      : '${chores.chores.length} on the wheel',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/chores'),
              ),
            ),
            // issues link
            Card(
              child: ListTile(
                leading: const Icon(Icons.build_outlined),
                title: const Text('Issues'),
                subtitle: Text(
                  issues.openCount == 0
                      ? 'Nothing is broken'
                      : '${issues.openCount} still open',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/issues'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // sync status text
  String _syncSubtitle(SyncViewModel sync) {
    final DateTime? last = sync.lastSyncAt;
    if (last == null) return 'Not synced on this phone yet';
    final String time = TimeOfDay.fromDateTime(last.toLocal()).format(context);
    // pending changes text
    final String waiting = sync.pendingCount == 0
        ? 'everything is on the server'
        : '${sync.pendingCount} change(s) waiting';
    return 'Last sync $time · $waiting';
  }
}
