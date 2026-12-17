import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/money.dart';
import '../../../models/expense.dart';
import '../../../models/member.dart';
import '../../../viewmodels/auth_view_model.dart';
import '../../../viewmodels/expense_view_model.dart';
import '../../../viewmodels/members_view_model.dart';

// add bill form
class BillFormScreen extends StatefulWidget {
  // constructor with optional bill id
  const BillFormScreen({super.key, this.billId});
  // load bill for editing
  final String? billId;

  @override
  State<BillFormScreen> createState() => _BillFormScreenState();
}

// form state
class _BillFormScreenState extends State<BillFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();

  // create controller per member
  final Map<String, TextEditingController> _custom = <String, TextEditingController>{};

  // form values
  String _category = 'other';
  String _splitType = 'equal';
  String? _paidBy;
  DateTime _date = DateTime.now();
  Set<String> _selected = <String>{};
  bool _formFilled = false;
  bool _saving = false;

  // clean up controllers
  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _note.dispose();
    for (final TextEditingController controller in _custom.values) {
      controller.dispose();
    }
    super.dispose();
  }

  // fill form with members
  void _fillForm(MembersViewModel members, AuthViewModel auth) {
    _formFilled = true;
    _selected = members.members.map((Member member) => member.userId).toSet();
    _paidBy = auth.user?.id ?? members.members.first.userId;
  }
  // fill fields from bill
  void _fillFormFromBill(Expense bill) {
    _formFilled = true;
    // fill basic bill fields
    _title.text = bill.title;
    _amount.text = (bill.amountCents / Money.centsPerRupee).toStringAsFixed(2);
    _note.text = bill.note;
    _category = bill.category;
    _splitType = bill.splitType;
    _paidBy = bill.paidBy;
    _date = bill.date.toLocal();
    // select people in the split
    _selected = bill.shares.map((ExpenseShare share) => share.userId).toSet();
    for (final ExpenseShare share in bill.shares) {
      _custom
          .putIfAbsent(share.userId, TextEditingController.new)
          .text = (share.amountCents / Money.centsPerRupee).toStringAsFixed(2);
    }
  }

  // total in cents
  int get _totalCents => Money.parse(_amount.text) ?? 0;

  // build shares list
  List<ExpenseShare> get _shares {
    final List<String> ids = _selected.toList();
    if (_splitType == 'equal') {
      final List<int> cents = Money.splitEqually(_totalCents, ids.length);
      return <ExpenseShare>[
        for (int index = 0; index < ids.length; index++)
          ExpenseShare(userId: ids[index], amountCents: cents[index]),
      ];
    }
    return <ExpenseShare>[
      for (final String id in ids)
        ExpenseShare(
          userId: id,
          amountCents: Money.parse(_custom[id]?.text ?? '') ?? 0,
        ),
    ];
  }

  // sum of shares
  int get _sharesTotal =>
      _shares.fold(0, (int total, ExpenseShare share) => total + share.amountCents);

  // check shares add up
  bool get _sharesAddUp => _totalCents > 0 && _sharesTotal == _totalCents;

  bool get _customIsBroken => _splitType == 'custom' && !_sharesAddUp;

  // can the bill be saved
  bool get _canSave =>
      _formFilled &&
      !_saving &&
      _title.text.trim().isNotEmpty &&
      _totalCents > 0 &&
      _selected.isNotEmpty &&
      _sharesAddUp;

  // pick bill date
  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() => _date = picked);
  }

  // start custom from equal split
  void _useCustomSplit() {
    final List<String> ids = _selected.toList();
    final List<int> cents = Money.splitEqually(_totalCents, ids.length);
    for (int index = 0; index < ids.length; index++) {
      final TextEditingController controller =
          _custom.putIfAbsent(ids[index], TextEditingController.new);
      controller.text = (cents[index] / Money.centsPerRupee).toStringAsFixed(2);
    }
    setState(() => _splitType = 'custom');
  }

  // save the bill
  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ExpenseViewModel bills = context.read<ExpenseViewModel>();
    // find bill being edited
    final String? billId = widget.billId;
    final Expense? existing = billId == null ? null : bills.byId(billId);
    setState(() => _saving = true);
    // add new bill
    if (existing == null) {
      await bills.addBill(
        title: _title.text,
        category: _category,
        amountCents: _totalCents,
        paidBy: _paidBy!,
        date: _date,
        splitType: _splitType,
        shares: _shares,
        note: _note.text,
      );
    } else {
      await bills.editBill(
        existing,
        title: _title.text,
        category: _category,
        amountCents: _totalCents,
        paidBy: _paidBy!,
        date: _date,
        splitType: _splitType,
        shares: _shares,
        note: _note.text,
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  // build the form
  @override
  Widget build(BuildContext context) {
    final MembersViewModel members = context.watch<MembersViewModel>();
    final AuthViewModel auth = context.watch<AuthViewModel>();
    final ExpenseViewModel bills = context.watch<ExpenseViewModel>();
    final ThemeData theme = Theme.of(context);
    // edit or new mode
    final String? billId = widget.billId;
    final Expense? existing = billId == null ? null : bills.byId(billId);
    final bool editing = billId != null;
    final String title = editing ? 'Edit bill' : 'New bill';

    // fill form after first frame
    // fill form once
    if (!_formFilled) {
      if (editing && existing != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _formFilled) return;
          setState(() => _fillFormFromBill(existing));
        });
      } else if (!editing && members.members.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _formFilled) return;
          setState(() => _fillForm(members, auth));
        });
      }
    }

    // loading while members load
    if (!_formFilled) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        // missing bill or loading
        body: Center(
          child: existing == null && editing && !bills.loading
              ? const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('This bill is not on this phone any more.'),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      // screen title
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: <Widget>[
            // title field
            TextFormField(
              key: const ValueKey<String>('bill-title'),
              controller: _title,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'What was it for?'),
              validator: (String? value) =>
                  (value ?? '').trim().isEmpty ? 'Give the bill a title' : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            // total amount field
            TextFormField(
              key: const ValueKey<String>('bill-total'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Total',
                prefixText: 'Rs ',
                hintText: '3000',
              ),
              validator: (String? value) {
                final int? cents = Money.parse(value ?? '');
                if (cents == null || cents <= 0) return 'Enter the total amount';
                return null;
              },
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            // category dropdown
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: <DropdownMenuItem<String>>[
                for (final String category in Expense.categories)
                  DropdownMenuItem<String>(
                    value: category,
                    child: Text('${category[0].toUpperCase()}${category.substring(1)}'),
                  ),
              ],
              onChanged: (String? value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 4),
            // date picker tile
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: const Text('Date'),
              subtitle: Text(DateFormat('EEE d MMM yyyy').format(_date)),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: _pickDate,
            ),
            // paid by dropdown
            DropdownButtonFormField<String>(
              initialValue: _paidBy,
              decoration: const InputDecoration(labelText: 'Paid by'),
              items: <DropdownMenuItem<String>>[
                for (final Member member in members.members)
                  DropdownMenuItem<String>(
                    value: member.userId,
                    child: Text(
                      member.userId == auth.user?.id
                          ? '${member.displayName} (you)'
                          : member.displayName,
                    ),
                  ),
              ],
              onChanged: (String? value) {
                if (value != null) setState(() => _paidBy = value);
              },
            ),
            const SizedBox(height: 16),
            // equal or custom toggle
            SegmentedButton<String>(
              segments: const <ButtonSegment<String>>[
                ButtonSegment<String>(value: 'equal', label: Text('Split equally')),
                ButtonSegment<String>(value: 'custom', label: Text('Custom split')),
              ],
              selected: <String>{_splitType},
              onSelectionChanged: (Set<String> choice) {
                if (choice.single == 'custom') {
                  _useCustomSplit();
                } else {
                  setState(() => _splitType = 'equal');
                }
              },
            ),
            const SizedBox(height: 12),
            Text('Who shares this bill?', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            // member share rows
            for (final Member member in members.members)
              _MemberShareRow(
                member: member,
                selected: _selected.contains(member.userId),
                splitType: _splitType,
                equalShare: _equalShareFor(member.userId),
                controller: _custom[member.userId],
                onToggle: (bool selected) {
                  setState(() {
                    if (selected) {
                      _selected.add(member.userId);
                    } else {
                      _selected.remove(member.userId);
                    }
                  });
                },
                onChanged: () => setState(() {}),
              ),
            const SizedBox(height: 8),
            // shares mismatch error
            if (_customIsBroken)
              Row(
                children: <Widget>[
                  Icon(Icons.error_outline, color: theme.colorScheme.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Shares must add up to ${Money.format(_totalCents)}',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
              )
            else
              // split summary text
              Text(
                _splitType == 'equal' && _selected.isNotEmpty
                    ? '${_selected.length} people, ${Money.format(_sharesTotal)} split '
                        'equally${_sharesTotal == _totalCents ? '' : ' (rounded)'}'
                    : 'Every share is counted in rupees and cents.',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            const SizedBox(height: 12),
            // note field
            TextFormField(
              controller: _note,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
      ),
      // save bill button
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: const ValueKey<String>('bill-save'),
            onPressed: _canSave ? _save : null,
            child: Text(_saving ? 'Saving…' : 'Save bill'),
          ),
        ),
      ),
    );
  }

  // equal share for member
  String _equalShareFor(String userId) {
    final List<String> ids = _selected.toList();
    final int index = ids.indexOf(userId);
    if (index < 0) return '';
    final List<int> cents = Money.splitEqually(_totalCents, ids.length);
    return Money.format(cents[index]);
  }
}

// bill share row
class _MemberShareRow extends StatelessWidget {
  const _MemberShareRow({
    required this.member,
    required this.selected,
    required this.splitType,
    required this.equalShare,
    required this.controller,
    required this.onToggle,
    required this.onChanged,
  });

  // row fields
  final Member member;
  final bool selected;
  final String splitType;
  final String equalShare;
  final TextEditingController? controller;
  final ValueChanged<bool> onToggle;
  final VoidCallback onChanged;

  // build share row
  @override
  Widget build(BuildContext context) {
    final bool custom = splitType == 'custom';
    return Row(
      children: <Widget>[
        // share checkbox
        Checkbox(
          value: selected,
          onChanged: (bool? value) => onToggle(value ?? false),
        ),
        Expanded(child: Text(member.displayName)),
        // custom amount field
        if (custom)
          SizedBox(
            width: 120,
            child: TextField(
              key: ValueKey<String>('share-${member.userId}'),
              controller: controller,
              enabled: selected,
              textAlign: TextAlign.end,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                isDense: true,
                prefixText: 'Rs ',
                hintText: '0.00',
              ),
              onChanged: (_) => onChanged(),
            ),
          )
        else
          // equal share text
          Text(
            selected ? equalShare : '—',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}