import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/feature/attendance/data/model/geo_point_dto.dart';
import 'package:classtrack/feature/attendance/domain/repo/location_repo_interface.dart';

/// Device location access.
///
/// Failures are reported as [LocationException] with a
/// [LocationErrorKind] so the UI can show the right recovery action
/// (turn location on, allow permission, or open app settings).
/// [LocationRepository] backed by the `geolocator` plugin.
class GeolocatorLocationRepository implements LocationRepository {
  const GeolocatorLocationRepository();

  @override
  Future<GeoPointData> getCurrentLocation() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationException(
        'Location is turned off. Turn on device location and try again.',
        kind: LocationErrorKind.serviceOff,
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Location permission is permanently denied. '
        'Allow location for ClassTrack in your app settings.',
        kind: LocationErrorKind.deniedForever,
      );
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      throw const LocationException(
        'Location permission is needed to prove you are in class. '
        'Allow location and try again.',
        kind: LocationErrorKind.denied,
      );
    }

    try {
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (position.isMocked) {
        throw const LocationException(
          'Mock or fake GPS location detected. Disable mock location apps '
          'and try again.',
          kind: LocationErrorKind.mocked,
        );
      }
      return GeoPointData(
        lat: position.latitude,
        lng: position.longitude,
        altitude: position.altitude,
      );
    } on LocationServiceDisabledException {
      throw const LocationException(
        'Location is turned off. Turn on device location and try again.',
        kind: LocationErrorKind.serviceOff,
      );
    } on PermissionDeniedException {
      throw const LocationException(
        'Location permission is needed to prove you are in class. '
        'Allow location and try again.',
        kind: LocationErrorKind.denied,
      );
    } on TimeoutException {
      throw const LocationException(
        'Could not get your location in time. '
        'Move to an open area and try again.',
        kind: LocationErrorKind.unknown,
      );
    }
  }

  @override
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  @override
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }
}
