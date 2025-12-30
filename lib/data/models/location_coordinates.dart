class LocationCoordinates {
  final double latitude;
  final double longitude;
  final double accuracy;
  final double altitude;
  final double? altitudeAccuracy;
  final double heading;
  final double speed;
  final double timestamp;
  final bool? isFromMockProvider;

  LocationCoordinates({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.altitude,
    this.altitudeAccuracy,
    required this.heading,
    required this.speed,
    required this.timestamp,
    this.isFromMockProvider,
  });

  factory LocationCoordinates.fromMap(Map<dynamic, dynamic> m) {
    return LocationCoordinates(
      latitude: (m['latitude'] as num).toDouble(),
      longitude: (m['longitude'] as num).toDouble(),
      accuracy: (m['accuracy'] as num).toDouble(),
      altitude: (m['altitude'] as num).toDouble(),
      altitudeAccuracy: m['altitudeAccuracy'] != null
          ? (m['altitudeAccuracy'] as num).toDouble()
          : null,
      heading: (m['heading'] as num).toDouble(),
      speed: (m['speed'] as num).toDouble(),
      timestamp: (m['timestamp'] as num).toDouble(),
      isFromMockProvider: m['isFromMockProvider'] as bool?,
    );
  }
}
