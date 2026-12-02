import 'package:flutter/material.dart';

class AppTheme {
  // Premium Palette
  static const Color bgDark = Color(0xFF0F172A); // Midnight Navy
  static const Color primaryAccent = Color(0xFF2DD4BF); // Electric Teal
  static const Color secondaryAccent = Color(0xFF8B5CF6); // Cyber Purple
  static const Color errorAccent = Color(0xFFEF4444); // Vivid Red
  static const Color textWhite = Color(0xFFF8FAFC);
  static const Color glassWhite = Color(0x33FFFFFF); // 20% White for glass

  static ThemeData get premiumTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: bgDark,
      brightness: Brightness.dark,
      primaryColor: primaryAccent,
      colorScheme: ColorScheme.dark(
        primary: primaryAccent,
        secondary: secondaryAccent,
        error: errorAccent,
        surface: const Color(0xFF1E293B),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 42,
          fontWeight: FontWeight.w900,
          color: textWhite,
          letterSpacing: -1.0,
        ),
        displayMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: textWhite,
          letterSpacing: -0.5,
        ),
        bodyLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w500,
          color: Color(0xFFCBD5E1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: textWhite,
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 32),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: glassWhite, width: 1),
          ),
        ),
      ),
    );
  }

  // Common Gradients
  static Gradient mainGradient = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bgDark, Color(0xFF1E1B4B)],
  );

  static Gradient accentGradient = const LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [primaryAccent, secondaryAccent],
  );
}
