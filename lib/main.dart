import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/app_services.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/balance_view_model.dart';
import 'viewmodels/chore_view_model.dart';
import 'viewmodels/issue_view_model.dart';
import 'viewmodels/expense_view_model.dart';
import 'viewmodels/house_view_model.dart';
import 'viewmodels/members_view_model.dart';
import 'viewmodels/shopping_view_model.dart';
import 'viewmodels/sync_view_model.dart';
import 'views/screens/splash_screen.dart';

// start the app
// start services then run app
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppServices services = await AppServices.start();
  runApp(AnnexApp(services: services));
}

// root app widget
// root app widget
class AnnexApp extends StatefulWidget {
  const AnnexApp({super.key, required this.services});
  final AppServices services;
  @override
  State<AnnexApp> createState() => _AnnexAppState();
}
// app state with router
class _AnnexAppState extends State<AnnexApp> {
  GoRouter? _router;
  // boot on start
  @override
  void initState() {
    super.initState();
    _startApp();
  }
  // keep splash until session loads
  Future<void> _startApp() async {
    await widget.services.boot();
    if (!mounted) return;
    setState(() {
      _router = buildRouter(
        auth: widget.services.auth,
        houses: widget.services.houses,
      );
    });
  }

  // build the app
  @override
  Widget build(BuildContext context) {
      // use annex theme
    // build app with providers
    final GoRouter? router = _router;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthViewModel>.value(value: widget.services.auth),
        ChangeNotifierProvider<HouseViewModel>.value(value: widget.services.houses),
        ChangeNotifierProvider<SyncViewModel>.value(value: widget.services.sync),
        ChangeNotifierProvider<MembersViewModel>.value(value: widget.services.members),
        ChangeNotifierProvider<ExpenseViewModel>.value(value: widget.services.bills),
        ChangeNotifierProvider<BalanceViewModel>.value(value: widget.services.balances),
        ChangeNotifierProvider<ChoreViewModel>.value(value: widget.services.chores),
        ChangeNotifierProvider<IssueViewModel>.value(value: widget.services.issues),
        ChangeNotifierProvider<ShoppingViewModel>.value(value: widget.services.shopping),
      ],
      // splash until router ready
      child: router == null
          ? MaterialApp(
              title: 'Annex',
              debugShowCheckedModeBanner: false,
              theme: buildAnnexTheme(),
              darkTheme: buildAnnexDarkTheme(),
              home: const SplashScreen(),
            )
          // main app with router
          : MaterialApp.router(
              title: 'Annex',
              debugShowCheckedModeBanner: false,
              theme: buildAnnexTheme(),
              darkTheme: buildAnnexDarkTheme(),
              routerConfig: router,
            ),
    );
  }
}