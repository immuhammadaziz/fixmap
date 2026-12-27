import 'package:material_ui/material_ui.dart';

class FixMapColors {
  static const lightPaper = Color(0xFFF7F5F0);
  static const lightPaperDeep = Color(0xFFECE8DF);
  static const lightSheet = Color(0xFFFFFFFF);
  static const lightInk = Color(0xFF132238);
  static const lightInkMuted = Color(0xFF52647F);
  static const lightRule = Color(0x22132238);
  static const lightAccent = Color(0xFFEA580C);

  static const darkPaper = Color(0xFF0B1220);
  static const darkPaperDeep = Color(0xFF131D33);
  static const darkSheet = Color(0xFF111A2E);
  static const darkInk = Color(0xFFEDF2F7);
  static const darkInkMuted = Color(0xFF94A3B8);
  static const darkRule = Color(0x22EDF2F7);
  static const darkAccent = Color(0xFFFF6B35);

  static const green = Color(0xFF16A34A);
  static const amber = Color(0xFFD97706);
  static const red = Color(0xFFDC2626);
  static const blue = Color(0xFF2563EB);
}

ThemeData buildFixMapTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final paper = isDark ? FixMapColors.darkPaper : FixMapColors.lightPaper;
  final sheet = isDark ? FixMapColors.darkSheet : FixMapColors.lightSheet;
  final ink = isDark ? FixMapColors.darkInk : FixMapColors.lightInk;
  final muted = isDark ? FixMapColors.darkInkMuted : FixMapColors.lightInkMuted;
  final rule = isDark ? FixMapColors.darkRule : FixMapColors.lightRule;
  final accent = isDark ? FixMapColors.darkAccent : FixMapColors.lightAccent;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: ink,
    onPrimary: sheet,
    secondary: accent,
    onSecondary: isDark ? FixMapColors.darkPaper : Colors.white,
    error: FixMapColors.red,
    onError: Colors.white,
    surface: sheet,
    onSurface: ink,
    surfaceContainerHighest: isDark ? FixMapColors.darkPaperDeep : FixMapColors.lightPaperDeep,
    outline: rule,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: paper,
    appBarTheme: AppBarTheme(
      backgroundColor: sheet,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: rule, width: 1)),
    ),
    cardTheme: CardThemeData(
      color: sheet,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: rule, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: sheet,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: rule),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: rule),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: accent, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 44),
        side: BorderSide(color: rule),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: sheet,
      indicatorColor: isDark ? FixMapColors.darkPaperDeep : FixMapColors.lightPaperDeep,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ink),
      ),
    ),
    textTheme: Typography.material2021().englishLike.apply(
          bodyColor: ink,
          displayColor: ink,
        ).copyWith(
          bodySmall: TextStyle(color: muted, fontSize: 12.5),
          titleMedium: TextStyle(color: ink, fontWeight: FontWeight.w700),
        ),
  );
}
