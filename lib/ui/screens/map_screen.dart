import 'dart:async';
// import 'dart:convert';

import 'package:dav_flutter_sdk/core/utils/app_exceptions.dart';
import 'package:dav_flutter_sdk/data/models/location_coordinates.dart';
import 'package:dav_flutter_sdk/data/models/place_address.dart';
import 'package:dav_flutter_sdk/dav_flutter_sdk_platform_interface.dart';
import 'package:dav_flutter_sdk/ui/screens/address_and_document_screen.dart';
import 'package:dav_flutter_sdk/ui/utils/location_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:dav_flutter_sdk/config.dart';
import 'package:dav_flutter_sdk/core/initialization.dart';
import 'package:dav_flutter_sdk/ui/utils/theme_provider.dart';
import 'package:dav_flutter_sdk/constant/configurations/theme_extension.dart';
import 'package:dav_flutter_sdk/ui/widgets/error_dialog.dart';
import 'package:dav_flutter_sdk/ui/widgets/primary_button.dart';
import 'package:dav_flutter_sdk/data/models/map_prediction_result.dart';
import 'package:dav_flutter_sdk/ui/widgets/map/prediction_item.dart';
// HTTP removed: autocomplete and geocoding now go through native platform

class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with WidgetsBindingObserver {
  // final ClientConfig _config = InitializationManager.getClientConfig();
  final DavFlutterSdkPlatform _davSdk = DavFlutterSdkPlatform.instance;
  final MapScreenConfig _mapScreenConfig =
      InitializationManager.getMapScreenConfig();
  // Controllers
  late final TextEditingController _searchController;
  GoogleMapController? _mapController;

  // Map state
  late final ValueNotifier<LatLng?> _selectedLatLng;
  late final ValueNotifier<String?> _selectedAddress;
  late final ValueNotifier<Set<Marker>> _markers;
  late final ValueNotifier<bool> _isLoading;
  late final ValueNotifier<MapType> _currentMapType;
  late final ValueNotifier<bool> _isMapTypeExpanded;
  late final ValueNotifier<double> _currentZoom;

  // Cache
  PlaceAddress? _selectedLocation;
  String? _lightMapStyle;
  String? _darkMapStyle;
  Timer? _debounceTimer;
  List<MapPredictionResult> _predictions = [];
  bool _showAutocomplete = false;
  bool _isFetchingAddress = false;

  final _locationState = LocationState();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _locationState.clear();
    WidgetsBinding.instance.addObserver(this);
    _initializeState();
    _loadMapStyles();
    _initializeLocation();
  }

  void _initializeState() {
    _searchController = TextEditingController();
    _selectedLatLng = ValueNotifier(null);
    _selectedAddress = ValueNotifier(null);
    _markers = ValueNotifier({});
    _isLoading = ValueNotifier(false);
    _currentMapType = ValueNotifier(MapType.normal);
    _isMapTypeExpanded = ValueNotifier(false);
    _currentZoom = ValueNotifier(_mapScreenConfig.initialZoom);
  }

  Future<LocationCoordinates> _getCurrentPosition() async {
    final hasPermission = await _davSdk.checkPermissionsNative();
    if (!hasPermission.location.locationServicesEnabled) {
      throw MapException('Location services are disabled');
    }
    if (!hasPermission.location.hasBackgroundLocation &&
        !hasPermission.location.hasBasicLocation) {
      throw MapException('Location permission denied');
    }

    try {
      return await _davSdk.getCurrentLocationNative();
    } catch (e) {
      throw MapException('Failed to get current location');
    }
  }

  //>>>>>>>>>>>>>>> BEGIN MAP SEARCH FIELD FUNCTIONS <<<<<<<<<<<<<<<<<<//

  String buildAddress(PlaceAddress address) {
    final buffer = StringBuffer();

    _addPart(buffer, address.streetNumber, addComma: false);
    _addPart(buffer, address.route, addComma: true);
    _addPart(buffer, address.administrativeAreaLevel2, addComma: true);
    _addPart(buffer, address.administrativeAreaLevel1, addComma: true);
    _addPart(buffer, address.country, addComma: false);

    return buffer.toString().trim();
  }

  void _addPart(StringBuffer buffer, String? part, {required bool addComma}) {
    if (part != null && part.isNotEmpty) {
      if (buffer.isNotEmpty) {
        buffer.write(' '); // Add space
      }
      buffer.write(part);
      if (addComma && buffer.isNotEmpty) {
        buffer.write(',');
      }
    }
  }

  Future<void> _updateSearchFieldText(LatLng latLng) async {
    final address = await DavFlutterSdkPlatform.reverseGeocode(
        latitude: latLng.latitude, longitude: latLng.longitude);
    _searchController.text = buildAddress(address);
  }

  void _hideAutocomplete() {
    setState(() {
      _showAutocomplete = false;
      _predictions = [];
    });
  }

  LatLng? _parseLatLng(String input) {
    try {
      List<String> parts = input.split(',').map((e) => e.trim()).toList();
      double lat = double.parse(parts[0]);
      double lng = double.parse(parts[1]);

      if (lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180) {
        return LatLng(lat, lng);
      }
    } catch (e) {
      print('Error parsing coordinates: $e');
    }
    return null;
  }

  bool _isLatLng(String input) {
    RegExp latLngRegex = RegExp(r'^-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?$');
    return latLngRegex.hasMatch(input);
  }

  Future<void> _handleSearch() async {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();

    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      String searchTerm = _searchController.text.trim();

      if (searchTerm.isEmpty) {
        setState(() {
          _showAutocomplete = false;
          _predictions = [];
        });
        return;
      }

      // Get supported countries, default to ['NG'] if empty
      final List<String> countries = _mapScreenConfig.supportedCountries.isEmpty
          ? ['NG']
          : _mapScreenConfig.supportedCountries;

      // Country filter is passed to native as a list of country codes

      // Handle coordinate input
      if (_isLatLng(searchTerm)) {
        LatLng? coordinates = _parseLatLng(searchTerm);

        if (coordinates != null) {
          try {
            try {
              final place = await DavFlutterSdkPlatform.reverseGeocode(
                  latitude: coordinates.latitude,
                  longitude: coordinates.longitude);
              setState(() {
                _predictions = [
                  MapPredictionResult(
                    description: buildAddress(place),
                    placeId:
                        'latlng:${coordinates.latitude},${coordinates.longitude}',
                    isCoordinate: true,
                    coordinates: coordinates,
                  )
                ];
                _showAutocomplete = true;
              });
            } catch (e) {
              debugPrint('Reverse geocode failed: $e');
            }
          } catch (e) {
            debugPrint('Error getting place details: $e');
          }
          return;
        }
      }

      // Regular place search with country filter
      try {
        final predictions = await DavFlutterSdkPlatform.placeAutocomplete(
          input: searchTerm,
          countries: countries,
        );
        setState(() {
          _predictions = predictions
              .map((p) => MapPredictionResult(
                    description: p['description'] ?? '',
                    placeId: p['placeId'] ?? '',
                  ))
              .toList();
          _showAutocomplete = _predictions.isNotEmpty;
        });
      } catch (e) {
        debugPrint('Error during place search: $e');
      }
    });
  }

  void _gotoLocationByPlaceId(String placeId) async {
    final placeAddress =
        await DavFlutterSdkPlatform.getPlaceFromPlaceId(placeId);
    _updateMapLocation(LatLng(placeAddress.latitude, placeAddress.longitude),
        fromSearch: true);
  }

//>>>>>>>>>>>>>>>>> END MAP SEARCH FIELD FUNCTIONS <<<<<<<<<<<<<<<<<//

//>>>>>>>>>>>>>>>>> START MAP SCREEN DISPLAY FUNCTIONS <<<<<<<<<<<<<//

  Future<void> _loadMapStyles() async {
    try {
      _darkMapStyle = await DefaultAssetBundle.of(context).loadString(
        'packages/dav_flutter_sdk/assets/map_styles/dark_map_style.json',
      );
      _lightMapStyle = await DefaultAssetBundle.of(context).loadString(
        'packages/dav_flutter_sdk/assets/map_styles/light_map_style.json',
      );
    } catch (e) {
      debugPrint('Failed to load map styles: $e');
    }
  }

  Future<void> _initializeLocation() async {
    _isLoading.value = true;
    try {
      final position = await _getCurrentPosition();
      final latLng = LatLng(position.latitude, position.longitude);

      if (!mounted) return;

      _selectedLatLng.value = latLng;
      await _updateCamera(latLng);
    } on MapException catch (e) {
      _showErrorDialog(e.toString());
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> _updateMapLocation(LatLng latLng,
      {bool fromSearch = false}) async {
    if (!mounted) return;

    _selectedLatLng.value = latLng;
    _markers.value = {
      Marker(
        markerId: const MarkerId('selected-location'),
        position: latLng,
        draggable: true,
        onDragEnd: _updateMapLocation,
      ),
    };

    if (!fromSearch) {
      await _updateSearchFieldText(latLng);
    }

    if (_showAutocomplete) {
      _hideAutocomplete();
    }

    await _updateCamera(latLng);
    await _updateAddress(latLng);
  }

  Future<void> _updateCamera(LatLng target) async {
    await _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: target, zoom: _currentZoom.value),
      ),
    );
  }

  Future<void> _updateAddress(LatLng location) async {
    setState(() {
      _isFetchingAddress = true;
    });

    try {
      final placeAddress = await DavFlutterSdkPlatform.reverseGeocode(
          latitude: location.latitude, longitude: location.longitude);
      _selectedLocation = placeAddress;
      _selectedAddress.value = _formatAddress(placeAddress);
    } catch (e) {
      debugPrint('Error fetching address: $e');
    } finally {
      setState(() {
        _isFetchingAddress = false;
      });
    }
  }

  String _formatAddress(PlaceAddress placeAddress) {
    return [
      placeAddress.streetNumber,
      placeAddress.route,
      placeAddress.administrativeAreaLevel2,
      placeAddress.administrativeAreaLevel1,
      placeAddress.neighborhood,
    ].where((element) => (element).isNotEmpty).join(', ');
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => ErrorDialog(message: message),
    );
  }

  void _toggleMapType() {
    _isMapTypeExpanded.value = !_isMapTypeExpanded.value;
  }

  void _zoomIn() {
    if (_mapController != null && _selectedLatLng.value != null) {
      _currentZoom.value += 1;
      _updateCamera(_selectedLatLng.value!);
    }
  }

  void _zoomOut() {
    if (_mapController != null && _selectedLatLng.value != null) {
      _currentZoom.value -= 1;
      _updateCamera(_selectedLatLng.value!);
    }
  }

  void _goToCurrentLocation() async {
    try {
      final position = await _davSdk.getCurrentLocationNative();
      final latLng = LatLng(position.latitude, position.longitude);
      await _updateMapLocation(latLng);
      await _updateSearchFieldText(latLng);
    } catch (e) {
      _showErrorDialog('Could not get current location.');
    }
  }

//>>>>>>>>>>>>>>>>> END MAP SCREEN DISPLAY FUNCTIONS <<<<<<<<<<<<<//
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _mapController?.dispose();
    _debounceTimer?.cancel();

    _selectedLatLng.dispose();
    _selectedAddress.dispose();
    _markers.dispose();
    _isLoading.dispose();
    _currentMapType.dispose();
    _isMapTypeExpanded.dispose();
    _currentZoom.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _mapScreenConfig.showWidgetsBorder == true
          ? AppBar(
              backgroundColor: context.pluginTheme.appBarBackground,
              foregroundColor: context.pluginTheme.appBarForeground,
              title: Text(
                _mapScreenConfig.titleText ?? 'Select Address',
                style: TextStyle(color: context.pluginTheme.appBarForeground),
              ),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            )
          : null,
      backgroundColor: context.pluginTheme.background,
      body: ValueListenableBuilder<bool>(
        valueListenable: _isLoading,
        builder: (context, isLoading, child) {
          return isLoading
              ? Center(
                  child: CircularProgressIndicator(
                  backgroundColor: context.pluginTheme.background,
                  color: context.pluginTheme.primary,
                ))
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildMap(),
                    SafeArea(
                      top: true,
                      bottom: false,
                      left: false,
                      right: false,
                      child: Stack(
                        children: [
                          _buildMapTypeSelector(),
                          _buildCurrentLocationButton(),
                          _buildConfirmButton(),
                          _buildSearchBar(),
                        ],
                      ),
                    ),
                  ],
                );
        },
      ),
    );
  }

  //>>>>>>>>>>>>>>> START BUILD WIDGETS <<<<<<<<<<<<<<//

  Widget _buildMap() {
    return ValueListenableBuilder<LatLng?>(
      valueListenable: _selectedLatLng,
      builder: (context, selectedLatLng, child) {
        return ValueListenableBuilder<MapType>(
          valueListenable: _currentMapType,
          builder: (context, currentMapType, child) {
            return ValueListenableBuilder<Set<Marker>>(
              valueListenable: _markers,
              builder: (context, markers, child) {
                return GoogleMap(
                  style: Theme.of(context).brightness == Brightness.dark
                      ? _darkMapStyle
                      : _lightMapStyle,
                  initialCameraPosition: CameraPosition(
                    target:
                        selectedLatLng ?? const LatLng(6.5957713, 3.3370788),
                    zoom: _currentZoom.value,
                  ),
                  onMapCreated: (controler) => _mapController = controler,
                  onTap: _updateMapLocation,
                  markers: markers,
                  mapType: currentMapType,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildSearchBar() {
    final backgroundColor = context.pluginTheme.background;
    return Positioned(
      top: 16,
      left: 16,
      right: 16,
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 10,
                  spreadRadius: 1,
                  offset: Offset(0, 2),
                ),
              ],
              color: context.pluginTheme.background,
              border: _mapScreenConfig.showWidgetsBorder == true
                  ? Border.all(
                      color: context.pluginTheme.primary ?? Colors.black54)
                  : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (text) {
                _handleSearch();
              },
              decoration: InputDecoration(
                hintText:
                    _mapScreenConfig.searchHintText ?? "Enter your address",
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _handleSearch();
                        },
                      )
                    : null,
              ),
            ),
          ),
          if (_showAutocomplete)
            Container(
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade300),
                ),
                color: backgroundColor,
              ),
              // padding: const EdgeInsets.all(10),
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: _predictions.length,
                itemBuilder: (context, index) {
                  final prediction = _predictions[index];
                  return PredictionItem(
                    onTap: () {
                      if (prediction.isCoordinate &&
                          prediction.coordinates != null) {
                        _searchController.text = prediction.description;
                        _searchController.selection =
                            TextSelection.fromPosition(
                          TextPosition(offset: prediction.description.length),
                        );
                        _updateMapLocation(prediction.coordinates!,
                            fromSearch: true);
                        _hideAutocomplete();
                      } else {
                        _searchController.text = prediction.description;
                        _searchController.selection =
                            TextSelection.fromPosition(
                          TextPosition(offset: prediction.description.length),
                        );
                        _gotoLocationByPlaceId(prediction.placeId);
                        _hideAutocomplete();
                      }
                    },
                    prediction: prediction,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMapTypeSelector() {
    return Positioned(
      top: 80,
      right: 16,
      child: ValueListenableBuilder<bool>(
        valueListenable: _isMapTypeExpanded,
        builder: (context, isExpanded, child) {
          return Column(
            children: [
              if (isExpanded) ...[
                _buildMapTypeButton(Icons.map, 'Normal', MapType.normal),
                if (_mapScreenConfig.enableSatelliteView)
                  _buildMapTypeButton(
                      Icons.satellite, 'Satellite', MapType.satellite),
                if (_mapScreenConfig.enableHybidView)
                  _buildMapTypeButton(Icons.terrain, 'Hybrid', MapType.hybrid),
              ],
              FloatingActionButton(
                mini: true,
                heroTag: "change_map_type",
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: _mapScreenConfig.showWidgetsBorder == true
                      ? BorderSide(
                          color: context.pluginTheme.primary ?? Colors.white)
                      : BorderSide.none,
                ),
                onPressed: _toggleMapType,
                backgroundColor: context.pluginTheme.mapZoomTypeBackground,
                foregroundColor: context.pluginTheme.mapZoomTypeForeground,
                child: Icon(
                  isExpanded ? Icons.close : CupertinoIcons.square_stack_3d_up,
                  size: 24,
                ),
              ),
              const SizedBox(height: 12),
              FloatingActionButton(
                mini: true,
                heroTag: "zoom_in",
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: _mapScreenConfig.showWidgetsBorder == true
                      ? BorderSide(
                          color: context.pluginTheme.mapZoomTypeOutline ??
                              Colors.white,
                        )
                      : BorderSide.none,
                ),
                onPressed: _zoomIn,
                backgroundColor: context.pluginTheme.mapZoomTypeBackground,
                foregroundColor: context.pluginTheme.mapZoomTypeForeground,
                child: const Icon(CupertinoIcons.zoom_in, size: 24),
              ),
              const SizedBox(height: 8),
              FloatingActionButton(
                mini: true,
                heroTag: "zoom_out",
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: _mapScreenConfig.showWidgetsBorder == true
                      ? BorderSide(
                          color: context.pluginTheme.mapZoomTypeOutline ??
                              Colors.white,
                        )
                      : BorderSide.none,
                ),
                onPressed: _zoomOut,
                backgroundColor: context.pluginTheme.mapZoomTypeBackground,
                foregroundColor: context.pluginTheme.mapZoomTypeForeground,
                child: const Icon(CupertinoIcons.zoom_out, size: 24),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCurrentLocationButton() {
    return Positioned(
      bottom: 120,
      right: 16,
      child: FloatingActionButton(
        heroTag: "current_location",
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: context.pluginTheme.primary ?? Colors.white,
          ),
        ),
        onPressed: _goToCurrentLocation,
        backgroundColor: context.pluginTheme.primary,
        foregroundColor: context.getTextColor(),
        child: const Icon(Icons.my_location, size: 30),
      ),
    );
  }

  Widget _buildConfirmButton() {
    return Positioned(
      bottom: 40,
      left: 16,
      right: 16,
      child: ValueListenableBuilder<String?>(
        valueListenable: _selectedAddress,
        builder: (context, selectedAddress, child) {
          return PrimaryButton(
            isLoading: _isSubmitting,
            onPressed: (selectedAddress == null ||
                    selectedAddress.isEmpty ||
                    _isFetchingAddress)
                ? null
                : () async {
                    if (_isSubmitting) return;

                    setState(() {
                      _isSubmitting = true;
                    });

                    try {
                      _locationState.updateLocation(
                          location: _selectedLocation!,
                          coordinates: _selectedLatLng.value!);

                      await Navigator.of(context).push(
                        // Use await
                        MaterialPageRoute(
                          builder: (context) => ThemeProvider(
                            config: InitializationManager.configuration,
                            child: AddressAndDocumentScreen(
                              selectedCoordinates: _selectedLatLng.value!,
                              selectedLocation: _selectedLocation!,
                            ),
                          ),
                        ),
                      );
                    } finally {
                      setState(() {
                        _isSubmitting = false;
                      });
                    }
                  },
            text: _isFetchingAddress
                ? "Fetching Address..."
                : _mapScreenConfig.confirmButtonText ?? "Confirm Address",
            customChild: _isFetchingAddress
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Fetching Address...",
                        style: TextStyle(
                          color: context.getTextColor(),
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            context.pluginTheme.solidBtnForeground!,
                          ),
                        ),
                      ),
                    ],
                  )
                : null,
          );
        },
      ),
    );
  }

  Widget _buildMapTypeButton(IconData icon, String label, MapType mapType) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8.0),
      child: FloatingActionButton(
        mini: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: _mapScreenConfig.showWidgetsBorder == true
              ? BorderSide(
                  color: context.pluginTheme.primary ??
                      Colors.white.withAlpha(128),
                )
              : BorderSide.none,
        ),
        foregroundColor: Theme.of(context).brightness == Brightness.light
            ? context.pluginTheme.primary?.withAlpha(128)
            : context.pluginTheme.onBackground?.withAlpha(128),
        onPressed: () {
          _currentMapType.value = mapType;
          _isMapTypeExpanded.value = false;
        },
        backgroundColor: context.pluginTheme.background,
        heroTag: label,
        child: Icon(icon, size: 24),
      ),
    );
  }

//>>>>>>>>>>>>>>>>>> END BUILD WIDGETS <<<<<<<<<<<<<<<//
}
