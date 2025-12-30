import 'package:fintech_app/providers/theme_provider.dart';
import 'package:fintech_app/services/supabase_auth_service.dart';
import 'package:fintech_app/ui/screens/address_form.dart';
import 'package:fintech_app/ui/widgets/custom_button.dart';
import 'package:fintech_app/ui/widgets/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

class PersonalInfoForm extends StatefulWidget {
  const PersonalInfoForm({super.key});

  @override
  State<StatefulWidget> createState() {
    return _PersonalInfoFormState();
  }
}

class _PersonalInfoFormState extends State<PersonalInfoForm> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _middleNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneNumberController = TextEditingController();

  final SupabaseAuthService _supabaseAuthService = SupabaseAuthService();
  String? _gender;
  DateTime? _dateOfBirth;


  final List<String> _genderOptions = ['Male', 'Female', 'Other'];

  @override
  void dispose() {
    _firstNameController.dispose();
    _middleNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneNumberController.dispose();
    super.dispose();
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
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tell us a little bit about yourself',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: context.customColors.primaryText),
                ),
                const SizedBox(height: 8),
                Text(
                  'Please add your name as it appears on your official documents and IDs.',
                  style: TextStyle(
                    fontSize: 16,
                    color: context.customColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 24),
                CustomTextField(
                    label: 'First Name', controller: _firstNameController),
                const SizedBox(height: 16),
                CustomTextField(
                    label: 'Last Name', controller: _lastNameController),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Middle Name',
                  controller: _middleNameController,
                  isRequired: false,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Email',
                  controller: _emailController,
                  customValidator: (value) {
                    // final emailExists = _authService.checkIfEmailExists(value);
                    if (value != null && value.isNotEmpty) {
                      final emailRegex =
                          RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                      if (!emailRegex.hasMatch(value)) {
                        return 'Please enter a valid email address';
                      }
                      // if(emailExists)
                    }
                    return null;
                  },
                  asyncValidator: (value) async {
                    if (value == null || value.isEmpty) return null;
                    bool emailExists =
                        await _supabaseAuthService.isEmailTaken(value);
                    if (emailExists) {
                      return 'Email address is already taken';
                    }

                    return null;
                  },
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Phone Number',
                  controller: _phoneNumberController,
                  customValidator: (value) {
                    if (value != null && value.isNotEmpty) {
                      // Basic phone number validation
                      final phoneRegex = RegExp(r'^\+?1?\d{10,14}$');
                      if (!phoneRegex.hasMatch(value)) {
                        return 'Please enter a valid phone number';
                      }
                    }
                    return null;
                  },
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),
                _buildDropdown(context),
                const SizedBox(height: 16),
                _buildDateField(context),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: CustomButton(
                    text: 'Next',
                    onPressed: _submitForm,
                    type: ButtonType.elevated,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Gender',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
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
        Container(
          decoration: BoxDecoration(
            color: context.customColors.lightBackground,
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonFormField<String>(
            dropdownColor: context.customColors.inputBackground,
            value: _gender,
            hint: const Text('Choose one'),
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
            items: _genderOptions
                .map((gender) => DropdownMenuItem(
                      value: gender,
                      child: Text(gender),
                    ))
                .toList(),
            onChanged: (value) {
              setState(() {
                _gender = value;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDateField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Date of birth',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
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
          readOnly: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: context.customColors.lightBackground,
            hintText: 'DD/MM/YY',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          onTap: () async {
            final DateTime? picked = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime(1900),
              lastDate: DateTime.now(),
            );
            if (picked != null) {
              setState(() {
                _dateOfBirth = picked;
              });
            }
          },
          controller: TextEditingController(
            text: _dateOfBirth != null
                ? '${_dateOfBirth!.day.toString().padLeft(2, '0')}/'
                    '${_dateOfBirth!.month.toString().padLeft(2, '0')}/'
                    '${_dateOfBirth!.year.toString().substring(2)}'
                : '',
          ),
        ),
      ],
    );
  }

  void _submitForm() async {
    if (_formKey.currentState!.validate()) {
      if (_gender == null || _dateOfBirth == null) {
        Fluttertoast.showToast(
          msg: "Please fill all required fields",
          toastLength: Toast.LENGTH_LONG,
        );
        return;
      }

      final personalInfo = {
        'firstName': _firstNameController.text,
        'middleName': _middleNameController.text,
        'lastName': _lastNameController.text,
        'email': _emailController.text,
        'phoneNumber': _phoneNumberController.text,
        'gender': _gender,
        'dateOfBirth': _dateOfBirth,
      };

      bool emailExists =
          await _supabaseAuthService.isEmailTaken(_emailController.text);

      if (!emailExists) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddressForm(personalInfo: personalInfo),
          ),
        );
      }
    }
  }
}
