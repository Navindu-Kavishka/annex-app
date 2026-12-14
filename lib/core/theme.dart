import 'package:material_ui/material_ui.dart';

/// The house colour. Teal feels calm and trustworthy, which suits a shared home.
const Color annexTeal = Color(0xFF0F766E);

/// Light colours, copied from design/tokens.json so the app matches Figma.
ColorScheme _lightScheme() {
  // fromSeed fills every role, then copyWith pins the token colours
  return ColorScheme.fromSeed(seedColor: annexTeal).copyWith(
    // brand teal
    primary: annexTeal,
    onPrimary: const Color(0xFFFFFFFF),
    primaryContainer: const Color(0xFFCCEFEA),
    onPrimaryContainer: const Color(0xFF0B4D47),
    // amber: your turn, waiting to sync
    tertiary: const Color(0xFFB45309),
    onTertiary: const Color(0xFFFFFFFF),
    tertiaryContainer: const Color(0xFFFEF3C7),
    onTertiaryContainer: const Color(0xFF78350F),
    // red: errors and delete
    error: const Color(0xFFB91C1C),
    onError: const Color(0xFFFFFFFF),
    errorContainer: const Color(0xFFFEE2E2),
    onErrorContainer: const Color(0xFF7F1D1D),
    // grey-green background, white cards
    surface: const Color(0xFFF5F7F7),
    onSurface: const Color(0xFF0F1F1E),
    onSurfaceVariant: const Color(0xFF5E6E6D),
    surfaceContainerLowest: const Color(0xFFFFFFFF),
    surfaceContainerLow: const Color(0xFFFFFFFF),
    surfaceContainer: const Color(0xFFFFFFFF),
    surfaceContainerHigh: const Color(0xFFF0F4F3),
    surfaceContainerHighest: const Color(0xFFEDF2F1),
    outline: const Color(0xFF7A8A89),
    outlineVariant: const Color(0xFFD3DCDB),
  );
}

/// Dark colours: the same roles, lighter tints on a near-black teal.
ColorScheme _darkScheme() {
  // same idea as the light scheme
  return ColorScheme.fromSeed(seedColor: annexTeal, brightness: Brightness.dark)
      .copyWith(
    // brand teal
    primary: const Color(0xFF5EEAD4),
    onPrimary: const Color(0xFF003732),
    primaryContainer: const Color(0xFF0B4D47),
    onPrimaryContainer: const Color(0xFFCCEFEA),
    // amber
    tertiary: const Color(0xFFFBBF24),
    onTertiary: const Color(0xFF3B2506),
    tertiaryContainer: const Color(0xFF4A3411),
    onTertiaryContainer: const Color(0xFFFEF3C7),
    // red
    error: const Color(0xFFF87171),
    onError: const Color(0xFF450A0A),
    errorContainer: const Color(0xFF5F1D1D),
    onErrorContainer: const Color(0xFFFEE2E2),
    // dark background, slightly lighter cards
    surface: const Color(0xFF0F1716),
    onSurface: const Color(0xFFE3ECEB),
    onSurfaceVariant: const Color(0xFFA3B3B2),
    surfaceContainerLowest: const Color(0xFF0A1110),
    surfaceContainerLow: const Color(0xFF162120),
    surfaceContainer: const Color(0xFF1A2524),
    surfaceContainerHigh: const Color(0xFF212D2C),
    surfaceContainerHighest: const Color(0xFF283534),
    outline: const Color(0xFF7A8B8A),
    outlineVariant: const Color(0xFF2E3C3B),
  );
}

/// Colours Material has no role for: money and the offline state.
/// Green and red are kept for money only, so they always mean "owed" and "owe".
/// Screens read them with `AnnexColors.of(context)`.
class AnnexColors extends ThemeExtension<AnnexColors> {
  // constructor
  const AnnexColors({
    required this.owed,
    required this.owedContainer,
    required this.onOwedContainer,
    required this.owe,
    required this.oweContainer,
    required this.onOweContainer,
    required this.offline,
    required this.offlineContainer,
    required this.onOfflineContainer,
  });

  // money coming back to you
  final Color owed;
  final Color owedContainer;
  final Color onOwedContainer;

  // money you have to pay
  final Color owe;
  final Color oweContainer;
  final Color onOweContainer;

  // no network: calm grey, because offline is a state, not an error
  final Color offline;
  final Color offlineContainer;
  final Color onOfflineContainer;

  /// Light values from design/tokens.json.
  static const AnnexColors light = AnnexColors(
    owed: Color(0xFF15803D),
    owedContainer: Color(0xFFDCFCE7),
    onOwedContainer: Color(0xFF14532D),
    owe: Color(0xFFB91C1C),
    oweContainer: Color(0xFFFEE2E2),
    onOweContainer: Color(0xFF7F1D1D),
    offline: Color(0xFF475569),
    offlineContainer: Color(0xFFE2E8F0),
    onOfflineContainer: Color(0xFF1E293B),
  );

  /// Dark values: lighter text colours, darker backgrounds.
  static const AnnexColors dark = AnnexColors(
    owed: Color(0xFF4ADE80),
    owedContainer: Color(0xFF14361F),
    onOwedContainer: Color(0xFFDCFCE7),
    owe: Color(0xFFF87171),
    oweContainer: Color(0xFF4C1D1D),
    onOweContainer: Color(0xFFFEE2E2),
    offline: Color(0xFFCBD5E1),
    offlineContainer: Color(0xFF334155),
    onOfflineContainer: Color(0xFFF1F5F9),
  );

  /// Reads the colours of the current theme (light or dark).
  static AnnexColors of(BuildContext context) =>
      Theme.of(context).extension<AnnexColors>()!;

  // required by ThemeExtension; the app never changes single colours
  @override
  AnnexColors copyWith() => this;

  // blend the colours when the phone switches between light and dark
  @override
  AnnexColors lerp(AnnexColors? other, double t) {
    if (other == null) return this;
    // mix one colour pair
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AnnexColors(
      owed: mix(owed, other.owed),
      owedContainer: mix(owedContainer, other.owedContainer),
      onOwedContainer: mix(onOwedContainer, other.onOwedContainer),
      owe: mix(owe, other.owe),
      oweContainer: mix(oweContainer, other.oweContainer),
      onOweContainer: mix(onOweContainer, other.onOweContainer),
      offline: mix(offline, other.offline),
      offlineContainer: mix(offlineContainer, other.offlineContainer),
      onOfflineContainer: mix(onOfflineContainer, other.onOfflineContainer),
    );
  }
}

/// The light theme. Screens never pick colours themselves; they ask the theme.
ThemeData buildAnnexTheme() => _buildTheme(_lightScheme(), AnnexColors.light);

/// The dark theme. MaterialApp uses it when the phone is in dark mode.
ThemeData buildAnnexDarkTheme() => _buildTheme(_darkScheme(), AnnexColors.dark);

// shapes and styles shared by both themes
ThemeData _buildTheme(ColorScheme scheme, AnnexColors annex) {
  final ThemeData base = ThemeData(colorScheme: scheme);
  return base.copyWith(
    // money and offline colours
    extensions: <ThemeExtension<dynamic>>[annex],
    scaffoldBackgroundColor: scheme.surface,
    // app bar style
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
    ),
    // card style
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    // text field style
    inputDecorationTheme: InputDecorationThemeData(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
    ),
    // filled button style
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    // list tile shape
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    // floating snack bar
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
