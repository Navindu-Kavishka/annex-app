import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../models/issue.dart';
import '../../../viewmodels/issue_view_model.dart';
import '../../../viewmodels/members_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/sync_status_badge.dart';

// show punch list
class IssuesScreen extends StatefulWidget {
  const IssuesScreen({super.key});

  @override
  State<IssuesScreen> createState() => _IssuesScreenState();
}

class _IssuesScreenState extends State<IssuesScreen> {
  // load issues after first frame
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<IssueViewModel>().load();
    });
  }

  // status labels
  static const Map<String, String> _labels = <String, String>{
    'open': 'Open',
    'in_progress': 'In progress',
    'fixed': 'Fixed',
  };

  // icon per status
  static IconData _iconFor(String status) {
    switch (status) {
      case 'fixed':
        return Icons.task_alt;
      case 'in_progress':
        return Icons.handyman_outlined;
      default:
        return Icons.report_problem_outlined;
    }
  }

  // colour per priority
  static Color _colourFor(String priority, ColorScheme scheme) {
    switch (priority) {
      case 'high':
        return scheme.error;
      case 'low':
        return scheme.outline;
      default:
        return scheme.tertiary;
    }
  }

  // build issues screen
  @override
  Widget build(BuildContext context) {
    final IssueViewModel issues = context.watch<IssueViewModel>();
    final MembersViewModel members = context.watch<MembersViewModel>();
    final SyncViewModel sync = context.watch<SyncViewModel>();
    final ThemeData theme = Theme.of(context);
    final String message = issues.message ?? '';

    // show message as snackbar
    if (message.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        issues.dismissMessage();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Issues'),
        // sync button and badge
        actions: <Widget>[
          IconButton(
            tooltip: 'Sync now',
            icon: const Icon(Icons.sync),
            onPressed: sync.syncing ? null : sync.syncNow,
          ),
          const SyncStatusBadge(),
        ],
      ),
      // report issue button
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/issues/new'),
        icon: const Icon(Icons.add),
        label: const Text('Report'),
      ),
      body: Column(
        children: <Widget>[
          // status filter chips
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: <Widget>[
                for (final MapEntry<String, String> entry in _labels.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(entry.value),
                      selected: issues.status == entry.key,
                      onSelected: (_) => issues.filterByStatus(entry.key),
                    ),
                  ),
              ],
            ),
          ),
          // loading bar
          if (issues.loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: issues.issues.isEmpty
                // empty state text
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        issues.status.isEmpty
                            ? 'Nothing is broken. Enjoy it.'
                            : 'Nothing ${_labels[issues.status]}.',
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    // pull to refresh
                    onRefresh: () async {
                      await sync.syncNow();
                      await issues.load();
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: issues.issues.length,
                      itemBuilder: (BuildContext context, int index) {
                        final Issue issue = issues.issues[index];
                        // issue card
                        return Card(
                          child: ListTile(
                            onTap: () => context.push('/issues/${issue.id}'),
                            leading: Icon(
                              _iconFor(issue.status),
                              color: issue.isOpen
                                  ? _colourFor(issue.priority, theme.colorScheme)
                                  : theme.colorScheme.outline,
                            ),
                            title: Text(issue.title),
                            // status, priority, reporter, date
                            subtitle: Text(
                              '${_labels[issue.status]} · ${issue.priority} · '
                              '${members.shortNameOf(issue.reportedBy)}, '
                              '${DateFormat('d MMM').format((issue.updatedAt ?? DateTime.now()).toLocal())}',
                            ),
                            // issue actions menu
                            trailing: PopupMenuButton<String>(
                              tooltip: 'Issue actions',
                              onSelected: (String action) {
                                switch (action) {
                                  case 'fixed':
                                    issues.setStatus(issue, 'fixed');
                                  case 'progress':
                                    issues.setStatus(issue, 'in_progress');
                                  case 'reopen':
                                    issues.setStatus(issue, 'open');
                                  case 'edit':
                                    context.push('/issues/${issue.id}');
                                  default:
                                    issues.removeIssue(issue);
                                }
                              },
                              // menu options
                              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                                if (issue.status != 'fixed')
                                  const PopupMenuItem<String>(
                                    value: 'fixed',
                                    child: Text('Mark fixed'),
                                  ),
                                if (issue.status != 'in_progress')
                                  const PopupMenuItem<String>(
                                    value: 'progress',
                                    child: Text('In progress'),
                                  ),
                                if (issue.status != 'open')
                                  const PopupMenuItem<String>(
                                    value: 'reopen',
                                    child: Text('Reopen'),
                                  ),
                                const PopupMenuItem<String>(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                const PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Text('Delete'),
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
}
