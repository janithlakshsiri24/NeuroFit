import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Compatibility names used across the app, now backed by the current light
/// NeuroFit palette so legacy flows follow the same visual system.
abstract final class NeuroFitTokens {
  static const canvas = NeuroFitUiTokens.bg;
  static const card = NeuroFitUiTokens.surface;
  static const elevated = NeuroFitUiTokens.bg;
  static const borderTop = NeuroFitUiTokens.border;
  static const borderBottom = NeuroFitUiTokens.border;
  static const cyan = NeuroFitUiTokens.accentText;
  static const cobalt = NeuroFitUiTokens.accent;
  static const lime = NeuroFitUiTokens.accent;
  static const alert = NeuroFitUiTokens.danger;
  static const textPrimary = NeuroFitUiTokens.ink;
  static const textSecondary = NeuroFitUiTokens.inkMuted;
  static const textMuted = NeuroFitUiTokens.inkSubtle;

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
    colors: [NeuroFitUiTokens.accent, NeuroFitUiTokens.accentText],
  );
}

/// Shared light design-system palette used by all non-camera screens.
abstract final class NeuroFitUiTokens {
  static const bg = Color(0xFFFFFFFF);
  static const canvas = Color(0xFFFAFAF9);
  static const surface = Color(0xFFF5F5F4);
  static const surfaceDark = Color(0xFF111111);
  static const surfaceDark2 = Color(0xFF1C1C1C);
  static const border = Color(0xFFEDEDEB);
  static const ink = Color(0xFF111111);
  static const inkMuted = Color(0xFF6B6B6B);
  static const inkSubtle = Color(0xFF9A9A9A);
  static const inkOnDark = Color(0xFFFFFFFF);
  static const inkOnDarkMuted = Color(0xFFB5B5B5);
  static const accent = Color(0xFFE8701A);
  static const accentTint = Color(0xFFFDEBDD);
  static const accentText = Color(0xFFB8500E);
  static const success = Color(0xFF1E8E5A);
  static const danger = Color(0xFFD93025);
}

abstract final class NeuroFitUiSpace {
  static const s1 = 4.0;
  static const s2 = 8.0;
  static const s3 = 12.0;
  static const s4 = 16.0;
  static const s5 = 20.0;
  static const s6 = 24.0;
  static const s8 = 32.0;
  static const s10 = 40.0;
  static const screenPadding = s5;
  static const sectionGap = s6;
  static const cardPadding = s4;
  static const iconSmall = 16.0;
  static const iconMedium = 20.0;
  static const iconLarge = 22.0;
  static const iconExtraLarge = 28.0;
  static const touchTarget = 44.0;
  static const navHeight = 72.0;
  static const navContentInset = navHeight + s6;
  static const navActionSize = 56.0;
  static const navIconSurface = 32.0;
  static const navLabelSize = 11.0;
  static const progressTrackHeight = 6.0;
  static const borderStroke = 1.0;
  static const notificationDot = 8.0;
  static const movementGrid = 28.0;
  static const movementGridInset = 20.0;
  static const movementMarker = 9.0;
  static const movementPoint = 2.0;
  static const chipHeight = 44.0;
  static const avatarHome = 40.0;
  static const avatarProfile = 72.0;
  static const buttonHeight = 52.0;
  static const buttonCompactHeight = 44.0;
  static const statDividerHeight = 44.0;
  static const previewHeight = 172.0;
  static const skeletonHeight = 18.0;
  static const skeletonPreviewWidth = 200.0;
  static const borderEmphasis = 2.0;
  static const navLabelLineHeight = 1.2;
  static const curvePreviewStartX = 0.18;
  static const curvePreviewControlX = 0.48;
  static const curvePreviewEndX = 0.78;
  static const curvePreviewLowY = 0.7;
  static const curvePreviewHighY = 0.2;
  static const curvePreviewEndY = 0.58;
  static const statNumberSize = 28.0;
  static const statNumberLineHeight = 32.0;
  static const statNumberTracking = -0.28;
  static const title1Size = 28.0;
  static const activitySkeletonTitleWidth = 220.0;
  static const activitySkeletonFilterWidth = 190.0;
  static const activitySkeletonCardWidth = 240.0;
  static const activitySkeletonFilterHeight = 44.0;
  static const activitySkeletonStatsHeight = 76.0;
  static const activitySkeletonHeroHeight = 145.0;
  static const activitySkeletonRowHeight = 96.0;
  static const workoutSkeletonTitleWidth = 210.0;
  static const workoutSkeletonCardHeight = 140.0;
  static const hudPickerTitleSize = 18.0;
  static const hudMicroLabelSize = 10.0;
  static const hudRepCounterSize = 24.0;
  static const hudCueTextSize = 15.0;
  static const hudGuidanceTipSize = 12.0;
  static const hudCapabilityBadgeSize = 9.0;
  static const hudCapabilityBadgeTracking = 0.8;
  static const hudMicroLabelTracking = 1.2;
  static const hudPickerHeightFactor = 0.72;
  static const hudBackdropBlur = 14.0;
}

abstract final class NeuroFitUiMotion {
  static const fast = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 250);
  static const pressScale = 0.97;
}

abstract final class NeuroFitUiRadius {
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 28.0;
  static const pill = 999.0;
}

abstract final class NeuroFitUiElevation {
  static const card = BoxShadow(
    color: Color(0x0F000000),
    blurRadius: 24,
    offset: Offset(0, 8),
  );
  static const floating = BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 32,
    offset: Offset(0, 12),
  );
}

/// Camera HUD colors stay dark even while non-camera screens migrate to light.
abstract final class NeuroFitVisionHudTokens {
  static const canvas = Color(0xFF080808);
  static const surface = Color(0xD9111111);
  static const surfaceElevated = Color(0xF2111111);
  static const border = Color(0x668E9BAE);
  static const text = Color(0xFFFFFFFF);
  static const textMuted = Color(0xFFB5B5B5);
  static const accent = Color(0xFFE8701A);
  static const alert = Color(0xFFFF4D6D);
}

/// Shared typography and light theme for Phase 2 gallery and Phase 3 screens.
abstract final class NeuroFitUiTheme {
  static ThemeData get light {
    final base = ThemeData(useMaterial3: true, brightness: Brightness.light);
    final text = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: NeuroFitUiTokens.ink,
      displayColor: NeuroFitUiTokens.ink,
    );
    return base.copyWith(
      scaffoldBackgroundColor: NeuroFitUiTokens.bg,
      colorScheme: const ColorScheme.light(
        primary: NeuroFitUiTokens.accent,
        onPrimary: NeuroFitUiTokens.ink,
        secondary: NeuroFitUiTokens.accent,
        onSecondary: NeuroFitUiTokens.ink,
        surface: NeuroFitUiTokens.bg,
        onSurface: NeuroFitUiTokens.ink,
        error: NeuroFitUiTokens.danger,
      ),
      textTheme: text.copyWith(
        displayLarge: text.displayLarge?.copyWith(
          fontSize: 40,
          height: 42 / 40,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.6,
        ),
        titleLarge: text.titleLarge?.copyWith(
          fontSize: NeuroFitUiSpace.title1Size,
          height: 32 / 28,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.28,
        ),
        titleMedium: text.titleMedium?.copyWith(
          fontSize: 20,
          height: 26 / 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
        bodyLarge: text.bodyLarge?.copyWith(fontSize: 16, height: 24 / 16),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 16, height: 24 / 16),
        bodySmall: text.bodySmall?.copyWith(fontSize: 13, height: 18 / 13),
        labelLarge: text.labelLarge?.copyWith(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.24,
        ),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      appBarTheme: const AppBarTheme(
        backgroundColor: NeuroFitUiTokens.bg,
        foregroundColor: NeuroFitUiTokens.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: NeuroFitUiTokens.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeuroFitUiRadius.lg),
          side: const BorderSide(color: NeuroFitUiTokens.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: NeuroFitUiTokens.surface,
        labelStyle: const TextStyle(color: NeuroFitUiTokens.inkMuted),
        hintStyle: const TextStyle(color: NeuroFitUiTokens.inkSubtle),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NeuroFitUiRadius.md),
          borderSide: const BorderSide(color: NeuroFitUiTokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NeuroFitUiRadius.md),
          borderSide: const BorderSide(color: NeuroFitUiTokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NeuroFitUiRadius.md),
          borderSide:
              const BorderSide(color: NeuroFitUiTokens.accentText, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: NeuroFitUiTokens.accent,
          foregroundColor: NeuroFitUiTokens.ink,
          minimumSize: const Size(NeuroFitUiSpace.touchTarget, 48),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NeuroFitUiRadius.pill)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: NeuroFitUiTokens.ink,
          minimumSize: const Size(NeuroFitUiSpace.touchTarget, 48),
          side: const BorderSide(color: NeuroFitUiTokens.border),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NeuroFitUiRadius.pill)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: NeuroFitUiTokens.bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeuroFitUiRadius.lg),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: NeuroFitUiTokens.bg,
        modalBackgroundColor: NeuroFitUiTokens.bg,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: NeuroFitUiTokens.accent,
        foregroundColor: NeuroFitUiTokens.ink,
      ),
    );
  }
}

abstract final class NeuroFitDesignTheme {
  static ThemeData get dark => NeuroFitUiTheme.light;

  static ThemeData get light => NeuroFitUiTheme.light;
}
