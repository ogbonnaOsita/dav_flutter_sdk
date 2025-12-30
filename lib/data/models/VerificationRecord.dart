class VerificationRecord {
  DateTime? startTime;
  DateTime? endTime;
  double? startLongitude;
  double? startlatitude;
  double? endLongitude;
  double? endlatitude;
  int? duration;

  VerificationRecord({this.duration, this.endLongitude, this.endTime, this.endlatitude, this.startLongitude, this.startTime, this.startlatitude});
}