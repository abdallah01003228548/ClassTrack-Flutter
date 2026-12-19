/// A plain latitude/longitude pair.
///
/// Used instead of a plugin or Firestore geo type so the models,
/// view models and attendance rules stay independent of any package.
class GeoPointData {
  const GeoPointData({
    required this.lat,
    required this.lng,
    this.altitude = 0.0,
  });

  final double lat;
  final double lng;
  final double altitude;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeoPointData &&
          other.lat == lat &&
          other.lng == lng &&
          other.altitude == altitude;

  @override
  int get hashCode => Object.hash(lat, lng, altitude);

  @override
  String toString() =>
      'GeoPointData(lat: $lat, lng: $lng, altitude: $altitude)';
}
