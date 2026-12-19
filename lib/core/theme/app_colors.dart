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
