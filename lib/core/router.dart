import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../viewmodels/auth_view_model.dart';
import '../viewmodels/house_view_model.dart';
import '../views/screens/app_shell.dart';
import '../views/screens/auth/login_screen.dart';
import '../views/screens/auth/register_screen.dart';
import '../views/screens/bills/balances_screen.dart';
import '../views/screens/bills/bill_form_screen.dart';
import '../views/screens/bills/bills_screen.dart';
import '../views/screens/chores/chore_form_screen.dart';
import '../views/screens/chores/chores_screen.dart';
import '../views/screens/home/home_screen.dart';
import '../views/screens/house/choose_house_screen.dart';
import '../views/screens/issues/issue_form_screen.dart';
import '../views/screens/issues/issues_screen.dart';
import '../views/screens/more/more_screen.dart';
import '../views/screens/shopping/shopping_screen.dart';

// app routes
GoRouter buildRouter({
  required AuthViewModel auth,
  required HouseViewModel houses,
}) {
  return GoRouter(
    // start on home screen
    initialLocation: '/home',
    refreshListenable: Listenable.merge(<Listenable>[auth, houses]),
    // redirect by login and house
    redirect: (BuildContext context, GoRouterState state) {
      final String location = state.matchedLocation;
      final bool signedIn = auth.isSignedIn;
      final bool atAuthScreen = location == '/login' || location == '/register';
      final bool onboarding = location == '/choose-house';

      // send guests to login
      if (!signedIn) return atAuthScreen ? null : '/login';
      if (!houses.hasHouse) return onboarding ? null : '/choose-house';
      if (atAuthScreen || onboarding) return '/home';
      return null;
    },
    routes: <RouteBase>[
      // auth and onboarding routes
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/choose-house', builder: (_, _) => const ChooseHouseScreen()),
      // bottom tab shell
      StatefulShellRoute.indexedStack(
        builder: (BuildContext context, GoRouterState state, StatefulNavigationShell shell) {
          return AppShell(shell: shell);
        },
        branches: <StatefulShellBranch>[
          // home tab
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
              // issues list route
              GoRoute(
                path: '/issues',
                builder: (_, _) => const IssuesScreen(),
                routes: <RouteBase>[
                  // report new issue
                  GoRoute(
                    path: 'new',
                    builder: (_, _) => const IssueFormScreen(),
                  ),
                  // edit existing issue
                  GoRoute(
                    path: ':id',
                    builder: (_, GoRouterState state) => IssueFormScreen(
                      issueId: state.pathParameters['id'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          // bills tab placeholder
          StatefulShellBranch(
            routes: <RouteBase>[
              // bills list route
              GoRoute(
                path: '/bills',
                builder: (_, _) => const BillsScreen(),
                routes: <RouteBase>[
                  // new bill form route
                  GoRoute(
                    path: 'new',
                    builder: (_, _) => const BillFormScreen(),
                  ),
                  // edit bill route
                  GoRoute(
                    path: ':id',
                    builder: (_, GoRouterState state) => BillFormScreen(
                      // pass bill id from path
                      billId: state.pathParameters['id'],
                    ),
                  ),
                ],
              ),
              GoRoute(path: '/balances', builder: (_, _) => const BalancesScreen()),
            ],
          ),
          // chores tab placeholder
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/chores',
                // chores list screen
                builder: (_, _) => const ChoresScreen(),
                routes: <RouteBase>[
                  // new chore form
                  GoRoute(
                    path: 'new',
                    builder: (_, _) => const ChoreFormScreen(),
                  ),
                  // edit chore by id
                  GoRoute(
                    path: ':id',
                    builder: (_, GoRouterState state) => ChoreFormScreen(
                      choreId: state.pathParameters['id'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          // shopping tab placeholder
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/shopping', builder: (_, _) => const ShoppingScreen()),
            ],
          ),
          // more tab
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/more', builder: (_, _) => const MoreScreen()),
            ],
          ),
        ],
      ),
    ],
  );
}