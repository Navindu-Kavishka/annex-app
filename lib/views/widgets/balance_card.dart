import 'package:material_ui/material_ui.dart';

import '../../core/balance_calculator.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../models/member.dart';

// show house balances and payments
class BalanceCard extends StatelessWidget {
  // constructor
  const BalanceCard({
    super.key,
    required this.balances,
    required this.members,
    required this.currentUserId,
    this.compact = false,
  });

  // card data
  final Balances balances;
  final List<Member> members;
  final String currentUserId;

  // compact dashboard version
  final bool compact;

  // first name of member
  String _nameOf(String userId) {
    if (userId == currentUserId) return 'You';
    for (final Member member in members) {
      if (member.userId == userId) {
        final List<String> parts = member.displayName.split(' ');
        return parts.isEmpty ? member.displayName : parts.first;
      }
    }
    return 'Someone';
  }

  // build the card
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AnnexColors annex = AnnexColors.of(context);
    final int net = balances.netOf(currentUserId);

    // pick colour from balance sign
    final Color surface;
    final Color onSurface;
    final IconData icon;
    final String headline;
    // pick colours from balance sign
    if (net > 0) {
      surface = annex.owedContainer;
      onSurface = annex.onOwedContainer;
      icon = Icons.savings_outlined;
      headline = 'You are owed ${Money.format(net)}';
    } else if (net < 0) {
      surface = annex.oweContainer;
      onSurface = annex.onOweContainer;
      icon = Icons.money_off_outlined;
      headline = 'You owe ${Money.format(-net)}';
    } else {
      surface = scheme.surfaceContainerHighest;
      onSurface = scheme.onSurfaceVariant;
      icon = Icons.handshake_outlined;
      headline = 'Everybody is square';
    }

    // limit transfers when compact
    final List<Transfer> transfers = compact
        ? balances.transfers.take(2).toList()
        : balances.transfers;

    // card container
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // headline row
          Row(
            children: <Widget>[
              Icon(icon, color: onSurface),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  headline,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          // member net chips
          if (!compact && members.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final Member member in members)
                  _NetChip(
                    label: _nameOf(member.userId),
                    cents: balances.netOf(member.userId),
                    bold: member.userId == currentUserId,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          // no payments message
          if (transfers.isEmpty)
            Text(
              'No payments needed.',
              style: theme.textTheme.bodyMedium?.copyWith(color: onSurface),
            )
          else
            // list of transfers
            for (final Transfer transfer in transfers)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.arrow_forward, size: 16, color: onSurface),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        // "You pay", "Kasun pays"
                        '${_nameOf(transfer.fromUserId)} '
                        '${transfer.fromUserId == currentUserId ? 'pay' : 'pays'} '
                        '${_nameOf(transfer.toUserId)}',
                        style: theme.textTheme.bodyMedium?.copyWith(color: onSurface),
                      ),
                    ),
                    // transfer amount
                    Text(
                      Money.format(transfer.amountCents),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

// small member balance chip
class _NetChip extends StatelessWidget {
  const _NetChip({required this.label, required this.cents, required this.bold});

  // chip fields
  final String label;
  final int cents;
  final bool bold;

  // build the chip
  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AnnexColors annex = AnnexColors.of(context);
    // colour from amount sign
    final Color colour = cents > 0
        ? annex.owed
        : cents < 0
            ? annex.owe
            : scheme.onSurfaceVariant;
    // chip container
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // member name
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          const SizedBox(width: 6),
          // member amount
          Text(
            Money.format(cents),
            style: TextStyle(fontSize: 12, color: colour, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
