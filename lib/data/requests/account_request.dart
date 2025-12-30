import 'package:dav_flutter_sdk/data/enums/gender.dart';
import 'package:dav_flutter_sdk/data/models/image_result.dart';

class AccountRequest {
  String? referenceId;
  String? firstname;
  String? lastname;
  String? otherNames;
  DateTime? dateOfBirth;
  String? phoneNumber;
  String? email;
  Gender? gender;
  ImageResult? passport;

  AccountRequest(
      {this.referenceId,
      this.firstname,
      this.lastname,
      this.otherNames,
      this.dateOfBirth,
      this.phoneNumber,
      this.email,
      this.gender,
      this.passport});
}
