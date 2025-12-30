class CustomVerificationSettings {
  final int verificationWindow; // in minutes
  final int verificationThreshold; // in minutes
  final double bufferRadius; // in meters

  CustomVerificationSettings({
    required this.verificationWindow,
    required this.verificationThreshold,
    required this.bufferRadius,
  });

  Map<String, dynamic> toJson() {
    return {
      'verificationWindow':
          verificationWindow * 60000, // convert to milliseconds
      'verificationThreshold':
          verificationThreshold * 60000, // convert to milliseconds
      'bufferRadius': bufferRadius,
    };
  }

  factory CustomVerificationSettings.defaultSettings() {
    return CustomVerificationSettings(
      verificationWindow: 1440, // 24 hours
      verificationThreshold: 360, // 6 hours
      bufferRadius: 100, // 100 meters
    );
  }
}
