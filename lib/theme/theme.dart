import 'package:material_ui/material_ui.dart';

/// Leso's palette. Pine is the green of the original app; amber is the
/// colour of the token lamps on a hospital "now serving" board.
abstract final class LesoColors {
  static const pine = Color(0xFF0B4F45);
  static const deepPine = Color(0xFF072E29);
  static const mist = Color(0xFFEDF3F0);
  static const paper = Color(0xFFFFFFFF);
  static const amber = Color(0xFFF5A524);
  static const amberWash = Color(0xFFFFF1D6);
  static const amberInk = Color(0xFF7A4A00);
  static const leaf = Color(0xFFDCEEE6);
  static const line = Color(0xFFD3DFDA);
  static const ink = Color(0xFF10261F);
  static const muted = Color(0xFF52655E);
  static const rose = Color(0xFFB3362E);
  static const roseWash = Color(0xFFFBE4E1);
}

abstract final class LesoFonts {
  static const display = 'Bricolage Grotesque';
  static const text = 'Atkinson Hyperlegible';
}

/// Spacing steps, in logical pixels.
abstract final class Gap {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const huge = 48.0;
}

/// Layouts switch from phone to desktop at this width.
const double kWideLayout = 900;

abstract final class LesoText {
  static const display = TextStyle(
    fontFamily: LesoFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: 40,
    height: 1.05,
    letterSpacing: -0.8,
    color: LesoColors.ink,
  );
  static const headline = TextStyle(
    fontFamily: LesoFonts.display,
    fontWeight: FontWeight.w700,
    fontSize: 28,
    height: 1.15,
    letterSpacing: -0.4,
    color: LesoColors.ink,
  );
  static const title = TextStyle(
    fontFamily: LesoFonts.display,
    fontWeight: FontWeight.w700,
    fontSize: 20,
    height: 1.25,
    letterSpacing: -0.2,
    color: LesoColors.ink,
  );
  static const subtitle = TextStyle(
    fontFamily: LesoFonts.text,
    fontWeight: FontWeight.w700,
    fontSize: 16,
    height: 1.35,
    color: LesoColors.ink,
  );
  static const body = TextStyle(
    fontFamily: LesoFonts.text,
    fontWeight: FontWeight.w400,
    fontSize: 16,
    height: 1.5,
    color: LesoColors.ink,
  );
  static const small = TextStyle(
    fontFamily: LesoFonts.text,
    fontWeight: FontWeight.w400,
    fontSize: 14,
    height: 1.45,
    color: LesoColors.muted,
  );
  static const label = TextStyle(
    fontFamily: LesoFonts.text,
    fontWeight: FontWeight.w700,
    fontSize: 14,
    height: 1.3,
    color: LesoColors.ink,
  );
}

ThemeData buildLesoTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: LesoColors.pine,
    brightness: Brightness.light,
  ).copyWith(
    primary: LesoColors.pine,
    onPrimary: Colors.white,
    secondary: LesoColors.amber,
    onSecondary: LesoColors.deepPine,
    surface: LesoColors.paper,
    onSurface: LesoColors.ink,
    onSurfaceVariant: LesoColors.muted,
    outline: LesoColors.line,
    outlineVariant: LesoColors.line,
    error: LesoColors.rose,
    onError: Colors.white,
    surfaceTint: Colors.transparent,
  );

  const buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)),
  );
  const buttonText = TextStyle(
    fontFamily: LesoFonts.text,
    fontWeight: FontWeight.w700,
    fontSize: 16,
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: 22, vertical: 14);

  OutlineInputBorder fieldBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: LesoColors.mist,
    fontFamily: LesoFonts.text,
    splashFactory: InkSparkle.splashFactory,
    textTheme: const TextTheme(
      displaySmall: LesoText.display,
      headlineMedium: LesoText.headline,
      titleLarge: LesoText.title,
      titleMedium: LesoText.subtitle,
      bodyLarge: LesoText.body,
      bodyMedium: LesoText.body,
      bodySmall: LesoText.small,
      labelLarge: LesoText.label,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: LesoColors.mist,
      foregroundColor: LesoColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: LesoText.title,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: LesoColors.pine,
        foregroundColor: Colors.white,
        disabledBackgroundColor: LesoColors.line,
        disabledForegroundColor: LesoColors.muted,
        minimumSize: const Size(64, 52),
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: LesoColors.pine,
        backgroundColor: LesoColors.paper,
        minimumSize: const Size(64, 52),
        padding: buttonPadding,
        shape: buttonShape,
        side: const BorderSide(color: LesoColors.line, width: 1.5),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: LesoColors.pine,
        minimumSize: const Size(48, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: LesoColors.paper,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: fieldBorder(LesoColors.line),
      enabledBorder: fieldBorder(LesoColors.line),
      focusedBorder: fieldBorder(LesoColors.pine, 2),
      errorBorder: fieldBorder(LesoColors.rose),
      focusedErrorBorder: fieldBorder(LesoColors.rose, 2),
      labelStyle: LesoText.body.copyWith(color: LesoColors.muted),
      floatingLabelStyle: LesoText.label.copyWith(color: LesoColors.pine),
      hintStyle: LesoText.body.copyWith(color: LesoColors.muted),
      errorStyle: LesoText.small.copyWith(color: LesoColors.rose),
      helperStyle: LesoText.small,
      errorMaxLines: 3,
      helperMaxLines: 3,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: LesoColors.deepPine,
      contentTextStyle: LesoText.body.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      width: 420,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: LesoColors.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: LesoText.title,
      contentTextStyle: LesoText.body,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: LesoColors.paper,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: LesoColors.paper,
      indicatorColor: LesoColors.leaf,
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => LesoText.small.copyWith(
          fontSize: 13,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w400,
          color: states.contains(WidgetState.selected)
              ? LesoColors.pine
              : LesoColors.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? LesoColors.pine
              : LesoColors.muted,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: const WidgetStatePropertyAll(LesoText.label),
        padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 12, vertical: 14)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? LesoColors.pine
              : LesoColors.paper,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : LesoColors.ink,
        ),
        side: const WidgetStatePropertyAll(
            BorderSide(color: LesoColors.line, width: 1.5)),
        shape: const WidgetStatePropertyAll(buttonShape),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: LesoColors.line,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme:
        const ProgressIndicatorThemeData(color: LesoColors.pine),
    focusColor: LesoColors.pine.withValues(alpha: 0.12),
    visualDensity: VisualDensity.standard,
  );
}
