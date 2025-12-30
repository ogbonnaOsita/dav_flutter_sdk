import 'package:dav_flutter_sdk/data/enums/permissions.dart';

class LocationPermissionResult {
  final bool granted;
  final LocationPermissionStatus status;
  final bool canAskAgain;
  final String? error;

  const LocationPermissionResult({
    required this.granted,
    required this.status,
    required this.canAskAgain,
    this.error,
  });

  factory LocationPermissionResult.fromMap(Map<dynamic, dynamic> map) {
    return LocationPermissionResult(
      granted: map['granted'] as bool? ?? false,
      status: LocationPermissionStatus.fromString(
        map['status'] as String? ?? 'unknown',
      ),
      canAskAgain: map['canAskAgain'] as bool,
      error: map['error'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'granted': granted,
      'status': status.value,
      'canAskAgain': canAskAgain,
      if (error != null) 'error': error,
    };
  }

  @override
  String toString() {
    return 'LocationPermissionResult{'
        'granted: $granted, '
        'status: ${status.value}, '
        'canAskAgain: $canAskAgain, '
        'error: $error'
        '}';
  }

  /// Creates a copy with updated values
  LocationPermissionResult copyWith({
    bool? granted,
    LocationPermissionStatus? status,
    bool? canAskAgain,
    String? error,
  }) {
    return LocationPermissionResult(
      granted: granted ?? this.granted,
      status: status ?? this.status,
      canAskAgain: canAskAgain ?? this.canAskAgain,
      error: error ?? this.error,
    );
  }

  /// Check if permission is fully authorized (always or when in use)
  bool get isAuthorized =>
      status == LocationPermissionStatus.authorizedAlways ||
      status == LocationPermissionStatus.authorizedWhenInUse;

  /// Check if we can request permission again
  bool get shouldRequestAgain => canAskAgain;
}

class NotificationPermissionResult {
  final bool granted;
  final NotificationPermissionStatus status;
  final bool? alert;
  final bool? badge;
  final bool? sound;
  final bool? canAskAgain;
  final String? message;

  const NotificationPermissionResult({
    required this.granted,
    required this.status,
    this.alert,
    this.badge,
    this.sound,
    this.canAskAgain,
    this.message,
  });

  factory NotificationPermissionResult.fromMap(Map<dynamic, dynamic> map) {
    return NotificationPermissionResult(
      granted: map['granted'] as bool? ?? false,
      status: NotificationPermissionStatus.fromString(
        map['status'] as String? ?? 'unknown',
      ),
      alert: map['alert'] as bool?,
      badge: map['badge'] as bool?,
      sound: map['sound'] as bool?,
      canAskAgain: map['canAskAgain'] as bool?,
      message: map['message'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'granted': granted,
      'status': status.value,
      if (alert != null) 'alert': alert,
      if (badge != null) 'badge': badge,
      if (sound != null) 'sound': sound,
      if (canAskAgain != null) 'canAskAgain': canAskAgain,
      if (message != null) 'message': message,
    };
  }

  @override
  String toString() {
    return 'NotificationPermissionResult{'
        'granted: $granted, '
        'status: ${status.value}, '
        'alert: $alert, '
        'badge: $badge, '
        'sound: $sound, '
        'canAskAgain: $canAskAgain, '
        'message: $message'
        '}';
  }

  /// Creates a copy with updated values
  NotificationPermissionResult copyWith({
    bool? granted,
    NotificationPermissionStatus? status,
    bool? alert,
    bool? badge,
    bool? sound,
    bool? canAskAgain,
    String? message,
  }) {
    return NotificationPermissionResult(
      granted: granted ?? this.granted,
      status: status ?? this.status,
      alert: alert ?? this.alert,
      badge: badge ?? this.badge,
      sound: sound ?? this.sound,
      canAskAgain: canAskAgain ?? this.canAskAgain,
      message: message ?? this.message,
    );
  }

  /// Check if all notification types are enabled
  bool get hasAllNotificationTypes =>
      (alert ?? false) && (badge ?? false) && (sound ?? false);

  /// Check if we can request permission again
  bool get shouldRequestAgain => canAskAgain ?? true;
}

class LocationPermissionInfo {
  final bool hasBasicLocation;
  final bool hasBackgroundLocation;
  final bool locationServicesEnabled;
  final bool canRequestBasicLocation; // NEW FIELD
  final bool canRequestBackgroundLocation; // NEW FIELD
  final String status;

  const LocationPermissionInfo({
    required this.hasBasicLocation,
    required this.hasBackgroundLocation,
    required this.locationServicesEnabled,
    required this.canRequestBasicLocation,
    required this.canRequestBackgroundLocation,
    required this.status,
  });

  factory LocationPermissionInfo.fromMap(Map<dynamic, dynamic> map) {
    return LocationPermissionInfo(
      hasBasicLocation: map['hasBasicLocation'] as bool? ?? false,
      hasBackgroundLocation: map['hasBackgroundLocation'] as bool? ?? false,
      locationServicesEnabled: map['locationServicesEnabled'] as bool? ?? false,
      canRequestBasicLocation: map['canRequestBasicLocation'] as bool? ?? true,
      canRequestBackgroundLocation:
          map['canRequestBackgroundLocation'] as bool? ?? false,
      status: map['status'] as String? ?? 'unknown',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'hasBasicLocation': hasBasicLocation,
      'hasBackgroundLocation': hasBackgroundLocation,
      'locationServicesEnabled': locationServicesEnabled,
      'canRequestBasicLocation': canRequestBasicLocation,
      'canRequestBackgroundLocation': canRequestBackgroundLocation,
      'status': status,
    };
  }

  @override
  String toString() {
    return 'LocationPermissionInfo{'
        'hasBasicLocation: $hasBasicLocation, '
        'hasBackgroundLocation: $hasBackgroundLocation, '
        'locationServicesEnabled: $locationServicesEnabled, '
        'canRequestBasicLocation: $canRequestBasicLocation, '
        'canRequestBackgroundLocation: $canRequestBackgroundLocation, '
        'status: $status'
        '}';
  }

  /// Check if location is fully functional
  bool get isFullyEnabled => hasBasicLocation && locationServicesEnabled;

  /// Check if background location tracking is available
  bool get canTrackInBackground =>
      hasBasicLocation && hasBackgroundLocation && locationServicesEnabled;

  /// Get location permission status as enum
  LocationPermissionStatus get permissionStatus =>
      LocationPermissionStatus.fromString(status);

  /// Check if we should show permission request for basic location
  bool get shouldRequestBasicLocation =>
      !hasBasicLocation && canRequestBasicLocation;

  /// Check if we should show permission request for background location
  bool get shouldRequestBackgroundLocation =>
      hasBasicLocation &&
      !hasBackgroundLocation &&
      canRequestBackgroundLocation;

  /// Check if location permissions are permanently denied
  bool get isPermanentlyDenied => !hasBasicLocation && !canRequestBasicLocation;
}

/// Information about current notification permissions
class NotificationPermissionInfo {
  final bool enabled;
  final bool canRequest; // NEW FIELD
  final String status;
  final bool alert;
  final bool badge;
  final bool sound;

  const NotificationPermissionInfo({
    required this.enabled,
    required this.canRequest,
    required this.status,
    required this.alert,
    required this.badge,
    required this.sound,
  });

  factory NotificationPermissionInfo.fromMap(Map<dynamic, dynamic> map) {
    return NotificationPermissionInfo(
      enabled: map['enabled'] as bool? ?? false,
      canRequest: map['canRequest'] as bool? ?? true,
      status: map['status'] as String? ?? 'unknown',
      alert: map['alert'] as bool? ?? false,
      badge: map['badge'] as bool? ?? false,
      sound: map['sound'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'enabled': enabled,
      'canRequest': canRequest,
      'status': status,
      'alert': alert,
      'badge': badge,
      'sound': sound,
    };
  }

  @override
  String toString() {
    return 'NotificationPermissionInfo{'
        'enabled: $enabled, '
        'canRequest: $canRequest, '
        'status: $status, '
        'alert: $alert, '
        'badge: $badge, '
        'sound: $sound'
        '}';
  }

  /// Check if all notification features are enabled
  bool get hasAllFeatures => alert && badge && sound;

  /// Get notification permission status as enum
  NotificationPermissionStatus get permissionStatus =>
      NotificationPermissionStatus.fromString(status);

  /// Get list of enabled notification types
  List<String> get enabledTypes {
    final List<String> types = [];
    if (alert) types.add('alert');
    if (badge) types.add('badge');
    if (sound) types.add('sound');
    return types;
  }

  /// Get list of disabled notification types
  List<String> get disabledTypes {
    final List<String> types = [];
    if (!alert) types.add('alert');
    if (!badge) types.add('badge');
    if (!sound) types.add('sound');
    return types;
  }

  /// Check if we should show permission request for notifications
  bool get shouldRequestPermission => !enabled && canRequest;

  /// Check if notifications are permanently denied
  bool get isPermanentlyDenied => !enabled && !canRequest;
}

class PermissionStatus {
  final LocationPermissionInfo location;
  final NotificationPermissionInfo notifications;
  final List<String> missingPermissions;
  final bool allPermissionsGranted;
  final String? error;

  const PermissionStatus({
    required this.location,
    required this.notifications,
    required this.missingPermissions,
    required this.allPermissionsGranted,
    this.error,
  });

  factory PermissionStatus.fromMap(Map<dynamic, dynamic> map) {
    return PermissionStatus(
      location: LocationPermissionInfo.fromMap(
        map['location'] as Map<dynamic, dynamic>? ?? {},
      ),
      notifications: NotificationPermissionInfo.fromMap(
        map['notifications'] as Map<dynamic, dynamic>? ?? {},
      ),
      missingPermissions: List<String>.from(
        map['missingPermissions'] as List<dynamic>? ?? [],
      ),
      allPermissionsGranted: map['allPermissionsGranted'] as bool? ?? false,
      error: map['error'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'location': location.toMap(),
      'notifications': notifications.toMap(),
      'missingPermissions': missingPermissions,
      'allPermissionsGranted': allPermissionsGranted,
      if (error != null) 'error': error,
    };
  }

  @override
  String toString() {
    return 'PermissionStatus{'
        'location: $location, '
        'notifications: $notifications, '
        'missingPermissions: $missingPermissions, '
        'allPermissionsGranted: $allPermissionsGranted, '
        'error: $error'
        '}';
  }

  /// Check if the app is ready for verification (has essential permissions)
  bool get isReadyForVerification =>
      location.hasBasicLocation &&
      location.locationServicesEnabled &&
      notifications.enabled;

  /// Check if background verification is possible
  bool get canRunBackgroundVerification =>
      location.canTrackInBackground && notifications.enabled;

  /// Get user-friendly description of permission status
  String get statusDescription {
    if (allPermissionsGranted) {
      return 'All permissions granted';
    }

    if (missingPermissions.isEmpty) {
      return 'Permissions partially granted';
    }

    return 'Missing permissions: ${missingPermissions.join(', ')}';
  }

  /// Get list of actions needed to fix permissions
  List<String> get actionItems {
    final List<String> actions = [];

    if (!location.locationServicesEnabled) {
      actions.add('Enable location services in device settings');
    }

    if (location.shouldRequestBasicLocation) {
      actions.add('Grant location permission to the app');
    } else if (location.isPermanentlyDenied) {
      actions.add('Enable location permission in app settings');
    }

    if (location.shouldRequestBackgroundLocation) {
      actions.add('Grant background location permission');
    }

    if (notifications.shouldRequestPermission) {
      actions.add('Enable notification permission');
    } else if (notifications.isPermanentlyDenied) {
      actions.add('Enable notifications in app settings');
    }

    return actions;
  }

  /// Check if any permissions can be requested through the app
  bool get canRequestAnyPermissions =>
      location.canRequestBasicLocation ||
      location.canRequestBackgroundLocation ||
      notifications.canRequest;

  /// Check if any permissions are permanently denied
  bool get hasPermissionsPermanentlyDenied =>
      location.isPermanentlyDenied || notifications.isPermanentlyDenied;
}
