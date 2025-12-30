class VerificationSettings {
  int? id;
  bool? active;
  int? verificationWindow;
  int? verificationThreshold;
  int? bufferRadius;
  String? comment;

  VerificationSettings({
    this.verificationWindow = 3 * 60000, // 3 minutes in milliseconds
    this.verificationThreshold = 1 * 60000, // 1 minute in milliseconds
    this.bufferRadius = 100, // 50 meters
    this.active = false,
    this.id,
    this.comment,
  });

  Map<String, dynamic> toJson() {
    return {
      'verificationWindow': verificationWindow,
      'verificationThreshold': verificationThreshold,
      'bufferRadius': bufferRadius,
      'active': active,
      'id': id,
      'comment': comment,
    };
  }

  factory VerificationSettings.fromJson(Map<String, dynamic> json) {
    VerificationSettings settings = VerificationSettings(
      bufferRadius: json['bufferRadius'],
      verificationThreshold: json['verificationThreshold'],
      verificationWindow: json['verificationWindow'],
      active: json['active'],
      id: json['id'],
      comment: json['comment'],
    );
    return settings;
  }
}
