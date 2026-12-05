import 'package:flutter/material.dart';

abstract final class AppColors {
  static const deepBlue = Color(0xFF1F4E79);
  static const corporateBlue = Color(0xFF5B9BD5);
  static const softGray = Color(0xFFF5F7FA);
  static const white = Color(0xFFFFFFFF);
  static const charcoal = Color(0xFF1F2937);
  static const green = Color(0xFF2E7D32);
  static const red = Color(0xFFD32F2F);

  static const lightMainBackground = Color(0xFFF6F6F6);
  static const lightCard = white;
  static const darkMainBackground = Color(0xFF171815);
  static const darkCard = Color(0xFF242424);
}

abstract final class AppTheme {
  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.corporateBlue,
    onPrimary: AppColors.charcoal,
    primaryContainer: AppColors.softGray,
    onPrimaryContainer: AppColors.deepBlue,
    secondary: AppColors.deepBlue,
    onSecondary: AppColors.white,
    error: AppColors.red,
    onError: AppColors.white,
    surface: AppColors.lightCard,
    onSurface: AppColors.charcoal,
    surfaceContainerLow: AppColors.lightCard,
    surfaceContainer: AppColors.lightMainBackground,
    surfaceContainerHigh: AppColors.softGray,
    surfaceContainerHighest: AppColors.softGray,
    outline: AppColors.deepBlue,
    outlineVariant: AppColors.softGray,
    shadow: AppColors.charcoal,
    scrim: AppColors.charcoal,
    inverseSurface: AppColors.charcoal,
    onInverseSurface: AppColors.white,
    inversePrimary: AppColors.corporateBlue,
  );

  static final ThemeData light = _build(
    scheme: _lightScheme,
    background: AppColors.lightMainBackground,
    card: AppColors.lightCard,
    heading: AppColors.deepBlue,
  );

  static final ThemeData dark = _build(
    scheme: _lightScheme.copyWith(
      brightness: Brightness.dark,
      primaryContainer: AppColors.deepBlue,
      onPrimaryContainer: AppColors.white,
      surface: AppColors.darkCard,
      onSurface: AppColors.white,
      surfaceDim: AppColors.darkMainBackground,
      surfaceBright: AppColors.darkCard,
      surfaceContainerLowest: AppColors.darkMainBackground,
      surfaceContainerLow: AppColors.darkCard,
      surfaceContainer: AppColors.darkCard,
      surfaceContainerHigh: AppColors.darkCard,
      surfaceContainerHighest: AppColors.darkCard,
      onSurfaceVariant: AppColors.softGray,
      outline: AppColors.corporateBlue,
      outlineVariant: AppColors.charcoal,
      inverseSurface: AppColors.lightCard,
      onInverseSurface: AppColors.charcoal,
    ),
    background: AppColors.darkMainBackground,
    card: AppColors.darkCard,
    heading: AppColors.white,
  );

  static ThemeData _build({
    required ColorScheme scheme,
    required Color background,
    required Color card,
    required Color heading,
  }) {
    TextStyle type(
      double size,
      FontWeight weight, {
      double tracking = 0,
      double leading = 1.35,
      bool isHeading = false,
    }) => TextStyle(
      fontFamily: 'Inter',
      color: isHeading ? heading : scheme.onSurface,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: tracking,
      height: leading,
    );

    final textTheme = TextTheme(
      displayLarge: type(46, FontWeight.w700, tracking: -1.6, isHeading: true),
      displayMedium: type(38, FontWeight.w700, tracking: -1.2, isHeading: true),
      displaySmall: type(32, FontWeight.w700, tracking: -.9, isHeading: true),
      headlineLarge: type(28, FontWeight.w700, tracking: -.7, isHeading: true),
      headlineMedium: type(25, FontWeight.w700, tracking: -.6, isHeading: true),
      headlineSmall: type(22, FontWeight.w600, tracking: -.45, isHeading: true),
      titleLarge: type(21, FontWeight.w600, tracking: -.45, isHeading: true),
      titleMedium: type(16, FontWeight.w600, tracking: -.25),
      titleSmall: type(14, FontWeight.w600, tracking: -.15),
      bodyLarge: type(15, FontWeight.w500, leading: 1.5),
      bodyMedium: type(13, FontWeight.w500, leading: 1.45),
      bodySmall: type(12, FontWeight.w500, leading: 1.45),
      labelLarge: type(13, FontWeight.w600),
      labelMedium: type(12, FontWeight.w600),
      labelSmall: type(11, FontWeight.w600),
    );

    ButtonStyle button({bool filled = false, bool outlined = false}) =>
        ButtonStyle(
          animationDuration: const Duration(milliseconds: 165),
          splashFactory: NoSplash.splashFactory,
          elevation: const WidgetStatePropertyAll(0),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
          minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          ),
          backgroundColor: filled
              ? WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.disabled)) {
                    return scheme.onSurface.withValues(alpha: .08);
                  }
                  return AppColors.deepBlue;
                })
              : null,
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return scheme.onSurface.withValues(alpha: .42);
            }
            return filled
                ? AppColors.white
                : scheme.brightness == Brightness.dark
                ? scheme.primary
                : AppColors.deepBlue;
          }),
          side: outlined
              ? WidgetStateProperty.resolveWith((states) {
                  final active =
                      states.contains(WidgetState.focused) ||
                      states.contains(WidgetState.hovered);
                  return BorderSide(
                    color: active
                        ? scheme.primary
                        : scheme.onSurface.withValues(alpha: .22),
                  );
                })
              : null,
          overlayColor: WidgetStateProperty.resolveWith((states) {
            final ink = filled ? AppColors.white : scheme.primary;
            if (states.contains(WidgetState.pressed)) {
              return ink.withValues(alpha: .22);
            }
            if (states.contains(WidgetState.focused)) {
              return ink.withValues(alpha: .18);
            }
            if (states.contains(WidgetState.hovered)) {
              return ink.withValues(alpha: .12);
            }
            return Colors.transparent;
          }),
        );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: scheme.onSurface.withValues(alpha: 0.17)),
    );
    return ThemeData(
      colorScheme: scheme,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: background,
      cardColor: card,
      cardTheme: CardThemeData(color: card),
      splashFactory: NoSplash.splashFactory,
      filledButtonTheme: FilledButtonThemeData(style: button(filled: true)),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button(outlined: true),
      ),
      textButtonTheme: TextButtonThemeData(style: button()),
      iconButtonTheme: IconButtonThemeData(
        style: button().copyWith(
          padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
        ),
      ),
      appBarTheme: const AppBarThemeData(
        backgroundColor: AppColors.deepBlue,
        foregroundColor: AppColors.white,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: background,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 11,
          vertical: 10,
        ),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        disabledBorder: fieldBorder.copyWith(
          borderSide: BorderSide(
            color: scheme.onSurface.withValues(alpha: 0.10),
          ),
        ),
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: scheme.primary),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        hintStyle: TextStyle(
          color: scheme.onSurface.withValues(alpha: 0.60),
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      textTheme: textTheme,
    );
  }
}
