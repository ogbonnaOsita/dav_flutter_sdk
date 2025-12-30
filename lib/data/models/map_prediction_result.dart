import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapPredictionResult {
  final String description;
  final String placeId;
  final bool isCoordinate;
  final LatLng? coordinates;

  MapPredictionResult({
    required this.description,
    required this.placeId,
    this.isCoordinate = false,
    this.coordinates,
  });

  factory MapPredictionResult.fromJson(Map<String, dynamic> json) {
    return MapPredictionResult(
      description: json['description'],
      placeId: json['place_id'],
    );
  }
}
