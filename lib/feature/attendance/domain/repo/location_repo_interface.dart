import 'package:classtrack/feature/attendance/data/model/geo_point_dto.dart';

/// Device location access.
///
/// Failures are reported as [LocationException] with a
/// [LocationErrorKind] so the UI can show the right recovery action
/// (turn location on, allow permission, or open app settings).
abstract class LocationRepository {
  /// Current device position at high accuracy.
  ///
  /// Throws [LocationException] when location services are off,
  /// permission is denied, or no fix arrives within 15 seconds.
  Future<GeoPointData> getCurrentLocation();

  /// Opens the device location-services settings.
  Future<void> openLocationSettings();

  /// Opens this app's system settings page (for permanently denied
  /// permission).
  Future<void> openAppSettings();
}
