import 'dart:ui';
import 'package:flutter/material.dart';

abstract final class AppColors {
  // Light Mode Palette
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightGroupedBackground = Color(0xFFF2F2F7);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightHairline = Color(0xFFE5E5EA);
  static const Color lightPrimaryText = Color(0xFF000000);
  static const Color lightSecondaryText = Color(0xFF8E8E93);
  static const Color lightTertiaryText = Color(0xFFC7C7CC);

  // Dark Mode Palette
  static const Color darkBackground = Color(0xFF000000);
  static const Color darkGroupedBackground = Color(0xFF1C1C1E);
  static const Color darkCard = Color(0xFF1C1C1E);
  static const Color darkHairline = Color(0xFF2C2C2E);
  static const Color darkPrimaryText = Color(0xFFFFFFFF);
  static const Color darkSecondaryText = Color(0xFF8E8E93);
  static const Color darkTertiaryText = Color(0xFF48484A);

  // The ONLY Accent Color: Soft Green for Completed & Positive progress
  static const Color successGreen = Color(0xFF30D158);

  // Surface Tint for Buttons & Badges
  static const Color blackPill = Color(0xFF000000);
  static const Color whitePill = Color(0xFFFFFFFF);
}

abstract final class AppRadii {
  static const double squircleCard = 22.0;
  static const double pill = 999.0;
  static const double chip = 10.0;
  static const double sheetTop = 26.0;

  static const ShapeBorder cardShape = ContinuousRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(44.0)),
  );

  static const ShapeBorder pillShape = ContinuousRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(999.0)),
  );
}

abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double screenMargin = 16.0;
}

abstract final class AppTypography {
  static const String fontFamily = 'Inter';

  static const TextStyle largeTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 34.0,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    height: 1.15,
  );

  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    height: 1.2,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    height: 1.3,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17.0,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.3,
    height: 1.45,
  );

  static const TextStyle subhead = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15.0,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
    height: 1.35,
  );

  static const TextStyle footnote = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13.0,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.1,
    height: 1.3,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.0,
  );

  static const TextStyle tabularDataLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 48.0,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle tabularDataMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle tabularDataSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13.0,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

class AppTheme {
  static const Color lightBackground = AppColors.lightBackground;
  static const Color darkBackground = AppColors.darkBackground;
  static const Color lightCard = AppColors.lightCard;
  static const Color darkCard = AppColors.darkCard;
  static const Color accentGreen = AppColors.successGreen;

  static Color secondaryText(bool isDark) =>
      isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

  static Color hairline(bool isDark) =>
      isDark ? AppColors.darkHairline : AppColors.lightHairline;

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.fontFamily,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBackground,
      colorScheme: const ColorScheme.light(
        surface: AppColors.lightCard,
        onSurface: AppColors.lightPrimaryText,
        primary: AppColors.blackPill,
        onPrimary: AppColors.whitePill,
        outline: AppColors.lightHairline,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightHairline,
        thickness: 0.5,
        space: 0.5,
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.fontFamily,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBackground,
      colorScheme: const ColorScheme.dark(
        surface: AppColors.darkCard,
        onSurface: AppColors.darkPrimaryText,
        primary: AppColors.whitePill,
        onPrimary: AppColors.blackPill,
        outline: AppColors.darkHairline,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkHairline,
        thickness: 0.5,
        space: 0.5,
      ),
    );
  }
}
