import 'package:dav_flutter_sdk/data/enums/verification_status.dart';

class VerificationUpdateRequest {
  int accountId;
  VerificationStatus status;
  String startTime;
  String endTime;
  int verificationDuration;
  VerificationUpdateRequest(
      {required this.accountId,
      required this.status,
      required this.verificationDuration,
      required this.startTime,
      required this.endTime});

  Map<String, dynamic> toJson() {
    return {
      'accountId': accountId,
      'status': status.name,
      'startTime': startTime,
      'endTime': endTime,
      'verificationDuration': verificationDuration
    };
  }

  factory VerificationUpdateRequest.fromJson(Map<String, dynamic> json) {
    return VerificationUpdateRequest(
        accountId: json['accountId'],
        status: VerificationStatus.getByString(json['status']),
        verificationDuration: json['verificationDuration'],
        startTime: json['startTime'],
        endTime: json['endTime']);
  }
}
