import 'package:material_ui/material_ui.dart';

// splash screen
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  // build splash layout
  @override
  Widget build(BuildContext context) {
    // theme colours
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // house icon circle
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Text('🏠', style: TextStyle(fontSize: 44)),
            ),
            const SizedBox(height: 20),
            // app name
            Text(
              'Annex',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            // tagline text
            Text(
              'Your shared house, in one place',
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 28),
            // loading spinner
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          ],
        ),
      ),
    );
  }
}
