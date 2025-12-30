class DavNotification {
  final int? id;
  final String? channelKey;
  final String? channelName;
  final String? channelDescription;
  final String? startedTitle;
  final String? startedBody;
  final String? passedTitle;
  final String? passedBody;
  final String? failedTitle;
  final String? failedBody;

  DavNotification({
    this.id = 21,
    this.channelKey = 'address_verification',
    this.channelName = 'Polaris Digitech Limited',
    this.channelDescription = 'Verification App Notification Channel',
    this.startedTitle = 'Verification Started',
    this.startedBody =
        'Address verification process has started. Please stay at the specified location',
    this.passedTitle = 'Verification Successful!',
    this.passedBody = 'Your address has been verified!',
    this.failedTitle = 'Verification Failed!',
    this.failedBody = 'Your address verification has failed!',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'channelKey': channelKey,
      'channelName': channelName,
      'channelDescription': channelDescription,
      'startedTitle': startedTitle,
      'startedBody': startedBody,
      'passedTitle': passedTitle,
      'passedBody': passedBody,
      'failedTitle': failedTitle,
      'failedBody': failedBody,
    };
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'channelKey': channelKey,
        'channelName': channelName,
        'channelDescription': channelDescription,
        'startedTitle': startedTitle,
        'startedBody': startedBody,
        'passedTitle': passedTitle,
        'passedBody': passedBody,
        'failedTitle': failedTitle,
        'failedBody': failedBody,
      };

  factory DavNotification.fromJson(Map<String, dynamic> json) {
    DavNotification settings = DavNotification(
      id: json['id'],
      channelKey: json['channelKey'],
      channelName: json['channelName'],
      channelDescription: json['channelDescription'],
      startedTitle: json['startedTitle'],
      startedBody: json['startedBody'],
      passedTitle: json['passedTitle'],
      passedBody: json['passedBody'],
      failedTitle: json['failedTitle'],
      failedBody: json['failedBody'],
    );
    return settings;
  }

  factory DavNotification.fromMap(Map<String, dynamic> map) {
    return DavNotification(
      id: map['id']?.toInt(),
      channelKey: map['channelKey'],
      channelName: map['channelName'],
      channelDescription: map['channelDescription'],
      startedTitle: map['startedTitle'],
      startedBody: map['startedBody'],
      passedTitle: map['passedTitle'],
      passedBody: map['passedBody'],
      failedTitle: map['failedTitle'],
      failedBody: map['failedBody'],
    );
  }
}
