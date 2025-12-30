import 'package:flutter/material.dart';
import 'package:dav_flutter_sdk/core/utils/constants.dart';

class CustomTextFormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hintText;
  final bool? isEnabled;
  final String? Function(String?)? validator;
  final bool required;

  const CustomTextFormField(
      {super.key,
      required this.controller,
      required this.label,
      required this.hintText,
      required this.validator,
      this.isEnabled = true,
      this.required = true});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: TextStyle(fontSize: 16)),
            if (required) AppPallete.kRequired,
          ],
        ),
        TextFormField(
          controller: controller,
          enabled: isEnabled,
          decoration: InputDecoration(
            hintStyle: TextStyle(fontSize: 16, color: Colors.grey[600]),
            hintText: hintText,
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.grey[500]!, width: 1.0),
              borderRadius: BorderRadius.circular(8),
            ),
            disabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.grey[500]!, width: 1.0),
              borderRadius: BorderRadius.circular(8),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.grey[500]!, width: 2.0),
              borderRadius: BorderRadius.circular(8),
            ),
            border: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.grey[500]!, width: 2.0),
              borderRadius: BorderRadius.circular(8),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Colors.grey[500]!,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Colors.grey[500]!,
              ),
            ),
          ),
          validator: validator,
          autovalidateMode: AutovalidateMode.onUserInteraction,
        )
      ],
    );
  }
}
