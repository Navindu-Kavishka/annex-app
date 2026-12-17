import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../models/chore.dart';
import '../../../models/member.dart';
import '../../../viewmodels/chore_view_model.dart';
import '../../../viewmodels/members_view_model.dart';

// create or edit chore
class ChoreFormScreen extends StatefulWidget {
  const ChoreFormScreen({super.key, this.choreId});

  final String? choreId;

  @override
  State<ChoreFormScreen> createState() => _ChoreFormScreenState();
}

// form state
class _ChoreFormScreenState extends State<ChoreFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();

  // form values
  String _frequency = 'weekly';
  final Set<String> _rotation = <String>{};
  bool _formFilled = false;
  bool _saving = false;

  // clean up controller
  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  // fill form from chore
  void _fillForm(MembersViewModel members, ChoreViewModel chores) {
    final String? id = widget.choreId;
    if (id != null) {
      final Chore? chore = chores.byId(id);
      if (chore != null) {
        _title.text = chore.title;
        _frequency = chore.frequency;
        _rotation.addAll(chore.rotation);
        _formFilled = true;
        return;
      }
    }
    // default rotation all members
    _rotation.addAll(members.members.map((Member member) => member.userId));
    _formFilled = true;
  }

  // save chore
  Future<void> _save(ChoreViewModel chores) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // require someone in rotation
    if (_rotation.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick at least one person for the rotation.')),
      );
      return;
    }
    setState(() => _saving = true);
    final String? id = widget.choreId;
    final Chore? existing = id == null ? null : chores.byId(id);
    // add or edit chore
    if (existing == null) {
      await chores.addChore(
        title: _title.text,
        frequency: _frequency,
        rotation: _rotation.toList(),
      );
    } else {
      await chores.editChore(
        existing,
        title: _title.text,
        frequency: _frequency,
        rotation: _rotation.toList(),
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  // build form screen
  @override
  Widget build(BuildContext context) {
    final ChoreViewModel chores = context.watch<ChoreViewModel>();
    final MembersViewModel members = context.watch<MembersViewModel>();
    final ThemeData theme = Theme.of(context);
    final bool editing = widget.choreId != null;

    // fill form after first frame
    if (!_formFilled && members.members.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _formFilled) return;
        setState(() => _fillForm(members, chores));
      });
    }

    // page layout
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit chore' : 'New chore')),
      body: !_formFilled
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  // chore title field
                  TextFormField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'What needs doing?',
                      hintText: 'Kitchen',
                    ),
                    validator: (String? value) {
                      final String text = (value ?? '').trim();
                      if (text.isEmpty) return 'Give the chore a name';
                      if (text.length > 80) return 'Keep it under 80 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  // frequency picker
                  Text('How often', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const <ButtonSegment<String>>[
                      ButtonSegment<String>(value: 'daily', label: Text('Daily')),
                      ButtonSegment<String>(value: 'weekly', label: Text('Weekly')),
                    ],
                    selected: <String>{_frequency},
                    onSelectionChanged: (Set<String> selected) {
                      setState(() => _frequency = selected.first);
                    },
                  ),
                  const SizedBox(height: 20),
                  // rotation section
                  Text('Whose turn', style: theme.textTheme.titleSmall),
                  Text(
                    'The wheel follows this order, then starts again at the top.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  // member checkboxes
                  for (final Member member in members.members)
                    CheckboxListTile(
                      key: ValueKey<String>('rotation-${member.userId}'),
                      value: _rotation.contains(member.userId),
                      title: Text(member.displayName),
                      onChanged: (bool? checked) {
                        setState(() {
                          if (checked ?? false) {
                            _rotation.add(member.userId);
                          } else {
                            _rotation.remove(member.userId);
                          }
                        });
                      },
                    ),
                  const SizedBox(height: 24),
                  // save button
                  FilledButton(
                    key: const ValueKey<String>('chore-save'),
                    onPressed: _saving ? null : () => _save(chores),
                    child: Text(_saving ? 'Saving…' : 'Save chore'),
                  ),
                ],
              ),
            ),
    );
  }
}
