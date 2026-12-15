import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

// tab shell
class AppShell extends StatelessWidget {
  // shell constructor
  const AppShell({super.key, required this.shell});

  // navigation shell
  final StatefulNavigationShell shell;

  // build tab frame
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      // bottom navigation bar
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        // switch tab
        onDestinationSelected: (int index) => shell.goBranch(
          index,
          initialLocation: index == shell.currentIndex,
        ),
        // tab list
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          // bills tab
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Bills',
          ),
          // chores tab
          NavigationDestination(
            icon: Icon(Icons.cleaning_services_outlined),
            selectedIcon: Icon(Icons.cleaning_services),
            label: 'Chores',
          ),
          // shopping tab
          NavigationDestination(
            icon: Icon(Icons.shopping_cart_outlined),
            selectedIcon: Icon(Icons.shopping_cart),
            label: 'Shopping',
          ),
          // more tab
          NavigationDestination(
            icon: Icon(Icons.more_horiz_outlined),
            selectedIcon: Icon(Icons.more_horiz),
            label: 'More',
          ),
        ],
      ),
    );
  }
}
