import 'package:flutter/material.dart';
import 'fud_colors.dart';

/// Shared FUD Campus Bike Material 3 theme preserving sharp 4-6px utilitarian
/// corners and high outdoor contrast.
abstract final class FudTheme {
  static const double radiusSm = 4.0;
  static const double radiusMd = 6.0;

  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: FudColors.primary,
      onPrimary: FudColors.onPrimary,
      primaryContainer: FudColors.primaryContainer,
      onPrimaryContainer: FudColors.onPrimaryContainer,
      secondary: FudColors.accent,
      onSecondary: FudColors.onAccent,
      secondaryContainer: FudColors.accentContainer,
      onSecondaryContainer: FudColors.onAccentContainer,
      error: FudColors.danger,
      onError: FudColors.onDanger,
      errorContainer: FudColors.dangerContainer,
      onErrorContainer: FudColors.onDangerContainer,
      surface: FudColors.surface,
      onSurface: FudColors.onSurface,
      surfaceContainerHighest: FudColors.surfaceVariant,
      onSurfaceVariant: FudColors.onSurfaceVariant,
      outline: FudColors.outline,
      outlineVariant: FudColors.outlineVariant,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: FudColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: FudColors.surface,
        foregroundColor: FudColors.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: FudColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: const BorderSide(color: FudColors.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FudColors.background,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: FudColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: FudColors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: FudColors.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FudColors.accent,
          foregroundColor: FudColors.onAccent,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FudColors.onSurface,
          backgroundColor: FudColors.surface,
          minimumSize: const Size(0, 44),
          side: const BorderSide(color: FudColors.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
