class IdFieldsConfig {
  final bool? idCard;
  final bool? proofOfAddress;
  final bool? housePicture;
  final bool? passport;

  const IdFieldsConfig({
    this.idCard = true,
    this.proofOfAddress = false,
    this.housePicture = false,
    this.passport = false,
  });

  Map<String, dynamic> toJson() => {
        'idCard': idCard,
        'proofOfAddress': proofOfAddress,
        'housePicture': housePicture,
        'passport': passport,
      };

  factory IdFieldsConfig.fromJson(Map<String, dynamic> json) {
    IdFieldsConfig settings = IdFieldsConfig(
      idCard: json['idCard'],
      proofOfAddress: json['proofOfAddress'],
      housePicture: json['housePicture'],
      passport: json['passport'],
    );
    return settings;
  }
}

extension IdFieldsConfigExtension on IdFieldsConfig {
  bool get areAllFieldsFalse =>
      !idCard! && !proofOfAddress! && !housePicture! && !passport!;

  bool get hasAnyFieldEnabled =>
      (idCard ?? false) ||
      (proofOfAddress ?? false) ||
      (housePicture ?? false) ||
      (passport ?? false);
}
