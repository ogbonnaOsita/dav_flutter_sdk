import 'package:flutter/material.dart';

const kPrimaryColor = Color(0xff152D4C);
const kScalfordBackgroundColor = Color.fromARGB(255, 253, 253, 255);
const kSecondaryColor = Color(0xFFDFAC0E);
const kPrimaryColorDark = Color(0xff152B49);

const kWhite = Colors.white;
const kRed = Colors.red;
const kGray = Colors.grey;
const kPrimaryButtonColor = Color(0XFF283172);
const kSecondaryButtonColor = Color(0xFFDFAC0E);
const kButtonDisabled = Color(0xffE9E8E8);
const kHintColor = Colors.grey;
var kPrimaryWithOpacity3 = kPrimaryColor.withValues(alpha: 0.3);

const kBigLabelStyle =
    TextStyle(fontSize: 21, color: Colors.white, fontWeight: FontWeight.bold);
const kNormalTextStyle = TextStyle(fontSize: 14, color: Colors.white);

const kTitleLabelSize = 16.0;

const kTitleLabelStyle = TextStyle(
    color: Colors.white,
    fontSize: kTitleLabelSize,
    fontWeight: FontWeight.bold);

const kLightContentColor = Color(0xFFA9A9A9);

const kTitleContentStyle = TextStyle(color: kLightContentColor, fontSize: 14);

const kRequired = Padding(
  padding: EdgeInsets.only(left: 6.0),
  child: Text(
    "*",
    style: TextStyle(color: kRed, fontSize: 18),
  ),
);

var kAppBar = AppBar(
  // title: Text("DAV"),
  leading: kAppBarLeading,
  backgroundColor: kWhite,
  // leadingWidth: 80,
);

var kAppBarLeading = Padding(
  padding: const EdgeInsets.only(top: 8.0, left: 12),
  child: SizedBox(
    width: 40,
    height: 20,
    child: Center(
      child: Image.asset(
        'assets/images/logo_3.png',
      ),
    ),
  ),
);
