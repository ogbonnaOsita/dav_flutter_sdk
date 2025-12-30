import 'package:dav_flutter_sdk/ui/widgets/custom_text_form_field.dart';
import 'package:dav_flutter_sdk/ui/widgets/loading_indicator.dart';
import 'package:dav_flutter_sdk/ui/widgets/screen_title.dart';
import 'package:flutter/material.dart';

class AddressConfirmationForm extends StatelessWidget {
  final GlobalKey<FormState> _addressFormKey;
  final TextEditingController _houseNumberController;
  final TextEditingController _streetNameController;
  final TextEditingController _areaNameController;
  final TextEditingController _lgaController;
  final TextEditingController _stateController;
  final bool _isLoading;

  const AddressConfirmationForm({
    super.key,
    required GlobalKey<FormState> addressFormKey,
    required TextEditingController houseNumberController,
    required TextEditingController streetNameController,
    required TextEditingController areaNameController,
    required TextEditingController lgaController,
    required TextEditingController stateController,
    required bool isLoading,
  })  : _addressFormKey = addressFormKey,
        _houseNumberController = houseNumberController,
        _streetNameController = streetNameController,
        _areaNameController = areaNameController,
        _lgaController = lgaController,
        _stateController = stateController,
        _isLoading = isLoading;

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    bool isEnabled = true,
    bool required = true,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: CustomTextFormField(
        controller: controller,
        label: label,
        hintText: hintText,
        isEnabled: isEnabled,
        required: required,
        validator: validator ??
            (val) {
              if (required && (val == null || val.isEmpty)) {
                return '$label is required';
              }
              return null;
            },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const LoadingIndicator();
    }

    return Expanded(
      child: SingleChildScrollView(
        child: Form(
          key: _addressFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenTitle(text: "Address Confirmation"),
              const SizedBox(height: 24),
              _buildFormField(
                controller: _houseNumberController,
                label: "House Number",
                hintText: "Enter your house number",
              ),
              _buildFormField(
                controller: _streetNameController,
                label: "Street Name",
                hintText: "Enter your street name",
              ),
              _buildFormField(
                controller: _areaNameController,
                label: "Area Name",
                hintText: "Enter your area name",
              ),
              _buildFormField(
                controller: _lgaController,
                label: "LGA",
                hintText: "Enter your LGA",
                isEnabled: false,
              ),
              _buildFormField(
                controller: _stateController,
                label: "State",
                hintText: "Enter your state",
                isEnabled: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
