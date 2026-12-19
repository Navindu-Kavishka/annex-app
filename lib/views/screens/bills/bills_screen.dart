import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/money.dart';
import '../../../core/theme.dart';
import '../../../models/expense.dart';
import '../../../viewmodels/expense_view_model.dart';
import '../../../viewmodels/members_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/sync_status_badge.dart';

// show house bills
class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

// bills screen state
class _BillsScreenState extends State<BillsScreen> {
  final TextEditingController _search = TextEditingController();

  // load members and bills
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MembersViewModel>().load();
      context.read<ExpenseViewModel>().load();
    });
  }

  // clean up controller
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // pull to refresh
  Future<void> _refresh() async {
    final ExpenseViewModel bills = context.read<ExpenseViewModel>();
    final MembersViewModel members = context.read<MembersViewModel>();
    await context.read<SyncViewModel>().syncNow();
    await members.load();
    await bills.load();
  }
  // confirm bill delete
  Future<void> _confirmDelete(ExpenseViewModel bills, Expense bill) async {
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: const Text('Delete this bill?'),
            content: Text('"${bill.title}" will be removed from the house totals.'),
            actions: <Widget>[
              // keep button
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Keep it'),
              ),
              // delete button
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
    await bills.removeBill(bill);
  }

  // build the screen
  @override
  Widget build(BuildContext context) {
    final ExpenseViewModel bills = context.watch<ExpenseViewModel>();
    final MembersViewModel members = context.watch<MembersViewModel>();
    final SyncViewModel sync = context.watch<SyncViewModel>();
    final ThemeData theme = Theme.of(context);

    // page layout
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bills'),
        actions: <Widget>[
          // balances button
          IconButton(
            tooltip: 'Balances',
            icon: const Icon(Icons.balance),
            onPressed: () => context.push('/balances'),
          ),
          // sync status badge
          const SyncStatusBadge(),
        ],
      ),
      // add bill button
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/bills/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add bill'),
      ),
      body: Column(
        children: <Widget>[
          // sync progress bar
          if (sync.syncing) const LinearProgressIndicator(minHeight: 2),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _search,
              onChanged: bills.searchFor,
              decoration: InputDecoration(
                hintText: 'Search bills',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: bills.search.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          bills.searchFor('');
                        },
                      ),
              ),
            ),
          ),
          // category filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: <Widget>[
                for (final String category in Expense.categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(_label(category)),
                      selected: bills.category == category,
                      onSelected: (_) => bills.filterByCategory(category),
                    ),
                  ),
              ],
            ),
          ),
          // month filter chips
          if (bills.months.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Every month'),
                      selected: bills.month == null,
                      onSelected: (_) => bills.filterByMonth(null),
                    ),
                  ),
                  for (final String month in bills.months)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(_monthLabel(month)),
                        selected: bills.month == month,
                        onSelected: (_) => bills.filterByMonth(month),
                      ),
                    ),
                ],
              ),
            ),
          // bills list area
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              // loading spinner
              child: bills.loading
                  ? const Center(child: CircularProgressIndicator())
                  : bills.bills.isEmpty
                      // empty list message
                      ? ListView(
                          children: <Widget>[
                            const SizedBox(height: 80),
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 48,
                              color: theme.colorScheme.outline,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No bills to show.\nChange the filters or add the first one.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ],
                        )
                      // list of bills
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
                          itemCount: bills.bills.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (BuildContext context, int index) {
                            final Expense bill = bills.bills[index];
                            // single bill row
                            return ListTile(
                              onTap: () => context.push('/bills/${bill.id}'),
                              leading: CircleAvatar(
                                backgroundColor: theme.colorScheme.secondaryContainer,
                                child: Icon(
                                  _icon(bill.category),
                                  color: theme.colorScheme.onSecondaryContainer,
                                ),
                              ),
                              title: Text(bill.title),
                              // payer, shares and date
                              subtitle: Text(
                                'Paid by ${members.nameOf(bill.paidBy)} · '
                                '${bill.shares.length} share(s) · ${_dayLabel(bill.date)}',
                              ),
                              // pending icon and amount
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  if (bills.isPending(bill.id))
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: Icon(
                                        Icons.cloud_upload_outlined,
                                        size: 18,
                                        color: theme.colorScheme.tertiary,
                                      ),
                                    ),
                                  Text(
                                    Money.format(bill.amountCents),
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  // bill actions menu
                                  PopupMenuButton<String>(
                                    tooltip: 'Bill actions',
                                    onSelected: (String action) {
                                      // open edit or confirm delete
                                      if (action == 'edit') {
                                        context.push('/bills/${bill.id}');
                                      } else {
                                        _confirmDelete(bills, bill);
                                      }
                                    },
                                    // edit and delete options
                                    itemBuilder: (BuildContext context) =>
                                        const <PopupMenuEntry<String>>[
                                      PopupMenuItem<String>(
                                        value: 'edit',
                                        child: Text('Edit'),
                                      ),
                                      PopupMenuItem<String>(
                                        value: 'delete',
                                        child: Text('Delete'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ),
          // total bar at bottom
          if (bills.bills.isNotEmpty)
            Material(
              color: theme.colorScheme.surfaceContainerHigh,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '${bills.bills.length} bill(s) shown',
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        Money.format(bills.totalCents),
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // capitalise category name
  static String _label(String category) =>
      '${category[0].toUpperCase()}${category.substring(1)}';

  // month chip label
  static String _monthLabel(String key) =>
      DateFormat('MMM yyyy').format(DateTime.parse('$key-01'));

  // day label
  static String _dayLabel(DateTime date) => DateFormat('d MMM').format(date.toLocal());

  // icon for each category
  static IconData _icon(String category) {
    switch (category) {
      case 'rent':
        return Icons.home_outlined;
      case 'electricity':
        return Icons.bolt_outlined;
      case 'water':
        return Icons.water_drop_outlined;
      case 'internet':
        return Icons.wifi_outlined;
      case 'gas':
        return Icons.propane_tank_outlined;
      case 'groceries':
        return Icons.local_grocery_store_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }
}