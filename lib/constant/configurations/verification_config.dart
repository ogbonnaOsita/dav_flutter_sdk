class VerificationConfig {
  int? verificationWindow;
  int? verificationThreshold;
  int? bufferRadius;

  VerificationConfig({
    this.verificationWindow = 3 * 60000, // 3 minutes in milliseconds
    this.verificationThreshold = 1 * 60000, // 1 minute in milliseconds
    this.bufferRadius = 100, // 50 meters
  });

  Map<String, dynamic> toJson() {
    return {
      'verificationWindow': verificationWindow,
      'verificationThreshold': verificationThreshold,
      'bufferRadius': bufferRadius,
    };
  }

  factory VerificationConfig.fromJson(Map<String, dynamic> json) {
    VerificationConfig settings = VerificationConfig(
      bufferRadius: json['bufferRadius'],
      verificationThreshold: json['verificationThreshold'],
      verificationWindow: json['verificationWindow'],
    );
    return settings;
  }
}
