import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapScreenConfig {
  final bool? showFirstTimeDialog;
  final bool? showWidgetsBorder;
  final bool? showAppBar;

  // Behavior Customization
  final double initialZoom;
  final bool enableSatelliteView;
  final bool enableHybidView;
  final List<String> supportedCountries;

  // Strings Customization
  final String? titleText;
  final String? searchHintText;
  final String? confirmButtonText;

  // Validation Customization
  final bool Function(LatLng)? locationValidator;

  const MapScreenConfig({
    this.showAppBar = true,
    this.showFirstTimeDialog,
    this.initialZoom = 15.0,
    this.enableSatelliteView = true,
    this.enableHybidView = true,
    this.supportedCountries = const ['NG'],
    this.titleText,
    this.searchHintText,
    this.confirmButtonText,
    this.locationValidator,
    this.showWidgetsBorder = true,
  });

  Map<String, dynamic> toJson() => {
        'showAppBar': showAppBar,
        'showFirstTimeDialog': showFirstTimeDialog,
        'initialZoom': initialZoom,
        'enableSatelliteView': enableSatelliteView,
        'enableTerrainView': enableHybidView,
        'supportedCountries': supportedCountries,
        'titleText': titleText,
        'searchHintText': searchHintText,
        'confirmButtonText': confirmButtonText,
        'locationValidator': locationValidator,
        'showWidgetsBorder': showWidgetsBorder,
      };

  factory MapScreenConfig.fromJson(Map<String, dynamic> json) {
    return MapScreenConfig(
      showAppBar: json['showAppBar'],
      showFirstTimeDialog: json['showFirstTimeDialog'],
      initialZoom: json['initialZoom'],
      enableSatelliteView: json['enableSatelliteView'],
      enableHybidView: json['enableTerrainView'],
      supportedCountries:
          (json['supportedCountries'] as List?)?.cast<String>() ?? const [],
      titleText: json['titleText'],
      searchHintText: json['searchHintText'],
      confirmButtonText: json['confirmButtonText'],
      locationValidator: json['locationValidator'],
      showWidgetsBorder: json['showWidgetsBorder'],
    );
  }
}
