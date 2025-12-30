import 'package:fintech_app/providers/theme_provider.dart';
import 'package:flutter/material.dart';

class CustomTextField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? hintText;
  final bool isRequired;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final Future<String?> Function(String?)? asyncValidator;
  final String? Function(String?)? customValidator;
  final bool obscureText;
  final int? maxLength;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final EdgeInsetsGeometry? contentPadding;

  const CustomTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.isRequired = true,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.asyncValidator,
    this.customValidator,
    this.obscureText = false,
    this.maxLength,
    this.prefixIcon,
    this.suffixIcon,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 14,
    ),
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  String? _errorText;

  Future<void> _validate(String? value) async {
    if (mounted) {
      setState(() {
        _errorText = null;
      });
    }

    String? error;

    // Required field validation
    if (widget.isRequired && (value == null || value.isEmpty)) {
      error = 'This field is required';
    }

    // Sync validation
    if (error == null && widget.customValidator != null) {
      error = widget.customValidator!(value);
    }

    // Async validation
    if (error == null && widget.asyncValidator != null) {
      error = await widget.asyncValidator!(value);
    }

    if (mounted) {
      setState(() {
        _errorText = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              widget.label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (widget.isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controller,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          obscureText: widget.obscureText,
          maxLength: widget.maxLength,
          decoration: InputDecoration(
            filled: true,
            fillColor: context.customColors.lightBackground,
            hintText: widget.hintText,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: widget.contentPadding,
            counterText: '',
            prefixIcon: widget.prefixIcon != null
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: widget.prefixIcon,
                  )
                : null,
            suffixIcon: widget.suffixIcon != null
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: widget.suffixIcon,
                  )
                : null,
            errorText: _errorText,
          ),
          onChanged: (value) => _validate(value),
          validator: (_) => _errorText,
        ),
      ],
    );
  }
}
