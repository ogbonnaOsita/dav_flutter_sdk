enum Environment {
  test,
  production;

  static Environment getByString(String string) {
    return Environment.values.where((item) => item.name == string).first;
  }
}
