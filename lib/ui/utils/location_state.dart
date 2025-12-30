import 'package:dav_flutter_sdk/data/models/place_address.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class LocationState {
  static final LocationState _instance = LocationState._internal();

  factory LocationState() {
    return _instance;
  }

  LocationState._internal();

  PlaceAddress? selectedLocation;
  LatLng? selectedCoordinates;

  void updateLocation({
    required PlaceAddress location,
    required LatLng coordinates,
  }) {
    selectedLocation = location;
    selectedCoordinates = coordinates;
  }

  void clear() {
    selectedLocation = null;
    selectedCoordinates = null;
  }
}
