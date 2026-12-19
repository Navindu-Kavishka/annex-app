import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/balance_calculator.dart';
import '../../../core/money.dart';
import '../../../core/theme.dart';
import '../../../models/settlement.dart';
import '../../../viewmodels/auth_view_model.dart';
import '../../../viewmodels/balance_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/balance_card.dart';
import '../../widgets/sync_status_badge.dart';

// balances and settle up
class BalancesScreen extends StatefulWidget {
  const BalancesScreen({super.key});

  @override
  State<BalancesScreen> createState() => _BalancesScreenState();
}

// balances screen state
class _BalancesScreenState extends State<BalancesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BalanceViewModel>().load();
    });
  }

  // build the screen
  @override
  Widget build(BuildContext context) {
    final BalanceViewModel balances = context.watch<BalanceViewModel>();
    final AuthViewModel auth = context.watch<AuthViewModel>();
    final SyncViewModel sync = context.watch<SyncViewModel>();
    final ThemeData theme = Theme.of(context);
    final String message = balances.message ?? '';

    // show message once
    if (message.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        balances.dismissMessage();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      });
    }

    // page layout
    return Scaffold(
      appBar: AppBar(
        title: const Text('Balances'),
        actions: <Widget>[
          // sync now button
          IconButton(
            tooltip: 'Sync now',
            icon: const Icon(Icons.sync),
            onPressed: sync.syncing ? null : sync.syncNow,
          ),
          const SyncStatusBadge(),
        ],
      ),
      // loading spinner or list
      body: balances.loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              // pull to refresh
              onRefresh: () async {
                await sync.syncNow();
                await balances.load();
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: <Widget>[
                  // balance summary card
                  BalanceCard(
                    balances: balances.balances,
                    members: balances.members,
                    currentUserId: auth.user?.id ?? '',
                  ),
                  const SizedBox(height: 20),
                  // who pays whom heading
                  Text('Who pays whom', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'At most ${balances.members.length - 1} payments, from the biggest '
                    'debtor to the biggest creditor.',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  // empty state card
                  if (balances.balances.transfers.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Nothing to settle. Add a bill to start.'),
                      ),
                    )
                  else
                    // list of transfers
                    for (final Transfer transfer in balances.balances.transfers)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.swap_horiz),
                          title: Text(
                            '${_name(balances, transfer.fromUserId)} pays '
                            '${_name(balances, transfer.toUserId)}',
                          ),
                          subtitle: Text(Money.format(transfer.amountCents)),
                          // mark paid button
                          trailing: TextButton(
                            onPressed: () => _confirmPayment(balances, transfer),
                            child: const Text('Mark paid'),
                          ),
                        ),
                      ),
                  // recent settlements history
                  if (balances.history.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 20),
                    Text('Already paid', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    for (final Settlement settlement in balances.history.take(5))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.check_circle_outline),
                        title: Text(
                          '${_name(balances, settlement.fromUserId)} paid '
                          '${_name(balances, settlement.toUserId)}',
                        ),
                        subtitle: Text(
                          '${DateFormat('d MMM yyyy').format(settlement.date.toLocal())}'
                          '${settlement.note.isEmpty ? '' : ' · ${settlement.note}'}',
                        ),
                        trailing: Text(Money.format(settlement.amountCents)),
                      ),
                  ],
                ],
              ),
            ),
    );
  }

  // first name of member
  static String _name(BalanceViewModel balances, String userId) {
    for (final member in balances.members) {
      if (member.userId == userId) {
        final List<String> parts = member.displayName.split(' ');
        return parts.isEmpty ? member.displayName : parts.first;
      }
    }
    return 'Someone';
  }

  // confirm and record payment
  Future<void> _confirmPayment(BalanceViewModel balances, Transfer transfer) async {
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: const Text('Record this payment?'),
            content: Text(
              '${_name(balances, transfer.fromUserId)} paid '
              '${_name(balances, transfer.toUserId)} '
              '${Money.format(transfer.amountCents)}.',
            ),
            // cancel and confirm buttons
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: dialogButtonStyle,
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Record it'),
              ),
            ],
          ),
        ) ??
        false;
    // save the settlement
    if (!confirmed) return;
    await balances.settle(transfer);
  }
}
