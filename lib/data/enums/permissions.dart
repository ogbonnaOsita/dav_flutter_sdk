enum LocationPermissionStatus {
  notDetermined('not_determined'),
  restricted('restricted'),
  denied('denied'),
  authorizedAlways('authorized_always'),
  authorizedWhenInUse('authorized_when_in_use'),
  unknown('unknown');

  const LocationPermissionStatus(this.value);
  final String value;

  static LocationPermissionStatus fromString(String status) {
    return values.firstWhere(
      (e) => e.value == status,
      orElse: () => LocationPermissionStatus.unknown,
    );
  }
}

enum NotificationPermissionStatus {
  notDetermined('not_determined'),
  denied('denied'),
  authorized('authorized'),
  provisional('provisional'),
  ephemeral('ephemeral'),
  unknown('unknown');

  const NotificationPermissionStatus(this.value);
  final String value;

  static NotificationPermissionStatus fromString(String status) {
    return values.firstWhere(
      (e) => e.value == status,
      orElse: () => NotificationPermissionStatus.unknown,
    );
  }
}

enum AppSettingsType { app, location, notifications }
