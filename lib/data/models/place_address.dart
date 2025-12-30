class PlaceAddress {
  final String streetNumber;
  final String route;
  final String administrativeAreaLevel2; // City/LGA
  final String administrativeAreaLevel1; // State
  final String neighborhood;
  final String country;
  final double latitude;
  final double longitude;

  PlaceAddress({
    required this.streetNumber,
    required this.route,
    required this.administrativeAreaLevel2,
    required this.administrativeAreaLevel1,
    required this.neighborhood,
    required this.country,
    required this.latitude,
    required this.longitude,
  });

  factory PlaceAddress.fromMap(Map<String, dynamic> map) {
    return PlaceAddress(
      streetNumber: map['streetNumber'] as String? ?? '',
      route: map['route'] as String? ?? '',
      administrativeAreaLevel2:
          map['administrativeAreaLevel2'] as String? ?? '',
      administrativeAreaLevel1:
          map['administrativeAreaLevel1'] as String? ?? '',
      neighborhood: map['neighborhood'] as String? ?? '',
      country: map['country'] as String? ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'streetNumber': streetNumber,
      'route': route,
      'administrativeAreaLevel2': administrativeAreaLevel2,
      'administrativeAreaLevel1': administrativeAreaLevel1,
      'neighborhood': neighborhood,
      'country': country,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  /// Format as human-readable address
  String get formattedAddress {
    final parts = <String>[];
    if (streetNumber.isNotEmpty) parts.add(streetNumber);
    if (route.isNotEmpty) parts.add(route);
    if (neighborhood.isNotEmpty) parts.add(neighborhood);
    if (administrativeAreaLevel2.isNotEmpty)
      parts.add(administrativeAreaLevel2);
    if (administrativeAreaLevel1.isNotEmpty)
      parts.add(administrativeAreaLevel1);
    if (country.isNotEmpty) parts.add(country);
    return parts.join(', ');
  }
}
