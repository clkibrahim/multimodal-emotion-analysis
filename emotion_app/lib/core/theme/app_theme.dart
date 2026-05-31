import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF0E1F31);
  static const Color secondaryColor = Color(0xFF5F5E5B);
  static const Color backgroundColor = Color(0xFFF7F4EF); // Warm Paper background from Stitch
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color onSurfaceColor = Color(0xFF1E1E1E); // Near-black for primary text
  static const Color onSurfaceVariantColor = Color(0xFF6F6F6F); // Soft charcoal for secondary text
  static const Color primaryContainer = Color(0xFF243447);

  // Semantic colors for emotions
  static const Color emotionHappy = Color(0xFF52B788);  // Muted Green
  static const Color emotionNeutral = Color(0xFF4A90E2); // Soft Blue
  static const Color emotionAngry = Color(0xFFE07A5F);   // Muted Amber/Red
  static const Color emotionSad = Color(0xFF3D5A80);     // Muted Dark Blue

  static Decoration get cardDecoration => BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF243447).withOpacity(0.04), // Soft 4% opacity shadow
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: backgroundColor,
      colorScheme: ColorScheme.light(
        primary: primaryColor,
        secondary: secondaryColor,
        background: backgroundColor,
        surface: surfaceColor,
        onSurface: onSurfaceColor,
        onSurfaceVariant: onSurfaceVariantColor,
        primaryContainer: primaryContainer,
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'Satoshi',
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: onSurfaceColor,
          letterSpacing: -0.02,
          height: 1.25,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Satoshi',
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: onSurfaceColor,
          letterSpacing: -0.01,
          height: 1.3,
        ),
        headlineSmall: TextStyle(
          fontFamily: 'Satoshi',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: onSurfaceColor,
          height: 1.3,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Satoshi',
          fontSize: 17,
          fontWeight: FontWeight.w400,
          color: onSurfaceColor,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Satoshi',
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: onSurfaceVariantColor,
          height: 1.4,
        ),
        labelMedium: TextStyle(
          fontFamily: 'Satoshi',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: onSurfaceVariantColor,
          letterSpacing: 0.02,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999), // Pill shape
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          elevation: 0,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: EdgeInsets.zero,
      ),
    );
  }
}
