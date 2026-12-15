import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens for the new NeuroFit interface. Existing screens can migrate to this
/// theme independently without changing their data or navigation code.
abstract final class NeuroFitTokens {
  static const canvas = Color(0xFF06090F);
  static const card = Color(0xFF0F1622);
  static const elevated = Color(0xFF162032);
  static const borderTop = Color(0xFF2B3D5B);
  static const borderBottom = Color(0xFF141D2D);
  static const cyan = Color(0xFF00E5FF);
  static const cobalt = Color(0xFF2979FF);
  static const lime = Color(0xFFC6FF00);
  static const alert = Color(0xFFFF4D6D);
  static const textPrimary = Color(0xFFF8FAFC);
  static const textSecondary = Color(0xFF9DABBD);
  static const textMuted = Color(0xFF64748B);

  static const screenPadding = 16.0;
  static const gridGap = 12.0;
  static const cardRadius = 20.0;
  static const minTouchTarget = 48.0;

  static const cardBorder = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [borderTop, borderBottom],
  );

  static const dataGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cyan, cobalt],
  );
}

abstract final class NeuroFitDesignTheme {
  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
        .apply(
            bodyColor: NeuroFitTokens.textPrimary,
            displayColor: NeuroFitTokens.textPrimary);

    return base.copyWith(
      scaffoldBackgroundColor: NeuroFitTokens.canvas,
      colorScheme: const ColorScheme.dark(
        primary: NeuroFitTokens.cyan,
        onPrimary: NeuroFitTokens.canvas,
        secondary: NeuroFitTokens.lime,
        onSecondary: NeuroFitTokens.canvas,
        surface: NeuroFitTokens.card,
        onSurface: NeuroFitTokens.textPrimary,
        error: NeuroFitTokens.alert,
      ),
      textTheme: textTheme.copyWith(
        displayLarge: textTheme.displayLarge?.copyWith(
          fontSize: 48,
          fontWeight: FontWeight.w400,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        headlineMedium: textTheme.headlineMedium?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
        bodyMedium: textTheme.bodyMedium?.copyWith(
          fontSize: 15,
          color: NeuroFitTokens.textSecondary,
        ),
        labelSmall: textTheme.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          color: NeuroFitTokens.textMuted,
        ),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkRipple.splashFactory,
      cardTheme: CardThemeData(
        color: NeuroFitTokens.card,
        elevation: 0,
        margin: const EdgeInsets.all(0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeuroFitTokens.cardRadius),
          side: const BorderSide(color: NeuroFitTokens.borderTop),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: NeuroFitTokens.elevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeuroFitTokens.cardRadius),
          side: const BorderSide(color: NeuroFitTokens.borderTop),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: NeuroFitTokens.elevated,
        modalBackgroundColor: NeuroFitTokens.elevated,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: NeuroFitTokens.elevated,
        labelStyle: const TextStyle(color: NeuroFitTokens.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: NeuroFitTokens.borderTop),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: NeuroFitTokens.borderTop),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: NeuroFitTokens.cyan, width: 1.5),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: NeuroFitTokens.cyan,
          minimumSize: const Size(NeuroFitTokens.minTouchTarget, 48),
          side: const BorderSide(color: NeuroFitTokens.borderTop),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: NeuroFitTokens.canvas,
        foregroundColor: NeuroFitTokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: NeuroFitTokens.lime,
          foregroundColor: NeuroFitTokens.canvas,
          minimumSize: const Size(NeuroFitTokens.minTouchTarget, 52),
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}
