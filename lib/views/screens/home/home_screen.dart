import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../models/house.dart';
import '../../../viewmodels/house_view_model.dart';

// dashboard screen
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // build the dashboard
  @override
  Widget build(BuildContext context) {
    // get the selected house
    final HouseViewModel houses = context.watch<HouseViewModel>();
    final House? house = houses.selectedHouse;
    final ThemeData theme = Theme.of(context);

    // page layout
    return Scaffold(
      appBar: AppBar(title: Text(house?.name ?? 'Annex')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          // house info card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      // house icon
                      CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: const Text('🏠', style: TextStyle(fontSize: 20)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              house?.name ?? 'No house yet',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            // show invite code
                            if (house != null && house.inviteCode.isNotEmpty)
                              Text('Invite code ${house.inviteCode}'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  // house address
                  if (house != null && house.address.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      house.address,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          // section heading
          Text('This house', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          // shopping list link
          Card(
            child: ListTile(
              leading: const Icon(Icons.shopping_cart_outlined),
              title: const Text('Shopping list'),
              subtitle: const Text('Coming in Phase 3'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/shopping'),
            ),
          ),
          // bills link
          Card(
            child: ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Bills'),
              subtitle: const Text('Coming in Phase 4'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/bills'),
            ),
          ),
          // chores link
          Card(
            child: ListTile(
              leading: const Icon(Icons.cleaning_services_outlined),
              title: const Text('Chores'),
              subtitle: const Text('Coming in Phase 4'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/chores'),
            ),
          ),
          // issues link
          Card(
            child: ListTile(
              leading: const Icon(Icons.build_outlined),
              title: const Text('Issues'),
              subtitle: const Text('Coming in Phase 4'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/more'),
            ),
          ),
        ],
      ),
    );
  }
}
