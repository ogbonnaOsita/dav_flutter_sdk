enum ProofOfAddress {
  WATER_BILL,
  POWER_BILL;

  static ProofOfAddress getByString(String? string) {
    if (string == null) return ProofOfAddress.WATER_BILL;

    return ProofOfAddress.values.where((item) => item.name == string).first;
  }

  String get displayName {
    switch (this) {
      case ProofOfAddress.WATER_BILL:
        return 'Water bill';
      case ProofOfAddress.POWER_BILL:
        return 'Power bill';
    }
  }
}
