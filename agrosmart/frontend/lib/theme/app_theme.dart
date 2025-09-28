import 'package:flutter/material.dart';

class AppTheme {
  // Professional color palette
  static const Color primaryBlue = Color(0xFF1E3A8A);
  static const Color mediumBlue = Color(0xFF3B82F6);
  static const Color lightBlue = Color(0xFF60A5FA);
  static const Color slateGray = Color(0xFF475569);
  static const Color lightSlate = Color(0xFF64748B);
  static const Color veryLightGray = Color(0xFFF8FAFC);
  static const Color lightGray = Color(0xFFE2E8F0);
  static const Color mediumGray = Color(0xFF94A3B8);
  static const Color darkSlate = Color(0xFF1E293B);
  static const Color veryDarkSlate = Color(0xFF0F172A);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color successGreen = Color(0xFF059669);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color errorRed = Color(0xFFDC2626);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        // Professional blue-gray palette
        primary: primaryBlue,
        onPrimary: pureWhite,
        primaryContainer: mediumBlue,
        onPrimaryContainer: pureWhite,

        // Secondary colors
        secondary: slateGray,
        onSecondary: pureWhite,
        secondaryContainer: lightSlate,
        onSecondaryContainer: pureWhite,

        // Surface colors
        surface: veryLightGray,
        onSurface: darkSlate,
        surfaceVariant: lightGray,
        onSurfaceVariant: slateGray,

        // Background
        background: Color(0xFFF1F5F9),
        onBackground: veryDarkSlate,

        // Error colors
        error: errorRed,
        onError: pureWhite,
        errorContainer: Color(0xFFFEE2E2),
        onErrorContainer: Color(0xFF7F1D1D),

        // Outline
        outline: mediumGray,
        outlineVariant: Color(0xFFCBD5E1),
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 2,
        backgroundColor: primaryBlue,
        foregroundColor: pureWhite,
        titleTextStyle: TextStyle(
          color: pureWhite,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 3,
        color: pureWhite,
        shadowColor: darkSlate.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(
            color: lightGray,
            width: 1,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: mediumBlue,
          foregroundColor: pureWhite,
          disabledBackgroundColor: mediumGray,
          disabledForegroundColor: pureWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          elevation: 3,
          shadowColor: primaryBlue.withValues(alpha: 0.25),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: mediumBlue,
          side: const BorderSide(color: mediumBlue, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: mediumBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryBlue,
        foregroundColor: pureWhite,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: veryLightGray,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: mediumGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: mediumBlue, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorRed, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorRed, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        labelStyle: const TextStyle(color: slateGray),
        hintStyle: TextStyle(color: slateGray.withValues(alpha: 0.7)),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: pureWhite,
        selectedItemColor: primaryBlue,
        unselectedItemColor: lightSlate,
        elevation: 8,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        unselectedLabelStyle: TextStyle(
          fontWeight: FontWeight.w400,
          fontSize: 11,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: mediumBlue,
        linearTrackColor: lightGray,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: darkSlate,
        contentTextStyle: const TextStyle(color: pureWhite),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: lightGray,
        labelStyle: const TextStyle(color: darkSlate),
        selectedColor: mediumBlue,
        secondaryLabelStyle: const TextStyle(color: pureWhite),
        brightness: Brightness.light,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      dividerTheme: const DividerThemeData(
        color: lightGray,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(
        color: darkSlate,
        size: 24,
      ),
      primaryIconTheme: const IconThemeData(
        color: pureWhite,
        size: 24,
      ),
    );
  }

  // Status colors for different states
  static const Color online = successGreen;
  static const Color offline = mediumGray;
  static const Color warning = warningOrange;
  static const Color critical = errorRed;

  // Gradient for professional backgrounds
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryBlue, mediumBlue],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [pureWhite, veryLightGray],
  );

  // ========= Palette aliases for legacy/widgets =========
  // Keep a single blue-gray palette while satisfying older widget names
  static const Color primaryGreen = mediumBlue; // alias to keep UI consistent
  static const Color backgroundDark = veryLightGray; // use light surface
  static const Color cardBackground = pureWhite;
  static const Color inputBackground = veryLightGray;
  static const Color textPrimary = darkSlate;
  static const Color textSecondary = lightSlate;
  static const Color borderColor = lightGray;
  static const Color errorColor = errorRed;

  // ========= Text styles used by chatbot/widgets =========
  static const TextStyle headlineStyle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: darkSlate,
    letterSpacing: 0.2,
  );

  static const TextStyle bodyStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: darkSlate,
    height: 1.4,
  );

  static const TextStyle captionStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: lightSlate,
  );
}
