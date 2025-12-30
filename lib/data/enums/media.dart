enum MediaType {
  photo('photo');

  const MediaType(this.value);
  final String value;

  static MediaType fromString(String value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => MediaType.photo,
    );
  }
}
