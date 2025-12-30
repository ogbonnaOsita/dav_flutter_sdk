// import 'package:fintech_app/models/user.dart';
import 'package:fintech_app/providers/theme_provider.dart';
// import 'package:fintech_app/services/auth_service.dart';
// import 'package:fintech_app/ui/screens/account_creation_success_screen.dart';
import 'package:fintech_app/ui/screens/create_credentials_screen.dart';
import 'package:fintech_app/ui/widgets/custom_button.dart';
import 'package:fintech_app/ui/widgets/custom_text_field.dart';
// import 'package:fintech_app/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:nigerian_states_and_lga/nigerian_states_and_lga.dart';

class AddressForm extends StatefulWidget {
  final Map<String, dynamic> personalInfo;
  const AddressForm({super.key, required this.personalInfo});

  @override
  State<StatefulWidget> createState() {
    return _AddressFormState();
  }
}

class _AddressFormState extends State<AddressForm> {
  String? selectedState;
  String? selectedLGA;
  final TextEditingController cityController = TextEditingController();
  final TextEditingController houseNumberController = TextEditingController();
  final TextEditingController streetController = TextEditingController();
  final TextEditingController areaNameController = TextEditingController();

  List<String> states = [];
  List<String> lgas = [];

  @override
  void initState() {
    super.initState();
    states = NigerianStatesAndLGA.allStates;
    lgas = [];
  }

  void _updateLGAs(String state) {
    setState(() {
      selectedLGA = null; // Reset LGA when state changes
      lgas = NigerianStatesAndLGA.getStateLGAs(state);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
        forceMaterialTransparency: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "What's Your Home Address?",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: context.customColors.primaryText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Please use your actual house address.",
              style: TextStyle(
                fontSize: 16,
                color: context.customColors.secondaryText,
              ),
            ),
            const SizedBox(height: 24),
            _buildDropdownField(
              context,
              label: "State of residence",
              value: selectedState,
              items: states,
              onChanged: (newValue) {
                setState(() {
                  selectedState = newValue;
                  if (newValue != null) {
                    _updateLGAs(newValue);
                  }
                });
              },
            ),
            const SizedBox(height: 16),
            _buildDropdownField(
              context,
              label: "L.G.A",
              value: selectedLGA,
              items: lgas,
              onChanged: (newValue) {
                setState(() {
                  selectedLGA = newValue;
                });
              },
            ),
            const SizedBox(height: 16),
            CustomTextField(
              label: "City",
              controller: cityController,
              hintText: "Enter a city",
            ),
            const SizedBox(height: 16),
            CustomTextField(
              label: "House Number",
              controller: houseNumberController,
              hintText: "House 9",
            ),
            const SizedBox(height: 16),
            CustomTextField(
              label: "Street Name",
              controller: streetController,
              hintText: "Name of your street",
            ),
            const SizedBox(height: 16),
            CustomTextField(
              label: "Area Name",
              controller: areaNameController,
              hintText: "Name of your area",
            ),
            const SizedBox(height: 24),
            CustomButton(
              text: 'Submit',
              onPressed: _submitForm,
              type: ButtonType.elevated,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownField(
    BuildContext context, {
    required String label,
    required String? value,
    required List<String> items,
    required void Function(String?)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: context.customColors.lightBackground,
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonFormField<String>(
            value: value,
            hint: Text('Select $label'),
            isExpanded: true,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
            items: items.map((String item) {
              return DropdownMenuItem<String>(
                value: item,
                child: Text(
                  item,
                  style: TextStyle(
                    fontSize: 14,
                    color: context.customColors.primaryText,
                  ),
                ),
              );
            }).toList(),
            onChanged: onChanged,
            dropdownColor: context.customColors.lightBackground,
            icon: const Icon(Icons.arrow_drop_down),
            style: TextStyle(
                fontSize: 14, color: context.customColors.primaryText),
          ),
        ),
      ],
    );
  }

  bool _validateForm() {
    if (selectedState == null || selectedLGA == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both State and LGA')),
      );
      return false;
    }
    if (cityController.text.isEmpty ||
        houseNumberController.text.isEmpty ||
        streetController.text.isEmpty ||
        areaNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return false;
    }
    return true;
  }

  void _submitForm() async {
    if (_validateForm()) {
      final userInfo = {
        'firstName': widget.personalInfo['firstName'],
        'middleName': widget.personalInfo['middleName'],
        'lastName': widget.personalInfo['lastName'],
        'email': widget.personalInfo['email'],
        'phoneNumber': widget.personalInfo['phoneNumber'],
        'gender': widget.personalInfo['gender'],
        'dateOfBirth': widget.personalInfo['dateOfBirth'],
        'state': selectedState!,
        'lga': selectedLGA!,
        'city': cityController.text,
        'houseNumber': houseNumberController.text,
        'streetName': streetController.text,
        'areaName': areaNameController.text,
      };

      // final authService = AuthService();
      // final success = await authService.register(user);

      // if (success) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CreateCredentialsScreen(
            userInfo: userInfo,
          ),
        ),
      );
      // }
    }
  }

  @override
  void dispose() {
    cityController.dispose();
    houseNumberController.dispose();
    streetController.dispose();
    super.dispose();
  }
}
