import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'fud_colors.dart';

/// Typography tokens matching `FUD Campus Bike — Design System`:
/// - `Unbounded` (600-700, tabular figures) for headlines, fares, PINs, and ETAs
/// - `Plus Jakarta Sans` (500-700) for titles, body copy, labels, and lists
abstract final class FudTypography {
  static const _tabular = <FontFeature>[FontFeature.tabularFigures()];

  static TextStyle displayMobile({Color color = FudColors.onBackground}) =>
      GoogleFonts.unbounded(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 34 / 28,
        letterSpacing: -0.25,
        color: color,
        fontFeatures: _tabular,
      );

  static TextStyle headlineMd({Color color = FudColors.onBackground}) =>
      GoogleFonts.unbounded(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 28 / 22,
        letterSpacing: -0.2,
        color: color,
      );

  static TextStyle headlineSm({Color color = FudColors.onSurface}) =>
      GoogleFonts.unbounded(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        color: color,
      );

  static TextStyle metricLg({Color color = FudColors.onSurface}) =>
      GoogleFonts.unbounded(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 36 / 30,
        letterSpacing: -0.5,
        color: color,
        fontFeatures: _tabular,
      );

  static TextStyle metricMd({Color color = FudColors.onSurface}) =>
      GoogleFonts.unbounded(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 28 / 22,
        letterSpacing: -0.25,
        color: color,
        fontFeatures: _tabular,
      );

  static TextStyle titleMd({Color color = FudColors.onSurface}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 22 / 16,
        color: color,
      );

  static TextStyle bodyMd({Color color = FudColors.onSurface}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 20 / 14,
        color: color,
      );

  static TextStyle bodySm({Color color = FudColors.onSurfaceVariant}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 16 / 12,
        color: color,
      );

  static TextStyle labelLg({Color color = FudColors.onSurface}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        height: 20 / 14,
        letterSpacing: 0.1,
        color: color,
        fontFeatures: _tabular,
      );

  static TextStyle labelMd({Color color = FudColors.onSurface}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 16 / 12,
        letterSpacing: 0.2,
        color: color,
        fontFeatures: _tabular,
      );

  static TextStyle labelSm({Color color = FudColors.onSurfaceVariant}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 14 / 11,
        letterSpacing: 0.3,
        color: color,
        fontFeatures: _tabular,
      );
}
