import 'package:dav_flutter_sdk/constant/configurations/notification_config.dart';
import 'package:dav_flutter_sdk/constant/configurations/user_config.dart';
import 'package:dav_flutter_sdk/data/enums/environment.dart';

class ClientConfig {
  final String clientKey;
  final String googleMapApiKey;
  final Environment environment;
  final UserConfig userInformation;
  final DavNotification notification;

  ClientConfig({
    required this.clientKey,
    required this.environment,
    required this.userInformation,
    required this.notification,
    required this.googleMapApiKey,
  });

  Map<String, dynamic> toJson() => {
        'clientKey': clientKey,
        'googleMapApiKey': googleMapApiKey,
        'environment': environment.name,
        'userInformation': userInformation.toJson(),
        'notification': notification.toJson(),
      };

  factory ClientConfig.fromJson(Map<String, dynamic> json) {
    return ClientConfig(
      clientKey: json['clientKey'] as String,
      googleMapApiKey: json['googleMapApiKey'] as String,
      environment: Environment.values.byName(json['environment']),
      userInformation:
          UserConfig.fromJson(json['userInformation'] as Map<String, dynamic>),
      notification: DavNotification.fromJson(
          json['notification'] as Map<String, dynamic>),
    );
  }
}
