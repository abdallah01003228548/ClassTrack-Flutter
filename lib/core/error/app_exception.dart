/// An error with a message that is safe and helpful to show to the user.
///
/// Repositories translate Firebase / plugin errors into [AppException]s so
/// view models and widgets never have to know about error codes.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Why obtaining the device location failed, so the UI can offer the
/// right recovery action (turn location on, allow permission, or open
/// the app settings).
enum LocationErrorKind {
  /// Device location services are switched off.
  serviceOff,

  /// The user denied the permission request; it can be asked again.
  denied,

  /// Permission is permanently denied; only app settings can fix it.
  deniedForever,

  /// A mock/fake GPS provider was detected on the device.
  mocked,

  /// Timeout or any other unexpected location failure.
  unknown,
}

/// Location failure carrying a [LocationErrorKind] for the UI.
class LocationException extends AppException {
  const LocationException(
    super.message, {
    this.kind = LocationErrorKind.unknown,
  });

  final LocationErrorKind kind;
}
