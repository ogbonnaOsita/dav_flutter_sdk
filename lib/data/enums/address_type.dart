enum AddressType {
  HOME, OFFICE;
  static AddressType getByString(String string) {
    return AddressType.values.where((item) => item.name == string).first;
  }
}
