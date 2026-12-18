/// A plain latitude/longitude pair.
///
/// Used instead of a plugin or Firestore geo type so the models,
/// view models and attendance rules stay independent of any package.
class GeoPointData {
  const GeoPointData({required this.lat, required this.lng});

  final double lat;
  final double lng;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeoPointData && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoPointData(lat: $lat, lng: $lng)';
}
