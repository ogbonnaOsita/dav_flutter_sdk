enum IdentityType {
  NIN,
  PASSPORT,
  VOTERS_CARD,
  DRIVERS_LICENCE;

  static IdentityType getByString(String string) {
    return IdentityType.values.where((item) => item.name == string).first;
  }

  String get displayName {
    switch (this) {
      case IdentityType.NIN:
        return 'National ID';
      case IdentityType.PASSPORT:
        return 'Passport';
      case IdentityType.VOTERS_CARD:
        return 'Voter\'s Card';
      case IdentityType.DRIVERS_LICENCE:
        return 'Driver\'s License';
    }
  }
}
