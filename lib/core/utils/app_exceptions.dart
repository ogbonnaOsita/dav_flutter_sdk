class AppException implements Exception {
  final String message;

  AppException(this.message);
  @override
  String toString() {
    return message;
  }
}

class PermissionDeniedException extends AppException {
  PermissionDeniedException(super.message);
}

class LocationServiceException extends AppException {
  LocationServiceException(super.message);
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Exception? originalException;

  ApiException(this.message, {this.statusCode, this.originalException});

  @override
  String toString() => message;
}

class SecurityException extends AppException {
  SecurityException(super.message);
}

class MapException extends AppException {
  MapException(super.message);
}

class DebugException implements Exception {
  String message;
  DebugException(this.message);
}
