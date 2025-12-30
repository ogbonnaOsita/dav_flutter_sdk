import 'dart:math';
import 'package:uuid/uuid.dart';

class User {
  final String userId;
  final String firstName;
  final String? middleName;
  final String userRefId;
  final String lastName;
  final String username;
  final String email;
  final String phoneNumber;
  final String gender;
  final DateTime dateOfBirth;
  final String state;
  final String lga;
  final String city;
  final String houseNumber;
  final String streetName;
  final String areaName;
  final String accountNumber;
  final String password;

  static const _uuid = Uuid();

  static final _random = Random();

  User({
    String? userId,
    required this.firstName,
    this.middleName,
    String? userRefId,
    required this.lastName,
    required this.username,
    required this.email,
    required this.phoneNumber,
    required this.gender,
    required this.dateOfBirth,
    required this.state,
    required this.lga,
    required this.city,
    required this.houseNumber,
    required this.streetName,
    required this.areaName,
    String? accountNumber,
    required this.password,
  })  : userId = userId ?? _uuid.v4(),
        accountNumber = accountNumber ?? _generateAccountNumber(),
        userRefId = userRefId ?? _uuid.v4();

  // Optimized account number generation
  static String _generateAccountNumber() {
    return '${_random.nextInt(9) + 1}${List.generate(9, (_) => _random.nextInt(10)).join()}';
  }

  // Efficient copyWith method that only updates what's provided
  User copyWith({
    String? userId,
    String? firstName,
    String? middleName,
    String? userRefId,
    String? lastName,
    String? username,
    String? email,
    String? phoneNumber,
    String? gender,
    DateTime? dateOfBirth,
    String? state,
    String? lga,
    String? city,
    String? houseNumber,
    String? streetName,
    String? areaName,
    String? accountNumber,
    String? password,
  }) {
    return User(
      userId: userId ?? this.userId,
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      userRefId: userRefId ?? this.userRefId,
      lastName: lastName ?? this.lastName,
      username: username ?? this.username,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      state: state ?? this.state,
      lga: lga ?? this.lga,
      city: city ?? this.city,
      houseNumber: houseNumber ?? this.houseNumber,
      streetName: streetName ?? this.streetName,
      areaName: areaName ?? this.areaName,
      accountNumber: accountNumber ?? this.accountNumber,
      password: password ?? this.password,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'userRefId': userRefId,
      'firstName': firstName,
      'middleName': middleName,
      'lastName': lastName,
      'username': username,
      'email': email,
      'phoneNumber': phoneNumber,
      'gender': gender,
      'dateOfBirth': dateOfBirth.toIso8601String(),
      'state': state,
      'lga': lga,
      'city': city,
      'houseNumber': houseNumber,
      'streetName': streetName,
      'areaName': areaName,
      'accountNumber': accountNumber,
      'hashedPassword': password,
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      userId:
          json['id'] ?? json['userId'], // Handle both Supabase and app formats
      userRefId: json['userRefId'] ?? json['user_ref_id'] ?? '',
      firstName: json['firstName'] ?? json['first_name'] ?? '',
      middleName: json['middleName'] ?? json['middle_name'],
      lastName: json['lastName'] ?? json['last_name'] ?? '',
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? json['phone_number'] ?? '',
      gender: json['gender'] ?? '',
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.parse(json['dateOfBirth'])
          : (json['date_of_birth'] != null
              ? DateTime.parse(json['date_of_birth'])
              : DateTime.now()),
      state: json['state'] ?? '',
      lga: json['lga'] ?? '',
      city: json['city'] ?? '',
      houseNumber: json['houseNumber'] ?? json['house_number'] ?? '',
      streetName: json['streetName'] ?? json['street_name'] ?? '',
      areaName: json['areaName'] ?? json['area_name'] ?? '',
      accountNumber: json['accountNumber'] ?? json['account_number'] ?? '',
      password: json['hashedPassword'] ?? '',
    );
  }
}
