import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';

class UserConfig {
  final String userRefId;
  final String firstname;
  final String lastname;
  String? othername;
  final String email;
  final String phoneNumber;
  final String? dateOfBirth;
  Gender gender;
  final AddressType addressType;

  UserConfig({
    required this.userRefId,
    required this.firstname,
    required this.lastname,
    required this.email,
    required this.phoneNumber,
    required this.gender,
    required this.addressType,
    this.dateOfBirth,
    this.othername,
  });

  // Convert to Map
  Map<String, dynamic> toMap() {
    return {
      'userRefId': userRefId,
      'firstname': firstname,
      'lastname': lastname,
      'email': email,
      'phoneNumber': phoneNumber,
      'othername': othername,
      'dateOfBirth': dateOfBirth,
      'gender': gender.name,
      'addressType': addressType.name,
    };
  }

  // Parse from Map
  factory UserConfig.fromMap(Map<String, dynamic> map) {
    return UserConfig(
      userRefId: map['userRefId'] ?? '',
      dateOfBirth: map['dateOfBirth'] ?? '',
      firstname: map['firstname'] ?? '',
      lastname: map['lastname'] ?? '',
      email: map['email'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      othername: map['othername'],
      gender: Gender.getByString(map['gender']),
      addressType: AddressType.getByString(map['addressType']),
    );
  }

  // Convert to JSON
  Map<String, dynamic> toJson() => {
        'userRefId': userRefId,
        'dateOfBirth': dateOfBirth,
        'firstname': firstname,
        'lastname': lastname,
        'email': email,
        'phoneNumber': phoneNumber,
        'othername': othername,
        'gender': gender.name,
        'addressType': addressType.name,
      };

  // Parse from JSON
  factory UserConfig.fromJson(Map<String, dynamic> json) => UserConfig(
        userRefId: json['userRefId'],
        dateOfBirth: json['dateOfBirth'],
        firstname: json['firstname'],
        lastname: json['lastname'],
        email: json['email'],
        phoneNumber: json['phoneNumber'],
        othername: json['othername'],
        gender: Gender.getByString(json['gender']),
        addressType: AddressType.getByString(json['addressType']),
      );
}
