import 'package:dav_flutter_sdk/data/enums/address_type.dart';
// import 'package:dav_flutter_sdk/data/enums/gender.dart';

class UserAddressInfo {
  String houseNumber, streetName, areaName, lga, state;
  double longitude;
  double latitude;
  AddressType? type;

  UserAddressInfo({
    required this.houseNumber,
    required this.streetName,
    required this.areaName,
    required this.lga,
    required this.state,
    required this.longitude,
    required this.latitude,
    this.type = AddressType.HOME,
  });

  Map<String, dynamic> toJson() {
    return {
      'houseNumber': houseNumber,
      'streetName': streetName,
      'areaName': areaName,
      'lga': lga,
      'state': state,
      'longitude': longitude,
      'latitude': latitude,
      'type': type?.name,
    };
  }

  factory UserAddressInfo.fromJson(Map<String, dynamic> json) {
    UserAddressInfo userInfo = UserAddressInfo(
      houseNumber: json['houseNumber'],
      streetName: json['streetName'],
      areaName: json['areaName'],
      lga: json['lga'],
      state: json['state'],
      longitude: json['longitude'],
      latitude: json['latitude'],
    );

    return userInfo;
  }
}
