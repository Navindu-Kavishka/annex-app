import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/validators.dart';
import '../../../models/house.dart';
import '../../../viewmodels/auth_view_model.dart';
import '../../../viewmodels/house_view_model.dart';

// create or join house
class ChooseHouseScreen extends StatefulWidget {
  const ChooseHouseScreen({super.key});

  @override
  State<ChooseHouseScreen> createState() => _ChooseHouseScreenState();
}

class _ChooseHouseScreenState extends State<ChooseHouseScreen> {
  // form keys
  final GlobalKey<FormState> _createKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _joinKey = GlobalKey<FormState>();

  // text field controllers
  final TextEditingController _name = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _landlordName = TextEditingController();
  final TextEditingController _landlordPhone = TextEditingController();
  final TextEditingController _inviteCode = TextEditingController();

  // reload houses after sign in
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<HouseViewModel>().load();
    });
  }

  // clean up controllers
  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _landlordName.dispose();
    _landlordPhone.dispose();
    _inviteCode.dispose();
    super.dispose();
  }

  // create a new house
  Future<void> _createHouse() async {
    if (!(_createKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await context.read<HouseViewModel>().createHouse(
          name: _name.text,
          address: _address.text,
          landlordName: _landlordName.text,
          landlordPhone: _landlordPhone.text,
        );
  }

  // join house with code
  Future<void> _joinHouse() async {
    if (!(_joinKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await context.read<HouseViewModel>().joinHouse(_inviteCode.text);
  }

  // build the screen
  @override
  Widget build(BuildContext context) {
    final HouseViewModel houses = context.watch<HouseViewModel>();
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Annex'),
        actions: <Widget>[
          // sign out button
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthViewModel>().signOut(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: <Widget>[
          // page heading
          Text(
            'Which house is this?',
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Create your house once, then everyone else joins with the code.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          // list of my houses
          if (houses.houses.isNotEmpty) ...<Widget>[
            const SizedBox(height: 20),
            Text('Your houses', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ...houses.houses.map(
              (House house) => Card(
                child: ListTile(
                  leading: const Icon(Icons.home_outlined),
                  title: Text(house.name),
                  subtitle: Text(house.inviteCode.isEmpty ? house.id : 'Code ${house.inviteCode}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.read<HouseViewModel>().selectHouse(house),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          // create house form
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _createKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text('Create a new house', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    // house name field
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'House name'),
                      validator: Validators.houseName,
                    ),
                    const SizedBox(height: 12),
                    // address field
                    TextFormField(
                      controller: _address,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Address (optional)'),
                    ),
                    const SizedBox(height: 12),
                    // landlord details fields
                    TextFormField(
                      controller: _landlordName,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Landlord name (optional)'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _landlordPhone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Landlord phone (optional)'),
                    ),
                    const SizedBox(height: 16),
                    // create house button
                    FilledButton(
                      onPressed: houses.busy ? null : _createHouse,
                      child: houses.busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Create house'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // join house form
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _joinKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text('Join with a code', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    // invite code field
                    TextFormField(
                      controller: _inviteCode,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 6,
                      decoration: const InputDecoration(
                        labelText: 'Invite code',
                        hintText: 'A1B2C3',
                        counterText: '',
                      ),
                      validator: Validators.inviteCode,
                    ),
                    const SizedBox(height: 12),
                    // join house button
                    FilledButton.tonal(
                      onPressed: houses.busy ? null : _joinHouse,
                      child: const Text('Join house'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // show error message
          if (houses.errorMessage != null) ...<Widget>[
            const SizedBox(height: 16),
            Text(
              houses.errorMessage!,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}
