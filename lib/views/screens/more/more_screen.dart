import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../viewmodels/auth_view_model.dart';
import '../../../viewmodels/house_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';

// profile, house details and logout
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  // sign out with confirmation
  Future<void> _signOut(BuildContext context) async {
    final HouseViewModel houses = context.read<HouseViewModel>();
    final AuthViewModel auth = context.read<AuthViewModel>();
    // ask user to confirm
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: const Text('Sign out?'),
            content: const Text(
              'Your unsent changes stay on this phone until you sign in again.',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ) ??
        false;
    // clear house then sign out
    if (!confirmed) return;
    await houses.forgetHouse();
    await auth.signOut();
  }

  // build more screen
  @override
  Widget build(BuildContext context) {
    final AuthViewModel auth = context.watch<AuthViewModel>();
    final HouseViewModel houses = context.watch<HouseViewModel>();
    final SyncViewModel sync = context.watch<SyncViewModel>();
    final ThemeData theme = Theme.of(context);
    final String name = auth.user?.name ?? 'Signed in';
    final DateTime? last = sync.lastSyncAt;

    // settings list
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        children: <Widget>[
          const SizedBox(height: 8),
          // profile tile
          ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
                style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
              ),
            ),
            title: Text(name, style: theme.textTheme.titleMedium),
            subtitle: Text(auth.user?.email ?? 'Profile could not be loaded offline'),
          ),
          const Divider(),
          // current house tile
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: Text(houses.selectedHouse?.name ?? 'No house'),
            subtitle: Text(
              houses.selectedHouse?.inviteCode.isNotEmpty ?? false
                  ? 'Invite code ${houses.selectedHouse!.inviteCode}'
                  : 'House details come in Phase 4',
            ),
          ),
          // sync now tile
          ListTile(
            leading: const Icon(Icons.sync),
            title: const Text('Sync now'),
            // last sync time
            subtitle: Text(
              last == null
                  ? 'Never synced on this phone'
                  : 'Last sync ${TimeOfDay.fromDateTime(last.toLocal()).format(context)}',
            ),
            // spinner while syncing
            trailing: sync.syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            // start sync on tap
            onTap: sync.syncing ? null : sync.syncNow,
          ),
          const Divider(),
          // sign out tile
          ListTile(
            leading: Icon(Icons.logout, color: theme.colorScheme.error),
            title: Text('Sign out', style: TextStyle(color: theme.colorScheme.error)),
            onTap: () => _signOut(context),
          ),
          // app footer text
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Annex · CI6330 coursework\nFlutter + Node/Express on MongoDB',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}