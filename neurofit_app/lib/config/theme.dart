import 'package:flutter/material.dart';
import '../theme/neurofit_theme.dart';

class NF {
  // Compatibility aliases for screens that still import the original palette.
  static const Color accent = NeuroFitTokens.cyan;
  static const Color action = NeuroFitTokens.lime;
  static const Color accentDim = NeuroFitTokens.cobalt;
  static const Color accentGlow = Color(0x12E8701A);
  static const Color cyanActive = cyan;

  static const Color coral = NeuroFitTokens.alert;
  static const Color coralDim = Color(0xFFE33D5D);
  static const Color coralGlow = Color(0x22FF4D6D);

  static const Color cyan = NeuroFitTokens.cyan;
  static const Color purple = NeuroFitUiTokens.accentText;
  static const Color amber = NeuroFitUiTokens.accent;

  static const Color bg = NeuroFitTokens.canvas;
  static const Color bgGradientStart = NeuroFitTokens.card;
  static const Color bgGradientEnd = NeuroFitTokens.canvas;

  static const Color surface = NeuroFitTokens.card;
  static const Color surface2 = NeuroFitTokens.elevated;
  static const Color surface3 = NeuroFitUiTokens.border;
  static const Color border = NeuroFitTokens.borderTop;

  static const Color mintTint = NeuroFitUiTokens.accentTint;
  static const Color coralTint = Color(0xFFFCE8E6);
  static const Color cyanTint = NeuroFitUiTokens.accentTint;
  static const Color purpleTint = NeuroFitUiTokens.accentTint;

  static const Color textPrimary = NeuroFitTokens.textPrimary;
  static const Color textSecondary = NeuroFitTokens.textSecondary;
  static const Color textMuted = NeuroFitTokens.textMuted;

  static const Color danger = NeuroFitTokens.alert;
  static const Color warning = NeuroFitUiTokens.accentText;
  static const Color info = NeuroFitTokens.cobalt;

  // ── Gradients ────────────────────────────────────────────────────────────
  static const LinearGradient bgGradient = LinearGradient(
    colors: [NeuroFitTokens.card, NeuroFitTokens.canvas, NeuroFitTokens.canvas],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient mintGradient = LinearGradient(
    colors: [NeuroFitUiTokens.accent, NeuroFitUiTokens.accentText],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = mintGradient;
  static List<BoxShadow> get accentShadow => voltGlow;

  static const LinearGradient coralGradient = LinearGradient(
    colors: [NeuroFitTokens.alert, Color(0xFFE33D5D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Shadows & Glow Physics ───────────────────────────────────────────────
  static List<BoxShadow> cardShadow = const [];

  static List<BoxShadow> softGlow(Color color) => [
        BoxShadow(
          color: color.withValues(alpha: 0.28),
          blurRadius: 18,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get voltGlow => const [];

  // ── Apple Layout Radii (Continuous Squircle Metrics) ─────────────────────
  static const double radiusSm = 12;
  static const double radiusMd = 16;
  static const double radiusLg = NeuroFitTokens.cardRadius;
  static const double radiusXl = NeuroFitTokens.cardRadius;
  static const double radiusPill = 32; // Apple Primary Button Pill
}

class NeuroFitTheme {
  static ThemeData get darkTheme => NeuroFitDesignTheme.dark;
  static ThemeData get lightTheme => NeuroFitDesignTheme.light;
}
