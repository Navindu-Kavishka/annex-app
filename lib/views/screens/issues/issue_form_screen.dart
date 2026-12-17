import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../models/issue.dart';
import '../../../viewmodels/issue_view_model.dart';

// report or edit issue
class IssueFormScreen extends StatefulWidget {
  const IssueFormScreen({super.key, this.issueId});

  // issue id when editing
  final String? issueId;

  @override
  State<IssueFormScreen> createState() => _IssueFormScreenState();
}

class _IssueFormScreenState extends State<IssueFormScreen> {
  // form key and controllers
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _description = TextEditingController();
  String _priority = 'medium';
  bool _formFilled = false;
  bool _saving = false;

  // set start state
  @override
  void initState() {
    super.initState();
    // load issue form
    _formFilled = widget.issueId == null;
  }

  // clean up controllers
  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  // save the issue
  Future<void> _save(IssueViewModel issues) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final String? id = widget.issueId;
    final Issue? existing = id == null ? null : issues.byId(id);
    // new issue or edit
    if (existing == null) {
      await issues.reportIssue(
        title: _title.text,
        description: _description.text,
        priority: _priority,
      );
    } else {
      await issues.editIssue(
        existing,
        title: _title.text,
        description: _description.text,
        priority: _priority,
      );
    }
    // close the form
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  // build the form
  @override
  Widget build(BuildContext context) {
    final IssueViewModel issues = context.watch<IssueViewModel>();
    final ThemeData theme = Theme.of(context);
    final bool editing = widget.issueId != null;

    // fill form with existing issue
    if (!_formFilled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _formFilled) return;
        final Issue? existing = issues.byId(widget.issueId!);
        if (existing == null) return;
        setState(() {
          _title.text = existing.title;
          _description.text = existing.description;
          _priority = existing.priority;
          _formFilled = true;
        });
      });
    }

    // page layout
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit issue' : 'Report an issue')),
      body: !_formFilled
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  // title field
                  TextFormField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'What is wrong?',
                      hintText: 'Kitchen tap drips',
                    ),
                    // validate the title
                    validator: (String? value) {
                      final String text = (value ?? '').trim();
                      if (text.isEmpty) return 'Say what is broken';
                      if (text.length > 80) {
                        return 'Keep it under 80 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  // details field
                  TextFormField(
                    controller: _description,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Details (optional)',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // urgency label
                  Text('How urgent', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  // priority picker
                  SegmentedButton<String>(
                    segments: const <ButtonSegment<String>>[
                      ButtonSegment<String>(value: 'low', label: Text('Low')),
                      ButtonSegment<String>(
                        value: 'medium',
                        label: Text('Medium'),
                      ),
                      ButtonSegment<String>(value: 'high', label: Text('High')),
                    ],
                    selected: <String>{_priority},
                    onSelectionChanged: (Set<String> selected) {
                      setState(() => _priority = selected.first);
                    },
                  ),
                  const SizedBox(height: 24),
                  // save button
                  FilledButton(
                    key: const ValueKey<String>('issue-save'),
                    onPressed: _saving ? null : () => _save(issues),
                    child: Text(_saving ? 'Saving…' : 'Save'),
                  ),
                ],
              ),
            ),
    );
  }
}
