import 'package:flutter/material.dart';
import 'package:dav_flutter_sdk/core/utils/constants.dart';

const kInputDecorator = InputDecoration(
  filled: true,
  fillColor: Colors.white,
  border: OutlineInputBorder(
    borderSide: BorderSide.none,
    borderRadius: BorderRadius.all(
      Radius.circular(8),
    ),
  ),
  hintText: "Enter value",
  hintStyle: TextStyle(color: Colors.grey),
  focusedBorder: OutlineInputBorder(
    borderSide: BorderSide(color: AppPallete.kGray, width: 1),
    borderRadius: BorderRadius.all(
      Radius.circular(8),
    ),
  ),
  errorBorder: OutlineInputBorder(
    borderSide: BorderSide(color: Colors.red, width: 1),
    borderRadius: BorderRadius.all(
      Radius.circular(8),
    ),
  ),
);

const kFormFieldInputDecorator = InputDecoration(
  hintText: "Enter value",
  hintStyle: TextStyle(color: Colors.grey),
  focusColor: Color(0xFFF3F3F3),
  focusedBorder: UnderlineInputBorder(
    borderSide: BorderSide(color: Color(0xFFF6F6F6), width: 2),
  ),
  enabledBorder: UnderlineInputBorder(
    borderSide: BorderSide(color: Color(0xFFF6F6F6), width: 2),
  ),
);
