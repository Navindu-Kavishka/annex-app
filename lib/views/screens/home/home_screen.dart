import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../models/house.dart';
import '../../../viewmodels/house_view_model.dart';
import '../../../viewmodels/shopping_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/sync_status_badge.dart';

// dashboard screen
// dashboard screen
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
// dashboard state
class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ShoppingViewModel>().load();
    });
  }
  // pull to refresh
  Future<void> _refresh() async {
    await context.read<SyncViewModel>().syncNow();
    if (!mounted) return;
    await context.read<ShoppingViewModel>().load();
  }

  // build the dashboard
  @override
  Widget build(BuildContext context) {
    // get the selected house
    final HouseViewModel houses = context.watch<HouseViewModel>();
    // watch sync and shopping
    final SyncViewModel sync = context.watch<SyncViewModel>();
    final ShoppingViewModel shopping = context.watch<ShoppingViewModel>();
    final House? house = houses.selectedHouse;
    final ThemeData theme = Theme.of(context);

    // page layout
    return Scaffold(
          // house info card
                      // house icon
      // app bar with sync badge
      appBar: AppBar(
        title: Text(house?.name ?? 'Annex'),
        actions: const <Widget>[SyncStatusBadge()],
      ),
      // refreshable dashboard list
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: <Widget>[
            // house info card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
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
                            // show invite code
                              if (house != null && house.inviteCode.isNotEmpty)
                                Text('Invite code ${house.inviteCode}'),
                            ],
                          ),
                        ),
                      ],
                    ),
                    // house address
                    if (house != null && house.address.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 10),
                      Text(
                        house.address,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  // house address
                  ],
                ),
              ),
            ),
          // section heading
          // shopping list link
            const SizedBox(height: 12),
            // sync status card
            Card(
              child: ListTile(
                leading: Icon(
                  sync.online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                  color: sync.online
                      ? theme.colorScheme.primary
                      : AnnexColors.of(context).offline,
                ),
                title: Text(sync.online ? 'Online' : 'Offline'),
                subtitle: Text(_syncSubtitle(sync)),
                // spinner or sync button
                trailing: sync.syncing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : TextButton(
                        onPressed: sync.syncNow,
                        child: const Text('Sync now'),
                      ),
              ),
            ),
          // bills link
            const SizedBox(height: 20),
            // house sections
            Text('This house', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            // shopping list tile
            Card(
              child: ListTile(
                leading: const Icon(Icons.shopping_cart_outlined),
                title: const Text('Shopping list'),
                subtitle: Text('${shopping.itemsLeft} to buy'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/shopping'),
              ),
            ),
          // chores link
            // bills tile
            Card(
              child: ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: const Text('Bills'),
                subtitle: const Text('Coming in Phase 4'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/bills'),
              ),
            ),
          // issues link
            // chores tile
            Card(
              child: ListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: const Text('Chores'),
                subtitle: const Text('Coming in Phase 4'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/chores'),
              ),
            ),
            // issues tile
            Card(
              child: ListTile(
                leading: const Icon(Icons.build_outlined),
                title: const Text('Issues'),
                subtitle: const Text('Coming in Phase 4'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/more'),
              ),
            ),
          ],
        ),
      ),
    );
  }
  // sync card subtitle text
  String _syncSubtitle(SyncViewModel sync) {
    final DateTime? last = sync.lastSyncAt;
    if (last == null) return 'Not synced on this phone yet';
    final String time = TimeOfDay.fromDateTime(last.toLocal()).format(context);
    // pending changes message
    final String waiting =
        sync.pendingCount == 0 ? 'everything is on the server' : '${sync.pendingCount} change(s) waiting';
    return 'Last sync $time · $waiting';
  }
}
