import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:flutter/material.dart';

/// Shared connection-failure card with a Retry action (NFR3).
class NetworkErrorCard extends StatelessWidget {
  const NetworkErrorCard({
    super.key,
    required this.title,
    required this.onRetry,
  });

  final String title;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return StateCard(
      icon: Icons.wifi_off_outlined,
      title: title,
      message: 'Check your internet connection, then try again.',
      actionLabel: 'Retry',
      onAction: onRetry,
      color: AppColors.error,
    );
  }
}

/// Shared recovery card for [LocationException] errors across attendance
/// screens (NFR3 + P8).
class LocationErrorCard extends StatelessWidget {
  const LocationErrorCard({
    super.key,
    required this.error,
    required this.onOpenLocationSettings,
    required this.onOpenAppSettings,
    required this.onRetry,
    this.retryLabel = 'Allow location',
  });

  final LocationException error;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    switch (error.kind) {
      case LocationErrorKind.serviceOff:
        return StateCard(
          icon: Icons.location_off_outlined,
          title: 'Location is off',
          message: error.message,
          actionLabel: 'Open location settings',
          onAction: onOpenLocationSettings,
          color: AppColors.warning,
        );
      case LocationErrorKind.deniedForever:
        return StateCard(
          icon: Icons.location_disabled_outlined,
          title: 'Location permission needed',
          message: error.message,
          actionLabel: 'Open app settings',
          onAction: onOpenAppSettings,
          color: AppColors.error,
        );
      case LocationErrorKind.mocked:
        return StateCard(
          icon: Icons.gpp_bad_outlined,
          title: 'Mock GPS detected',
          message: error.message,
          actionLabel: 'Try again',
          onAction: onRetry,
          color: AppColors.error,
        );
      case LocationErrorKind.denied:
      case LocationErrorKind.unknown:
        return StateCard(
          icon: Icons.location_on_outlined,
          title: 'Location permission needed',
          message: error.message,
          actionLabel: retryLabel,
          onAction: onRetry,
          color: AppColors.warning,
        );
    }
  }
}
