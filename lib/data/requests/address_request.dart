import 'package:dav_flutter_sdk/data/enums/address_type.dart';
import 'package:dav_flutter_sdk/data/enums/proof_of_address.dart';
import 'package:dav_flutter_sdk/data/models/image_result.dart';

class AddressRequest {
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
  AddressType? type = AddressType.HOME;
  ProofOfAddress? proofOfAddress;
  ImageResult? housePicture;
  ImageResult? utilityBillPicture;

  AddressRequest(
      {this.houseNumber,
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
      this.utilityBillPicture});
}
