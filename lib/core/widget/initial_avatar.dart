import 'package:classtrack/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Circular badge showing the uppercase initial of a class or user name.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({
    super.key,
    required this.name,
    this.radius = 22,
    this.fontSize = 16,
    this.fallback = '?',
  });

  final String name;
  final double radius;
  final double fontSize;
  final String fallback;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? fallback : trimmed[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.softBlue,
      child: Text(
        initial,
        style: TextStyle(
          color: AppColors.primary,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
