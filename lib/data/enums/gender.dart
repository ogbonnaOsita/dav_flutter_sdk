
enum Gender {
  Male, female, others;

  static Gender getByString(String? string) {
    if(string == null) return Gender.others;
    return Gender.values.where((item) => item.name == string).first;
  }
}
  