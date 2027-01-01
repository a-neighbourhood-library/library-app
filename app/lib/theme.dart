import 'package:material_ui/material_ui.dart';

/// Brand colours. The green is slightly darker than in the mockups so that
/// white button text passes WCAG AA contrast (4.5:1).
abstract final class AppColors {
  static const green = Color(0xFF3B7F26);

  /// For small text on [blush], where [green] has too little contrast.
  static const greenOnBlush = Color(0xFF2F6B1D);
  static const teal = Color(0xFF2A6065);
  static const blush = Color(0xFFFBEDEC);
  static const medicine = Color(0xFFB3261E);
  static const ink = Color(0xFF1E211D);
  static const muted = Color(0xFF5C6159);
  static const cardBorder = Color(0xFFC9C4BE);
  static const error = Color(0xFFC62828);
  static const networkBanner = Color(0xFFEE6B67);
  static const errorSurface = Color(0xFFFDECEA);
  static const header = Color(0xFFDDF6F5);
  static const warning = Color(0xFFFBE05A);
  static const outline = Color(0xFF7A7F78);
}

/// Headings and the account area.
const _fontFamily = 'Inter';

/// Buttons, fields and body text of the sign-in screens. The letters are
/// narrow and look smaller, so the sizes are 2 px larger than with Inter.
const _condensedFontFamily = 'RobotoCondensed';

/// [theme] with Inter for body text too, as in the account mockups.
ThemeData withInterBody(ThemeData theme) {
  return theme.copyWith(
    textTheme: theme.textTheme.copyWith(
      bodyLarge: theme.textTheme.bodyLarge?.copyWith(
        fontFamily: _fontFamily,
        fontSize: 16,
      ),
      bodyMedium: theme.textTheme.bodyMedium?.copyWith(
        fontFamily: _fontFamily,
        fontSize: 14,
      ),
    ),
  );
}

ThemeData buildAppTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: AppColors.green,
    primary: AppColors.green,
    onPrimary: Colors.white,
    surface: Colors.white,
    error: AppColors.error,
  );

  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  const buttonSize = Size.fromHeight(52);
  const buttonText = TextStyle(
    fontFamily: _condensedFontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );

  return ThemeData(
    fontFamily: _fontFamily,
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    textTheme: const TextTheme(
      bodyLarge: TextStyle(
        fontFamily: _condensedFontFamily,
        fontSize: 18,
        letterSpacing: 0,
      ),
      bodyMedium: TextStyle(
        fontFamily: _condensedFontFamily,
        fontSize: 16,
        letterSpacing: 0,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: buttonText),
    ),
    // The default tinted background lowers the contrast of green buttons.
    dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
    inputDecorationTheme: InputDecorationThemeData(
      border: border(AppColors.outline),
      enabledBorder: border(AppColors.outline),
      focusedBorder: border(AppColors.green, 2),
    ),
  );
}
