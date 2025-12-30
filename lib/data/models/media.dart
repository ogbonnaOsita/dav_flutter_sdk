import 'package:dav_flutter_sdk/data/enums/media.dart';

/// Configuration options for camera capture
class CameraOptions {
  /// Image quality from 0.0 to 1.0 (0.0 = lowest quality, 1.0 = highest quality)
  final double? quality;
  final double? maxWidth;
  final double? maxHeight;
  /// Whether to include base64 encoded string in the result
  final bool? includeBase64;
  /// Media type to capture (currently only 'photo' is supported)
  final MediaType? mediaType;
  /// Whether to save the captured image to the device's photo library
  final bool? saveToPhotos;
  /// Whether to include location overlay on the captured image
  final bool? includeLocationOverlay;

  const CameraOptions({
    this.quality,
    this.maxWidth,
    this.maxHeight,
    this.includeBase64,
    this.mediaType,
    this.saveToPhotos,
    this.includeLocationOverlay,
  });

  /// Create CameraOptions with default values
  factory CameraOptions.defaultOptions() {
    return CameraOptions(
      quality: 0.8,
      includeBase64: false,
      mediaType: MediaType.photo,
      saveToPhotos: false,
      includeLocationOverlay: false,
    );
  }

  /// Create CameraOptions optimized for high quality
  factory CameraOptions.highQuality() {
    return CameraOptions(
      quality: 1.0,
      maxWidth: 4096,
      maxHeight: 4096,
      includeBase64: false,
      mediaType: MediaType.photo,
      saveToPhotos: true,
      includeLocationOverlay: false,
    );
  }

  /// Create CameraOptions optimized for sharing/upload
  factory CameraOptions.forSharing() {
    return CameraOptions(
      quality: 0.7,
      maxWidth: 1920,
      maxHeight: 1080,
      includeBase64: true,
      mediaType: MediaType.photo,
      saveToPhotos: false,
      includeLocationOverlay: false,
    );
  }

  /// Create CameraOptions with location overlay
  factory CameraOptions.withLocation() {
    return CameraOptions(
      quality: 0.8,
      includeBase64: false,
      mediaType: MediaType.photo,
      saveToPhotos: true,
      includeLocationOverlay: true,
    );
  }

  /// Convert to map for native method channel
  Map<String, dynamic> toMap() {
    final Map<String, dynamic> map = {};

    if (quality != null) map['quality'] = quality;
    if (maxWidth != null) map['maxWidth'] = maxWidth;
    if (maxHeight != null) map['maxHeight'] = maxHeight;
    if (includeBase64 != null) map['includeBase64'] = includeBase64;
    if (mediaType != null) map['mediaType'] = mediaType!.value;
    if (saveToPhotos != null) map['saveToPhotos'] = saveToPhotos;
    if (includeLocationOverlay != null)
      map['includeLocationOverlay'] = includeLocationOverlay;

    return map;
  }

  /// Create from map (for potential future use)
  factory CameraOptions.fromMap(Map<dynamic, dynamic> map) {
    return CameraOptions(
      quality: map['quality'] as double?,
      maxWidth: (map['maxWidth'] as num?)?.toDouble(),
      maxHeight: (map['maxHeight'] as num?)?.toDouble(),
      includeBase64: map['includeBase64'] as bool?,
      mediaType: map['mediaType'] != null
          ? MediaType.fromString(map['mediaType'] as String)
          : null,
      saveToPhotos: map['saveToPhotos'] as bool?,
      includeLocationOverlay: map['includeLocationOverlay'] as bool?,
    );
  }

  /// Create a copy with updated values
  CameraOptions copyWith({
    double? quality,
    double? maxWidth,
    double? maxHeight,
    bool? includeBase64,
    MediaType? mediaType,
    bool? saveToPhotos,
    bool? includeLocationOverlay,
  }) {
    return CameraOptions(
      quality: quality ?? this.quality,
      maxWidth: maxWidth ?? this.maxWidth,
      maxHeight: maxHeight ?? this.maxHeight,
      includeBase64: includeBase64 ?? this.includeBase64,
      mediaType: mediaType ?? this.mediaType,
      saveToPhotos: saveToPhotos ?? this.saveToPhotos,
      includeLocationOverlay:
          includeLocationOverlay ?? this.includeLocationOverlay,
    );
  }

  @override
  String toString() {
    return 'CameraOptions{'
        'quality: $quality, '
        'maxWidth: $maxWidth, '
        'maxHeight: $maxHeight, '
        'includeBase64: $includeBase64, '
        'mediaType: ${mediaType?.value}, '
        'saveToPhotos: $saveToPhotos, '
        'includeLocationOverlay: $includeLocationOverlay'
        '}';
  }

  /// Validate options and return list of issues
  List<String> validate() {
    final List<String> issues = [];

    if (quality != null && (quality! < 0.0 || quality! > 1.0)) {
      issues.add('Quality must be between 0.0 and 1.0');
    }

    if (maxWidth != null && maxWidth! <= 0) {
      issues.add('Max width must be positive');
    }

    if (maxHeight != null && maxHeight! <= 0) {
      issues.add('Max height must be positive');
    }

    return issues;
  }

  /// Check if options are valid
  bool get isValid => validate().isEmpty;
}

// =============================================================================
// IMAGE PICKER OPTIONS CLASS
// =============================================================================

/// Configuration options for image picker
class PickerOptions {
  /// Image quality from 0.0 to 1.0 (0.0 = lowest quality, 1.0 = highest quality)
  final double? quality;
  final double? maxWidth;
  final double? maxHeight;
  /// Whether to include base64 encoded strings in the results
  final bool? includeBase64;
  /// Media type to select (currently only 'photo' is supported)
  final MediaType? mediaType;
  /// Maximum number of images that can be selected (null = unlimited)
  final int? selectionLimit;

  const PickerOptions({
    this.quality,
    this.maxWidth,
    this.maxHeight,
    this.includeBase64,
    this.mediaType,
    this.selectionLimit,
  });

  /// Create PickerOptions with default values
  factory PickerOptions.defaultOptions() {
    return PickerOptions(
      quality: 0.8,
      includeBase64: false,
      mediaType: MediaType.photo,
      selectionLimit: null, // No limit
    );
  }

  /// Create PickerOptions for single image selection
  factory PickerOptions.singleImage() {
    return PickerOptions(
      quality: 0.8,
      includeBase64: false,
      mediaType: MediaType.photo,
      selectionLimit: 1,
    );
  }

  /// Convert to map for native method channel
  Map<String, dynamic> toMap() {
    final Map<String, dynamic> map = {};

    if (quality != null) map['quality'] = quality;
    if (maxWidth != null) map['maxWidth'] = maxWidth;
    if (maxHeight != null) map['maxHeight'] = maxHeight;
    if (includeBase64 != null) map['includeBase64'] = includeBase64;
    if (mediaType != null) map['mediaType'] = mediaType!.value;
    if (selectionLimit != null) map['selectionLimit'] = selectionLimit;

    return map;
  }

  /// Create from map (for potential future use)
  factory PickerOptions.fromMap(Map<dynamic, dynamic> map) {
    return PickerOptions(
      quality: map['quality'] as double?,
      maxWidth: (map['maxWidth'] as num?)?.toDouble(),
      maxHeight: (map['maxHeight'] as num?)?.toDouble(),
      includeBase64: map['includeBase64'] as bool?,
      mediaType: map['mediaType'] != null
          ? MediaType.fromString(map['mediaType'] as String)
          : null,
      selectionLimit: map['selectionLimit'] as int?,
    );
  }

  /// Create a copy with updated values
  PickerOptions copyWith({
    double? quality,
    double? maxWidth,
    double? maxHeight,
    bool? includeBase64,
    MediaType? mediaType,
    int? selectionLimit,
  }) {
    return PickerOptions(
      quality: quality ?? this.quality,
      maxWidth: maxWidth ?? this.maxWidth,
      maxHeight: maxHeight ?? this.maxHeight,
      includeBase64: includeBase64 ?? this.includeBase64,
      mediaType: mediaType ?? this.mediaType,
      selectionLimit: selectionLimit ?? this.selectionLimit,
    );
  }

  @override
  String toString() {
    return 'PickerOptions{'
        'quality: $quality, '
        'maxWidth: $maxWidth, '
        'maxHeight: $maxHeight, '
        'includeBase64: $includeBase64, '
        'mediaType: ${mediaType?.value}, '
        'selectionLimit: $selectionLimit'
        '}';
  }

  /// Validate options and return list of issues
  List<String> validate() {
    final List<String> issues = [];

    if (quality != null && (quality! < 0.0 || quality! > 1.0)) {
      issues.add('Quality must be between 0.0 and 1.0');
    }

    if (maxWidth != null && maxWidth! <= 0) {
      issues.add('Max width must be positive');
    }

    if (maxHeight != null && maxHeight! <= 0) {
      issues.add('Max height must be positive');
    }

    if (selectionLimit != null && selectionLimit! <= 0) {
      issues.add('Selection limit must be positive');
    }

    return issues;
  }

  /// Check if options are valid
  bool get isValid => validate().isEmpty;

  /// Check if multiple selection is allowed
  bool get allowsMultipleSelection =>
      selectionLimit == null || selectionLimit! > 1;

  /// Check if unlimited selection is allowed
  bool get allowsUnlimitedSelection => selectionLimit == null;
}

// =============================================================================
// UTILITY CLASSES AND EXTENSIONS
// =============================================================================

/// Helper class for common option configurations
class MediaOptionsHelper {
  /// Quick options for profile pictures
  static CameraOptions get profilePicture => CameraOptions(
        quality: 0.8,
        maxWidth: 800,
        maxHeight: 800,
        includeBase64: true,
        mediaType: MediaType.photo,
        saveToPhotos: false,
      );

  /// Quick options for document scanning
  static CameraOptions get documentScan => CameraOptions(
        quality: 1.0,
        includeBase64: true,
        mediaType: MediaType.photo,
        saveToPhotos: false,
        includeLocationOverlay: false,
      );

  /// Quick options for verification photos
  static CameraOptions get verificationPhoto => CameraOptions(
        quality: 0.9,
        maxWidth: 1920,
        maxHeight: 1080,
        includeBase64: false,
        mediaType: MediaType.photo,
        saveToPhotos: true,
        includeLocationOverlay: true,
      );

  /// Quick picker options for gallery selection
  static PickerOptions get gallerySelection => PickerOptions(
        quality: 0.8,
        includeBase64: false,
        mediaType: MediaType.photo,
        selectionLimit: 10,
      );

  /// Quick picker options for avatar selection
  static PickerOptions get avatarSelection => PickerOptions(
        quality: 0.8,
        maxWidth: 400,
        maxHeight: 400,
        includeBase64: true,
        mediaType: MediaType.photo,
        selectionLimit: 1,
      );
}

/// Extension methods for easier option building
extension CameraOptionsBuilder on CameraOptions {
  /// Set quality and return new options
  CameraOptions withQuality(double quality) => copyWith(quality: quality);

  /// Set max dimensions and return new options
  CameraOptions withMaxSize(double width, double height) =>
      copyWith(maxWidth: width, maxHeight: height);

  /// Enable base64 encoding and return new options
  CameraOptions withBase64() => copyWith(includeBase64: true);

  /// Enable photo saving and return new options
  CameraOptions withSaveToPhotos() => copyWith(saveToPhotos: true);

  /// Enable location overlay and return new options
  CameraOptions withLocationOverlay() => copyWith(includeLocationOverlay: true);
}

extension PickerOptionsBuilder on PickerOptions {
  /// Set quality and return new options
  PickerOptions withQuality(double quality) => copyWith(quality: quality);

  /// Set max dimensions and return new options
  PickerOptions withMaxSize(double width, double height) =>
      copyWith(maxWidth: width, maxHeight: height);

  /// Enable base64 encoding and return new options
  PickerOptions withBase64() => copyWith(includeBase64: true);

  /// Set selection limit and return new options
  PickerOptions withLimit(int limit) => copyWith(selectionLimit: limit);

  /// Remove selection limit and return new options
  PickerOptions withUnlimitedSelection() => copyWith(selectionLimit: null);
}
