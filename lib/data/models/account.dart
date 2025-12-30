import 'package:dav_flutter_sdk/data/enums/id_type.dart';
import 'package:dav_flutter_sdk/data/enums/proof_of_address.dart';
import 'package:dav_flutter_sdk/data/responses/account_response.dart';
import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';

class Account {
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
  String? houseNumber;
  String? streetName;
  String? areaName;
  String? lga;
  String? state;
  String? nearestBusStop;
  String? nearestLandmark;
  String? picture;
  double? longitude;
  double? latitude;
  AddressType? type;
  ProofOfAddress? proofOfAddress;
  String? housePicture;
  String? idNumber;
  IdentityType? idType;
  String? idPicture;
  DateTime? createdDate;
  DateTime? lastModifiedDate;
  DateTime? verifiedDate;
  DateTime? failedDate;
  int? verificationDuration;

  Account({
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
    this.type,
    this.proofOfAddress,
    this.housePicture,
    this.idNumber,
    this.idType,
    this.idPicture,
    this.createdDate,
    this.lastModifiedDate,
    this.verifiedDate,
    this.failedDate,
    this.verificationDuration,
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
      'idNumber': idNumber,
      'idType': idType?.name,
      'idPicture': idPicture,
      'createdDate': createdDate?.toIso8601String(),
      'lastModifiedDate': lastModifiedDate?.toIso8601String(),
      'verifiedDate': verifiedDate?.toIso8601String(),
      'failedDate': failedDate?.toIso8601String(),
      'verificationDuration': verificationDuration,
    };
  }

  factory Account.fromJson(Map<String, dynamic> json) {
    return Account(
      id: json['id'] as int?,
      referenceId: json['referenceId'] as String?,
      firstname: json['firstname'] as String?,
      lastname: json['lastname'] as String?,
      otherNames: json['otherNames'] as String?,
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.tryParse(json['dateOfBirth'])
          : null,
      phoneNumber: json['phoneNumber'] as String?,
      email: json['email'] as String?,
      gender:
          json['gender'] != null ? Gender.getByString(json['gender']) : null,
      passport: json['passport'] as String?,
      status: json['status'] != null
          ? VerificationStatus.getByString(json['status'])
          : null,
      houseNumber: json['houseNumber'] as String?,
      streetName: json['streetName'] as String?,
      areaName: json['areaName'] as String?,
      lga: json['lga'] as String?,
      state: json['state'] as String?,
      nearestBusStop: json['nearestBusStop'] as String?,
      nearestLandmark: json['nearestLandmark'] as String?,
      picture: json['picture'] as String?,
      longitude: json['longitude'] != null
          ? (json['longitude'] as num).toDouble()
          : null,
      latitude: json['latitude'] != null
          ? (json['latitude'] as num).toDouble()
          : null,
      type: json['type'] != null ? AddressType.getByString(json['type']) : null,
      proofOfAddress: json['proofOfAddress'] != null
          ? ProofOfAddress.getByString(json['proofOfAddress'])
          : null,
      housePicture: json['housePicture'] as String?,
      idNumber: json['idNumber'] as String?,
      idType: json['idType'] != null
          ? IdentityType.getByString(json['idType'])
          : null,
      idPicture: json['idPicture'] as String?,
      createdDate: json['createdDate'] != null
          ? DateTime.tryParse(json['createdDate'])
          : null,
      lastModifiedDate: json['lastModifiedDate'] != null
          ? DateTime.tryParse(json['lastModifiedDate'])
          : null,
      verifiedDate:
          json['verifiedDate'] != null && json['verifiedDate'] != 'null'
              ? DateTime.tryParse(json['verifiedDate'])
              : null,
      failedDate: json['failedDate'] != null && json['failedDate'] != 'null'
          ? DateTime.tryParse(json['failedDate'])
          : null,
      verificationDuration: json['verificationDuration'] as int?,
    );
  }

  factory Account.fromAccountResponse(AccountResponse response) {
    return Account(
      id: response.id,
      firstname: response.firstname,
      lastname: response.lastname,
      otherNames: response.otherNames,
      dateOfBirth: response.dateOfBirth,
      phoneNumber: response.phoneNumber,
      email: response.email,
      gender: response.gender,
      passport: response.passport,
      status: response.status,
      houseNumber: response.houseNumber,
      streetName: response.streetName,
      areaName: response.areaName,
      lga: response.lga,
      state: response.state,
      nearestBusStop: response.nearestBusStop,
      nearestLandmark: response.nearestLandmark,
      picture: response.picture,
      longitude: response.longitude,
      latitude: response.latitude,
      type: response.type,
      proofOfAddress: response.proofOfAddress,
      housePicture: response.housePicture,
      idNumber: response.idNumber,
      idType: response.idType,
      idPicture: response.idPicture,
      createdDate: response.createdDate,
      lastModifiedDate: response.lastModifiedDate,
    );
  }

  Account copyWith({
    int? id,
    String? referenceId,
    String? firstname,
    String? lastname,
    String? otherNames,
    DateTime? dateOfBirth,
    String? phoneNumber,
    String? email,
    Gender? gender,
    String? passport,
    VerificationStatus? status,
    String? houseNumber,
    String? streetName,
    String? areaName,
    String? lga,
    String? state,
    String? nearestBusStop,
    String? nearestLandmark,
    String? picture,
    double? longitude,
    double? latitude,
    AddressType? type,
    ProofOfAddress? proofOfAddress,
    String? housePicture,
    String? idNumber,
    IdentityType? idType,
    String? idPicture,
    DateTime? createdDate,
    DateTime? lastModifiedDate,
    DateTime? verifiedDate,
    DateTime? failedDate,
    int? verificationDuration,
  }) {
    return Account(
      id: id ?? this.id,
      referenceId: referenceId ?? this.referenceId,
      firstname: firstname ?? this.firstname,
      lastname: lastname ?? this.lastname,
      otherNames: otherNames ?? this.otherNames,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      gender: gender ?? this.gender,
      passport: passport ?? this.passport,
      status: status ?? this.status,
      houseNumber: houseNumber ?? this.houseNumber,
      streetName: streetName ?? this.streetName,
      areaName: areaName ?? this.areaName,
      lga: lga ?? this.lga,
      state: state ?? this.state,
      nearestBusStop: nearestBusStop ?? this.nearestBusStop,
      nearestLandmark: nearestLandmark ?? this.nearestLandmark,
      picture: picture ?? this.picture,
      longitude: longitude ?? this.longitude,
      latitude: latitude ?? this.latitude,
      type: type ?? this.type,
      proofOfAddress: proofOfAddress ?? this.proofOfAddress,
      housePicture: housePicture ?? this.housePicture,
      idNumber: idNumber ?? this.idNumber,
      idType: idType ?? this.idType,
      idPicture: idPicture ?? this.idPicture,
      createdDate: createdDate ?? this.createdDate,
      lastModifiedDate: lastModifiedDate ?? this.lastModifiedDate,
      verifiedDate: verifiedDate ?? this.verifiedDate,
      failedDate: failedDate ?? this.failedDate,
      verificationDuration: verificationDuration ?? this.verificationDuration,
    );
  }
}
