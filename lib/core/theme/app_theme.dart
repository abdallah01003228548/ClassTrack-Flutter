import 'package:flutter/material.dart';

/// ClassTrack colour palette.
///
/// Screens and widgets should reference these constants (or the theme)
/// instead of hard-coding colours, so the whole app stays consistent.
abstract final class AppColors {
  /// Page background.
  static const Color bg = Color(0xFFF7F9FC);

  /// Card / sheet background.
  static const Color surface = Color(0xFFFFFFFF);

  /// Headings and app-bar accents.
  static const Color navy = Color(0xFF16324F);

  /// Main actions and links.
  static const Color primary = Color(0xFF2563EB);

  /// Secondary accent (quiz mode, highlights).
  static const Color teal = Color(0xFF0F766E);

  /// Present / accepted states.
  static const Color success = Color(0xFF15803D);

  /// Expiring / attention states.
  static const Color warning = Color(0xFFB45309);

  /// Rejected / error states.
  static const Color error = Color(0xFFB91C1C);

  /// Primary text.
  static const Color text = Color(0xFF172033);

  /// Secondary text.
  static const Color muted = Color(0xFF5B6B82);

  /// Card and input outlines.
  static const Color border = Color(0xFFDCE3EE);

  /// Tinted backgrounds for banners, chips and selected states.
  static const Color softBlue = Color(0xFFE3ECFD);
  static const Color softGreen = Color(0xFFE2F2E6);
  static const Color softAmber = Color(0xFFFBF0DA);
  static const Color softRed = Color(0xFFFBE7E7);
}

/// Builds the app-wide Material 3 theme from [AppColors].
///
/// Cards use a 16px radius, controls 12px, and buttons/inputs are at
/// least 54px tall so touch targets stay comfortable (>= 48px).
ThemeData buildAppTheme() {
  const ColorScheme colorScheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.surface,
    primaryContainer: AppColors.softBlue,
    onPrimaryContainer: AppColors.navy,
    secondary: AppColors.teal,
    onSecondary: AppColors.surface,
    secondaryContainer: AppColors.softGreen,
    onSecondaryContainer: AppColors.navy,
    error: AppColors.error,
    onError: AppColors.surface,
    errorContainer: AppColors.softRed,
    onErrorContainer: AppColors.error,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
  );

  final BorderRadius controlRadius = BorderRadius.circular(12);
  final RoundedRectangleBorder controlShape = RoundedRectangleBorder(
    borderRadius: controlRadius,
  );

  const TextTheme textTheme = TextTheme(
    headlineMedium: TextStyle(
      color: AppColors.navy,
      fontSize: 28,
      fontWeight: FontWeight.w700,
    ),
    headlineSmall: TextStyle(
      color: AppColors.navy,
      fontSize: 22,
      fontWeight: FontWeight.w700,
    ),
    titleLarge: TextStyle(
      color: AppColors.text,
      fontSize: 20,
      fontWeight: FontWeight.w700,
    ),
    titleMedium: TextStyle(
      color: AppColors.text,
      fontSize: 16,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: TextStyle(color: AppColors.text, fontSize: 16),
    bodyMedium: TextStyle(color: AppColors.text, fontSize: 14),
    bodySmall: TextStyle(color: AppColors.muted, fontSize: 12),
    labelLarge: TextStyle(
      color: AppColors.text,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    ),
  );

  OutlineInputBorder inputBorder(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: controlRadius,
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.bg,
    textTheme: textTheme,
    appBarTheme: const AppBarThemeData(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.navy,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColors.navy,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: controlShape,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        elevation: 0,
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: controlShape,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: controlShape,
        side: const BorderSide(color: AppColors.border),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(48, 48),
        shape: controlShape,
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: AppColors.muted),
      labelStyle: const TextStyle(color: AppColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: inputBorder(AppColors.border),
      enabledBorder: inputBorder(AppColors.border),
      focusedBorder: inputBorder(AppColors.primary, 1.6),
      errorBorder: inputBorder(AppColors.error),
      focusedErrorBorder: inputBorder(AppColors.error, 1.6),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.softBlue,
      elevation: 0,
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
        (Set<WidgetState> states) => TextStyle(
          color: states.contains(WidgetState.selected)
              ? AppColors.navy
              : AppColors.muted,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
        (Set<WidgetState> states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.muted,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.muted,
        selectedBackgroundColor: AppColors.softBlue,
        selectedForegroundColor: AppColors.navy,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: AppColors.border),
        shape: controlShape,
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.softBlue,
      labelStyle: const TextStyle(
        color: AppColors.navy,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.primary,
      thumbColor: AppColors.primary,
      inactiveTrackColor: AppColors.border,
      valueIndicatorColor: AppColors.navy,
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color>(
        (Set<WidgetState> states) => states.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.muted,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.border,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.navy,
      contentTextStyle: const TextStyle(color: AppColors.surface),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: controlRadius),
    ),
    iconTheme: const IconThemeData(color: AppColors.muted),
  );
}
