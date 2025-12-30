import 'package:dav_flutter_sdk/data/enums/id_type.dart';
import 'package:dav_flutter_sdk/data/models/image_result.dart';

class IdentityRequest {
  String? idNumber;
  IdentityType? idType;
  ImageResult? idPicture;

  IdentityRequest({this.idNumber, this.idType, this.idPicture});
}
