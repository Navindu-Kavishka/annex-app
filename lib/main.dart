import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';

// start the app
void main() {
  runApp(const AnnexApp());
}

// root app widget
class AnnexApp extends StatelessWidget {
  const AnnexApp({super.key});

  // build the app
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Annex',
      debugShowCheckedModeBanner: false,
      // use annex theme
      theme: buildAnnexTheme(),
      darkTheme: buildAnnexDarkTheme(),
      home: const Scaffold(
        body: Center(child: Text('Annex is starting')),
      ),
    );
  }
}