import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../models/shopping_item.dart';
import '../../../viewmodels/shopping_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/sync_status_badge.dart';

// offline-first shopping screen
class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

// shopping screen state
class _ShoppingScreenState extends State<ShoppingScreen> {
  final TextEditingController _quickAdd = TextEditingController();

  // load items after first frame
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ShoppingViewModel>().load();
    });
  }

  // clean up controller
  @override
  void dispose() {
    _quickAdd.dispose();
    super.dispose();
  }

  // quick add an item
  Future<void> _quickAddItem() async {
    final String name = _quickAdd.text.trim();
    if (name.isEmpty) return;
    _quickAdd.clear();
    await context.read<ShoppingViewModel>().addItem(name);
  }

  // pull to refresh sync
  Future<void> _refresh() async {
    await context.read<SyncViewModel>().syncNow();
    if (!mounted) return;
    await context.read<ShoppingViewModel>().load();
  }

  // open add or edit dialog
  Future<void> _openEditor({ShoppingItem? item}) async {
    final ShoppingViewModel shopping = context.read<ShoppingViewModel>();
    final _ItemDraft? draft = await showDialog<_ItemDraft>(
      context: context,
      builder: (_) => _ItemDialog(item: item),
    );
    if (draft == null) return;
    // add new or save edit
    if (item == null) {
      await shopping.addItem(draft.name, quantity: draft.quantity, note: draft.note);
    } else {
      await shopping.editItem(
        item,
        name: draft.name,
        quantity: draft.quantity,
        note: draft.note,
      );
    }
  }

  // build shopping screen
  @override
  Widget build(BuildContext context) {
    final ShoppingViewModel shopping = context.watch<ShoppingViewModel>();
    final SyncViewModel sync = context.watch<SyncViewModel>();
    final ThemeData theme = Theme.of(context);

    // page layout
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping'),
        actions: const <Widget>[SyncStatusBadge()],
      ),
      // add item button
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
      body: Column(
        children: <Widget>[
          // sync progress bar
          if (sync.syncing) const LinearProgressIndicator(minHeight: 2),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  // quick add text field
                  child: TextField(
                    controller: _quickAdd,
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.sentences,
                    onSubmitted: (_) => _quickAddItem(),
                    decoration: const InputDecoration(
                      hintText: 'Add rice, soap, gas…',
                      prefixIcon: Icon(Icons.add_shopping_cart),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // quick add button
                IconButton.filled(
                  tooltip: 'Add to the list',
                  onPressed: _quickAddItem,
                  icon: const Icon(Icons.arrow_upward),
                ),
              ],
            ),
          ),
          // shopping list area
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: shopping.loading
                  ? const Center(child: CircularProgressIndicator())
                  : shopping.items.isEmpty
                      // empty list message
                      ? ListView(
                          children: <Widget>[
                            const SizedBox(height: 80),
                            Icon(
                              Icons.shopping_basket_outlined,
                              size: 48,
                              color: theme.colorScheme.outline,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Nothing to buy yet.\nAdd the first item above — it works offline.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ],
                        )
                      // list of items
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(8, 4, 8, 96),
                          itemCount: shopping.items.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (BuildContext context, int index) {
                            final ShoppingItem item = shopping.items[index];
                            // swipe to delete
                            return Dismissible(
                              key: ValueKey<String>(item.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                color: theme.colorScheme.errorContainer,
                                child: Icon(
                                  Icons.delete_outline,
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                              onDismissed: (_) => shopping.remove(item),
                              // item row
                              child: ListTile(
                                leading: Checkbox(
                                  value: item.bought,
                                  onChanged: (_) => shopping.toggleBought(item),
                                ),
                                // item name, crossed if bought
                                title: Text(
                                  item.name,
                                  style: item.bought
                                      ? TextStyle(
                                          decoration: TextDecoration.lineThrough,
                                          color: theme.colorScheme.onSurfaceVariant,
                                        )
                                      : null,
                                ),
                                subtitle: _subtitleFor(item),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    // pending sync icon
                                    if (shopping.isPending(item.id))
                                      Tooltip(
                                        message: 'Waiting to reach the server',
                                        child: Icon(
                                          Icons.cloud_upload_outlined,
                                          size: 18,
                                          color: theme.colorScheme.tertiary,
                                        ),
                                      ),
                                    // edit button
                                    IconButton(
                                      tooltip: 'Edit',
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _openEditor(item: item),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  // build item subtitle
  Widget? _subtitleFor(ShoppingItem item) {
    final List<String> parts = <String>[
      if (item.quantity.isNotEmpty) item.quantity,
      if (item.note.isNotEmpty) item.note,
      if (item.bought) 'bought',
    ];
    if (parts.isEmpty) return null;
    return Text(parts.join(' · '));
  }
}

// item draft data
class _ItemDraft {
  const _ItemDraft({required this.name, required this.quantity, required this.note});

  final String name;
  final String quantity;
  final String note;
}

// add or edit item dialog
class _ItemDialog extends StatefulWidget {
  const _ItemDialog({this.item});

  final ShoppingItem? item;

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

// dialog state
class _ItemDialogState extends State<_ItemDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.item?.name ?? '');
  late final TextEditingController _quantity =
      TextEditingController(text: widget.item?.quantity ?? '');
  late final TextEditingController _note =
      TextEditingController(text: widget.item?.note ?? '');

  // clean up controllers
  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _note.dispose();
    super.dispose();
  }

  // validate and return draft
  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      _ItemDraft(
        name: _name.text.trim(),
        quantity: _quantity.text.trim(),
        note: _note.text.trim(),
      ),
    );
  }

  // build dialog
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? 'Add an item' : 'Edit item'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // item name field
            TextFormField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'What to buy'),
              validator: (String? value) {
                final String text = (value ?? '').trim();
                if (text.isEmpty) return 'Give the item a name';
                if (text.length > 60) return 'Keep it under 60 characters';
                return null;
              },
            ),
            const SizedBox(height: 12),
            // quantity field
            TextFormField(
              controller: _quantity,
              decoration: const InputDecoration(
                labelText: 'Quantity (optional)',
                hintText: '2 kg',
              ),
              validator: (String? value) =>
                  (value ?? '').length > 20 ? 'Keep it under 20 characters' : null,
            ),
            const SizedBox(height: 12),
            // note field
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
              maxLines: 2,
            ),
          ],
        ),
      ),
      // cancel and save buttons
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(style: dialogButtonStyle, onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
