import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../models/member.dart';
import '../../../viewmodels/auth_view_model.dart';
import '../../../viewmodels/house_view_model.dart';
import '../../../viewmodels/members_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';

// profile and house settings
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  // sign out with confirm
  Future<void> _signOut(BuildContext context) async {
    final HouseViewModel houses = context.read<HouseViewModel>();
    final AuthViewModel auth = context.read<AuthViewModel>();
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: const Text('Sign out?'),
            content: const Text(
              'Your unsent changes stay on this phone until you sign in again.',
            ),
            // cancel and sign out buttons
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

  // edit profile dialog
  Future<void> _editProfile(BuildContext context) async {
    final AuthViewModel auth = context.read<AuthViewModel>();
    final _ProfileEdit? result = await showDialog<_ProfileEdit>(
      context: context,
      builder: (BuildContext dialogContext) => _ProfileDialog(
        name: auth.user?.name ?? '',
        phone: auth.user?.phone ?? '',
      ),
    );
    if (result == null) return;
    // save profile changes
    final bool ok = await auth.updateProfile(name: result.name, phone: result.phone);
    if (!context.mounted) return;
    // show save result
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Profile saved.' : (auth.errorMessage ?? 'Could not save the profile.'),
        ),
      ),
    );
  }

  // build more screen
  @override
  Widget build(BuildContext context) {
    final AuthViewModel auth = context.watch<AuthViewModel>();
    final HouseViewModel houses = context.watch<HouseViewModel>();
    final MembersViewModel members = context.watch<MembersViewModel>();
    final SyncViewModel sync = context.watch<SyncViewModel>();
    final ThemeData theme = Theme.of(context);
    final String name = auth.user?.name ?? 'Signed in';
    final DateTime? last = sync.lastSyncAt;

    // page layout
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        children: <Widget>[
          const SizedBox(height: 8),
          // profile tile
          ListTile(
            leading: CircleAvatar(
              radius: 22,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
                style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
              ),
            ),
            title: Text(name, style: theme.textTheme.titleMedium),
            subtitle: Text(auth.user?.email ?? 'Profile could not be loaded offline'),
            trailing: IconButton(
              tooltip: 'Edit profile',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editProfile(context),
            ),
          ),
          const Divider(),
          // house details
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: Text(houses.selectedHouse?.name ?? 'No house'),
            subtitle: Text(
              houses.selectedHouse?.address.isNotEmpty ?? false
                  ? houses.selectedHouse!.address
                  : 'No address on file',
            ),
          ),
          // invite code with copy
          if (houses.selectedHouse?.inviteCode.isNotEmpty ?? false)
            ListTile(
              leading: const Icon(Icons.vpn_key_outlined),
              title: Text(houses.selectedHouse!.inviteCode),
              subtitle: const Text('Invite code — share it with a housemate'),
              trailing: IconButton(
                tooltip: 'Copy invite code',
                icon: const Icon(Icons.copy),
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: houses.selectedHouse!.inviteCode),
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Invite code copied.')),
                  );
                },
              ),
            ),
          // landlord details
          if (houses.selectedHouse?.landlordName.isNotEmpty ?? false)
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(houses.selectedHouse!.landlordName),
              subtitle: Text(
                houses.selectedHouse!.landlordPhone.isEmpty
                    ? 'Landlord'
                    : 'Landlord · ${houses.selectedHouse!.landlordPhone}',
              ),
            ),
          const Divider(),
          // housemates heading
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              'Housemates (${members.members.length})',
              style: theme.textTheme.titleSmall,
            ),
          ),
          // list of housemates
          for (final Member member in members.members)
            ListTile(
              dense: true,
              leading: CircleAvatar(
                radius: 16,
                backgroundColor: theme.colorScheme.secondaryContainer,
                child: Text(
                  members.initialsOf(member.userId),
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              title: Text(member.displayName),
              subtitle: Text(member.role),
              trailing: member.userId == auth.user?.id
                  ? Chip(
                      label: const Text('You'),
                      visualDensity: VisualDensity.compact,
                      labelStyle: theme.textTheme.labelSmall,
                    )
                  : null,
            ),
          const Divider(),
          // sync now tile
          ListTile(
            leading: const Icon(Icons.sync),
            title: const Text('Sync now'),
            subtitle: Text(
              last == null
                  ? 'Never synced on this phone'
                  : 'Last sync ${TimeOfDay.fromDateTime(last.toLocal()).format(context)}',
            ),
            trailing: sync.syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            onTap: sync.syncing ? null : sync.syncNow,
          ),
          const Divider(),
          // sign out tile
          ListTile(
            leading: Icon(Icons.logout, color: theme.colorScheme.error),
            title: Text('Sign out', style: TextStyle(color: theme.colorScheme.error)),
            onTap: () => _signOut(context),
          ),
          // app footer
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

// edited profile values
class _ProfileEdit {
  const _ProfileEdit(this.name, this.phone);

  final String name;
  final String phone;
}

// profile edit dialog
class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({required this.name, required this.phone});

  final String name;
  final String phone;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

// profile dialog state
class _ProfileDialogState extends State<_ProfileDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.name);
  late final TextEditingController _phone = TextEditingController(text: widget.phone);

  // dispose text controllers
  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  // build edit dialog
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit profile'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // name field
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (String? value) {
                final String text = (value ?? '').trim();
                if (text.isEmpty) return 'Your name is needed';
                if (text.length > 60) return 'Keep it under 60 characters';
                return null;
              },
            ),
            const SizedBox(height: 12),
            // phone field
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone (optional)'),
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
        FilledButton(
          onPressed: () {
            // validate and return values
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(
              _ProfileEdit(_name.text.trim(), _phone.text.trim()),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
