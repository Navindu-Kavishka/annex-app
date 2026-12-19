import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../models/chore.dart';
import '../../../viewmodels/auth_view_model.dart';
import '../../../viewmodels/chore_view_model.dart';
import '../../../viewmodels/members_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/chore_wheel.dart';
import '../../widgets/sync_status_badge.dart';

// chores and current turns
class ChoresScreen extends StatefulWidget {
  const ChoresScreen({super.key});

  @override
  State<ChoresScreen> createState() => _ChoresScreenState();
}

// chores screen state
class _ChoresScreenState extends State<ChoresScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ChoreViewModel>().load();
    });
  }

  // build chores screen
  @override
  Widget build(BuildContext context) {
    final ChoreViewModel chores = context.watch<ChoreViewModel>();
    final MembersViewModel members = context.watch<MembersViewModel>();
    final AuthViewModel auth = context.watch<AuthViewModel>();
    final SyncViewModel sync = context.watch<SyncViewModel>();
    final ThemeData theme = Theme.of(context);
    final String message = chores.message ?? '';

    // show message as snackbar
    if (message.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        chores.dismissMessage();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      });
    }

    // chores on my turn
    final String myId = auth.user?.id ?? '';
    final List<Chore> mine = chores.myTurn(myId);

    return Scaffold(
      // app bar with sync
      appBar: AppBar(
        title: const Text('Chores'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Sync now',
            icon: const Icon(Icons.sync),
            onPressed: sync.syncing ? null : sync.syncNow,
          ),
          const SyncStatusBadge(),
        ],
      ),
      // add chore button
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/chores/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add chore'),
      ),
      // loading or chore list
      body: chores.loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                await sync.syncNow();
                await chores.load();
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: <Widget>[
                  // your turn card
                  if (mine.isNotEmpty)
                    Card(
                      color: theme.colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: <Widget>[
                            Text(
                              'Your turn',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // chore wheel
                            ChoreWheel(
                              names: members.namesOf(mine.first.rotation),
                              currentIndex: mine.first.currentIndex,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              mine.first.title,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // mark done button
                            FilledButton.icon(
                              onPressed: () => chores.markDone(mine.first),
                              icon: const Icon(Icons.check),
                              label: const Text('Mark done'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // empty state
                  if (chores.chores.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: Center(
                        child: Text('No chores yet. Add the first one.'),
                      ),
                    )
                  else ...<Widget>[
                    const SizedBox(height: 12),
                    Text('All chores', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    // all chores list
                    for (final Chore chore in chores.chores)
                      Card(
                        child: ListTile(
                          onTap: () => _showHistory(context, chores, members, chore),
                          leading: CircleAvatar(
                            backgroundColor: theme.colorScheme.secondaryContainer,
                            child: Icon(
                              chore.frequency == 'daily'
                                  ? Icons.today_outlined
                                  : Icons.date_range_outlined,
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                          ),
                          title: Text(chore.title),
                          subtitle: Text(
                            '${chore.frequency} · next: '
                            '${members.nameOf(chore.currentUserId ?? '')}',
                          ),
                          // chore actions menu
                          trailing: PopupMenuButton<String>(
                            tooltip: 'Chore actions',
                            onSelected: (String action) {
                              if (action == 'edit') {
                                context.push('/chores/${chore.id}');
                              } else if (action == 'delete') {
                                _confirmDelete(chores, chore);
                              } else {
                                _showHistory(context, chores, members, chore);
                              }
                            },
                            itemBuilder: (BuildContext context) =>
                                const <PopupMenuEntry<String>>[
                              PopupMenuItem<String>(value: 'edit', child: Text('Edit')),
                              PopupMenuItem<String>(
                                value: 'history',
                                child: Text('History'),
                              ),
                              PopupMenuItem<String>(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
    );
  }

  // confirm and delete chore
  Future<void> _confirmDelete(ChoreViewModel chores, Chore chore) async {
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: const Text('Delete this chore?'),
            content: Text('"${chore.title}" will leave the wheel for everybody.'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Keep it'),
              ),
              FilledButton(
                style: dialogButtonStyle,
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    // stop if cancelled
    if (!confirmed) return;
    await chores.removeChore(chore);
  }

  // show history bottom sheet
  Future<void> _showHistory(
    BuildContext context,
    ChoreViewModel chores,
    MembersViewModel members,
    Chore chore,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        final List<ChoreLog> logs = chores.logsOf(chore.id);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(chore.title, style: Theme.of(sheetContext).textTheme.titleLarge),
                const SizedBox(height: 12),
                // history entries
                if (logs.isEmpty)
                  const Text('Nobody has marked this done yet.')
                else
                  for (final ChoreLog log in logs.take(10))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.check_circle_outline),
                      title: Text(members.nameOf(log.doneBy)),
                      subtitle: Text(
                        DateFormat('EEE d MMM, HH:mm').format(log.doneAt.toLocal()),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}
