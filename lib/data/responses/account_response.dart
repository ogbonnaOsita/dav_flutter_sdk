import 'package:dav_flutter_sdk/data/enums/address_type.dart';
import 'package:dav_flutter_sdk/data/enums/gender.dart';
import 'package:dav_flutter_sdk/data/enums/id_type.dart';
import 'package:dav_flutter_sdk/data/enums/proof_of_address.dart';
import 'package:dav_flutter_sdk/data/enums/verification_status.dart';
import 'package:dav_flutter_sdk/constant/configurations/verification_config.dart';

class AccountResponse {
  int? id;
  String? referenceId;
  String? firstname;
  String? lastname;
  String? otherNames;
  DateTime? dateOfBirth;
  String? phoneNumber;
  String? email;
  Gender? gender;
  String? passport;
  VerificationStatus? status;
  String? houseNumber,
      streetName,
      areaName,
      lga,
      state,
      nearestBusStop,
      nearestLandmark,
      picture;
  double? longitude;
  double? latitude;
  AddressType? type;
  ProofOfAddress? proofOfAddress;
  String? housePicture;
  String? utilityBillPicture;
  String? idNumber;
  IdentityType? idType;
  String? idPicture;

  DateTime? createdDate;
  DateTime? lastModifiedDate;

  VerificationConfig? settings;

  AccountResponse({
    this.id,
    this.referenceId,
    this.firstname,
    this.lastname,
    this.otherNames,
    this.dateOfBirth,
    this.phoneNumber,
    this.email,
    this.gender,
    this.passport,
    this.status,
    this.houseNumber,
    this.streetName,
    this.areaName,
    this.lga,
    this.state,
    this.nearestBusStop,
    this.nearestLandmark,
    this.picture,
    this.longitude,
    this.latitude,
    this.type = AddressType.HOME,
    this.proofOfAddress,
    this.housePicture,
    this.utilityBillPicture,
    this.idNumber,
    this.idType,
    this.idPicture,
    this.createdDate,
    this.lastModifiedDate,
    this.settings,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'referenceId': referenceId,
      'firstname': firstname,
      'lastname': lastname,
      'otherNames': otherNames,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'phoneNumber': phoneNumber,
      'email': email,
      'gender': gender?.name,
      'passport': passport,
      'status': status?.name,
      'houseNumber': houseNumber,
      'streetName': streetName,
      'areaName': areaName,
      'lga': lga,
      'state': state,
      'nearestBusStop': nearestBusStop,
      'nearestLandmark': nearestLandmark,
      'picture': picture,
      'longitude': longitude,
      'latitude': latitude,
      'type': type?.name,
      'proofOfAddress': proofOfAddress?.name,
      'housePicture': housePicture,
      'utilityBillPicture': utilityBillPicture,
      'idNumber': idNumber,
      'idType': idType?.name,
      'idPicture': idPicture,
      'createdDate': createdDate?.toIso8601String(),
      'lastModifiedDate': lastModifiedDate?.toIso8601String(),
      'settings': settings?.toJson()
    };
  }

  factory AccountResponse.fromJson(Map<String, dynamic> json) {
    int? parseId(dynamic value) {
      if (value == null) return null;
      if (value is int) return value;
      if (value is String) return int.tryParse(value);
      return null;
    }

    return AccountResponse(
      id: parseId(json['id']),
      referenceId: json['referenceId'],
      firstname: json['firstname'],
      lastname: json['lastname'],
      otherNames: json['otherNames'],
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.parse(json['dateOfBirth'])
          : null,
      phoneNumber: json['phoneNumber'],
      email: json['email'],
      gender:
          json['gender'] != null ? Gender.getByString(json['gender']) : null,
      passport: json['passport'],
      status: json['status'] != null
          ? VerificationStatus.getByString(json['status'])
          : null,
      houseNumber: json['houseNumber'],
      streetName: json['streetName'],
      areaName: json['areaName'],
      lga: json['lga'],
      state: json['state'],
      nearestBusStop: json['nearestBusStop'],
      nearestLandmark: json['nearestLandmark'],
      picture: json['picture'],
      longitude: json['longitude'],
      latitude: json['latitude'],
      type: json['type'] != null ? AddressType.getByString(json['type']) : null,
      proofOfAddress: json['proofOfAddress'] != null
          ? ProofOfAddress.getByString(json['proofOfAddress'])
          : null,
      housePicture: json['housePicture'],
      utilityBillPicture: json['utilityBillPicture'],
      idNumber: json['idNumber'],
      idType: json['idType'] != null
          ? IdentityType.getByString(json['idType'])
          : null,
      idPicture: json['idPicture'],
      createdDate: json['createdDate'] != null
          ? DateTime.parse(json['createdDate'])
          : null,
      lastModifiedDate: json['lastModifiedDate'] != null
          ? DateTime.parse(json['lastModifiedDate'])
          : null,
      settings: json['settings'] != null
          ? VerificationConfig.fromJson(json['settings'])
          : null,
    );
  }
}
