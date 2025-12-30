import 'package:flutter/material.dart';

class AppConstants {
  static const String apiKeyStorageKey = 'dav_client_key';
  static const int verificationDurationInHours = 72;
  static const int verificationMinimumInGeofenceHours = 6;
  static const double verificationGeofenceRadiusInMeters = 50.0;
  static const String verificationStatusKey = 'verification_status';
}

class AppPallete {
  static const Color kPrimaryColor = Color(0xFF283172);
  static const Color kRed = Colors.red;
  static const Color kSecondaryColor = Color(0xFFE9C475);
  static const Color kGray = Color(0x1F283172);
  static const Color kWhite = Colors.white;
  static const Color kButtonDisabled = Color(0xffE9E8E8);
  static final Color kPrimaryWithOpacity3 =
      kPrimaryColor.withValues(alpha: 0.3);
  static final Color kPrimaryWithOpacity5 =
      kPrimaryColor.withValues(alpha: 0.5);
  static final Color kPrimaryWithOpacity2 =
      kPrimaryColor.withValues(alpha: 0.2);
  static final Color kGreen = Color(0xFF07AA38);
  static final Color kGreenWithOpacity = Color(0x2907AB38);
  static const kRequired = Padding(
    padding: EdgeInsets.only(left: 6.0),
    child: Text(
      "*",
      style: TextStyle(color: AppPallete.kRed, fontSize: 18),
    ),
  );
}
