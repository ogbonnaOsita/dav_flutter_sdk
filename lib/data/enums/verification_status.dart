enum VerificationStatus {
  NOT_STARTED,
  PENDING,
  VERIFIED,
  FAILED;

  static VerificationStatus getByString(String? string) {
    if (string == null) return VerificationStatus.NOT_STARTED;
    return VerificationStatus.values.where((item) => item.name == string).first;
  }

  String toJson() {
    return name;
  }

  static VerificationStatus fromJson(String json) {
    return getByString(json);
  }
}
