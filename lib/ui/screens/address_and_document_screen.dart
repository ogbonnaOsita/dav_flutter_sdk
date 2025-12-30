import 'package:dav_flutter_sdk/config.dart';
import 'package:dav_flutter_sdk/constant/configurations/theme_extension.dart';
import 'package:dav_flutter_sdk/core/utils/constants.dart';
import 'package:dav_flutter_sdk/data/enums/address_type.dart';
import 'package:dav_flutter_sdk/data/models/custom_verification_settings.dart';
import 'package:dav_flutter_sdk/data/models/place_address.dart';
import 'package:dav_flutter_sdk/dav_flutter_sdk_platform_interface.dart';
import 'package:dav_flutter_sdk/ui/widgets/custom_verification_settings_dialog.dart';
import 'package:dav_flutter_sdk/data/enums/id_type.dart';
import 'package:dav_flutter_sdk/data/enums/proof_of_address.dart';
import 'package:dav_flutter_sdk/data/models/image_result.dart';
import 'package:dav_flutter_sdk/data/requests/account_request.dart';
import 'package:dav_flutter_sdk/data/requests/address_request.dart';
import 'package:dav_flutter_sdk/data/requests/identity_request.dart';
import 'package:dav_flutter_sdk/ui/widgets/address_confirmation_form.dart';
import 'package:dav_flutter_sdk/ui/widgets/custom_text_form_field.dart';
import 'package:dav_flutter_sdk/ui/widgets/image_input.dart';
import 'package:dav_flutter_sdk/ui/widgets/custom_dropdown.dart';
import 'package:dav_flutter_sdk/ui/widgets/primary_button.dart';
import 'package:dav_flutter_sdk/ui/widgets/screen_title.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:dav_flutter_sdk/core/initialization.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:io' show Platform;
// import 'dart:io';

class AddressAndDocumentScreen extends StatefulWidget {
  final PlaceAddress selectedLocation;
  final LatLng selectedCoordinates;

  const AddressAndDocumentScreen({
    super.key,
    required this.selectedCoordinates,
    required this.selectedLocation,
  });

  @override
  State<AddressAndDocumentScreen> createState() =>
      _AddressAndDocumentScreenState();
}

class _AddressAndDocumentScreenState extends State<AddressAndDocumentScreen> {
  bool _isLoading = false;
  final _addressFormKey = GlobalKey<FormState>();
  final _formDocumentKey = GlobalKey<FormState>();
  CustomVerificationSettings? _customSettings;

  final _houseNumberController = TextEditingController();
  final _streetNameController = TextEditingController();
  final _areaNameController = TextEditingController();
  final _lgaController = TextEditingController();
  final _stateController = TextEditingController();

  // Address Screen
  String? _street;
  String? _area;
  String? _lga;
  String? _state;
  String? _houseNumber;

  // Document Screen - Using ImageResult from native DAV SDK
  IdentityType? selectedIDType;
  ProofOfAddress? utilityBillType;
  ImageResult? idImage;
  ImageResult? passportImage;
  ImageResult? buildingImage;
  ImageResult? utilityBillImage;
  final _idNumberController = TextEditingController();

  PluginThemeConfig? pluginTheme;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _houseNumber = widget.selectedLocation.streetNumber;
    _street = widget.selectedLocation.route;
    _area = widget.selectedLocation.neighborhood;
    _lga = widget.selectedLocation.administrativeAreaLevel2;
    _state = widget.selectedLocation.administrativeAreaLevel1;

    _streetNameController.text = _street ?? "";
    _areaNameController.text = _area ?? "";
    _lgaController.text = _lga ?? "";
    _stateController.text = _state ?? "";
    _houseNumberController.text = _houseNumber ?? "";
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    pluginTheme = context.pluginTheme;
  }

  Future<void> _showSettingsDialog() async {
    final result = await showDialog<CustomVerificationSettings>(
      context: context,
      builder: (context) => CustomVerificationSettingsDialog(
        initialSettings:
            _customSettings ?? CustomVerificationSettings.defaultSettings(),
      ),
    );

    if (result != null) {
      setState(() {
        _customSettings = result;
      });
    }
  }

  @override
  void dispose() {
    _houseNumberController.dispose();
    _streetNameController.dispose();
    _areaNameController.dispose();
    _lgaController.dispose();
    _stateController.dispose();
    _idNumberController.dispose();
    super.dispose();
  }

  int _currentStep = 0;
  AddressRequest? _userAddressInfo;
  IdentityRequest? _userIdentityInfo;
  AccountRequest? _userAccountInfo;
  final bool showDocumentUpload =
      InitializationManager.shouldShowIdCollection();

  final IdFieldsConfig idFieldsConfig =
      InitializationManager.getIdFieldsConfig();

  void _nextStep() {
    if (_currentStep == 0 && _userAddressInfo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please confirm your address first')),
      );
      return;
    }
    setState(() {
      _currentStep = (_currentStep + 1).clamp(
          0, showDocumentUpload && !idFieldsConfig.areAllFieldsFalse ? 1 : 0);
    });
  }

  Future<void> _requestBatteryOptimizationIfAndroid() async {
    if (!Platform.isAndroid) return;
    try {
      await DavFlutterSdkPlatform.requestBatteryOptimizationExemption();
    } catch (_) {
      // Swallow errors; proceed gracefully
    }
  }

  Future<void> _submitAddressForm() async {
    final ClientConfig pluginConfig = InitializationManager.getClientConfig();
    final AddressType addressType = InitializationManager.getAddressType();
    if (_addressFormKey.currentState!.validate()) {
      setState(() {
        _isSubmitting = true;
        _userAddressInfo = AddressRequest(
          latitude: widget.selectedCoordinates.latitude,
          longitude: widget.selectedCoordinates.longitude,
          areaName: _areaNameController.text,
          houseNumber: _houseNumberController.text,
          lga: _lgaController.text,
          streetName: _streetNameController.text,
          state: _stateController.text,
          type: addressType,
        );

        _userAccountInfo = AccountRequest(
          referenceId: pluginConfig.userInformation.userRefId,
          firstname: pluginConfig.userInformation.firstname,
          lastname: pluginConfig.userInformation.lastname,
          email: pluginConfig.userInformation.email,
          phoneNumber: pluginConfig.userInformation.phoneNumber,
          gender: pluginConfig.userInformation.gender,
        );
      });

      if (showDocumentUpload && !idFieldsConfig.areAllFieldsFalse) {
        setState(() {
          _isSubmitting = false;
        });
        _nextStep();
        return;
      }

      try {
        await DavFlutterSdkPlatform.startVerificationWithAccount(
            address: _userAddressInfo!,
            account: _userAccountInfo!,
            identity: null,
            customSettings: _customSettings);
        // Android: one-time battery optimization prompt after successful start
        await _requestBatteryOptimizationIfAndroid();
        _showVerificationStartedDialog();
      } catch (e) {
        print('Error that occurred: $e');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: pluginTheme!.background,
            content: Text(e.toString().replaceFirst('Exception: ', ''),
                style: TextStyle(color: pluginTheme!.bodyText)),
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
        }
      }
    }
  }

  Future<void> _submitDocumentForm() async {
    if (!_formDocumentKey.currentState!.validate()) {
      return;
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = true;
    });

    try {
      // Set Identity request if needed
      if (idFieldsConfig.idCard ?? false) {
        _userIdentityInfo = IdentityRequest(
          idNumber: _idNumberController.text,
          idType: selectedIDType!,
          idPicture: idImage,
        );
      }

      // Update account info
      if (idFieldsConfig.passport ?? false) {
        _userAccountInfo?.passport = passportImage;
      }

      // Update address info
      if (idFieldsConfig.proofOfAddress ?? false) {
        _userAddressInfo?.proofOfAddress = utilityBillType;
        _userAddressInfo?.utilityBillPicture = utilityBillImage;
      }

      // Set house photo
      if (idFieldsConfig.housePicture ?? false) {
        _userAddressInfo?.housePicture = buildingImage;
      }

      // Start verification
      if (idFieldsConfig.idCard ?? false) {
        await DavFlutterSdkPlatform.startVerificationWithAccount(
          address: _userAddressInfo!,
          account: _userAccountInfo!,
          identity: _userIdentityInfo!,
          customSettings: _customSettings,
        );
      } else {
        await DavFlutterSdkPlatform.startVerificationWithAccount(
          address: _userAddressInfo!,
          account: _userAccountInfo!,
          customSettings: _customSettings,
        );
      }

      // Android: one-time battery optimization prompt after successful start
      await _requestBatteryOptimizationIfAndroid();

      _showVerificationStartedDialog();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: pluginTheme?.background,
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: TextStyle(color: pluginTheme?.bodyText),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0.0,
        forceMaterialTransparency: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      backgroundColor: context.pluginTheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: Icon(Icons.settings),
                    onPressed: _showSettingsDialog,
                  ),
                ],
              ),
              !showDocumentUpload || idFieldsConfig.areAllFieldsFalse
                  ? _buildAddressConfirmation()
                  : Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: List.generate(2, (index) {
                              return Expanded(
                                child: Container(
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: index <= _currentStep
                                        ? context.pluginTheme.primary
                                        : Colors.grey.shade200,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Spacer(),
                              Text(
                                  '${_currentStep + 1} of ${showDocumentUpload && !idFieldsConfig.areAllFieldsFalse ? 2 : 1}',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: context.pluginTheme.primary)),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _currentStep == 0
                              ? _buildAddressConfirmation()
                              : Expanded(child: _buildDocumentUpload()),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
              PrimaryButton(
                  onPressed: () {
                    _currentStep == 0
                        ? _submitAddressForm()
                        : _submitDocumentForm();
                  },
                  text: !showDocumentUpload || idFieldsConfig.areAllFieldsFalse
                      ? "Submit"
                      : _currentStep == 0
                          ? "Next"
                          : "Submit",
                  isLoading: _isSubmitting),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddressConfirmation() {
    return AddressConfirmationForm(
      addressFormKey: _addressFormKey,
      houseNumberController: _houseNumberController,
      streetNameController: _streetNameController,
      areaNameController: _areaNameController,
      lgaController: _lgaController,
      stateController: _stateController,
      isLoading: _isLoading,
    );
  }

  Widget _buildDocumentUpload() {
    return Form(
      key: _formDocumentKey,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenTitle(text: "Document Upload"),
            SizedBox(height: 24),
            // ID card Fields
            if (idFieldsConfig.idCard!) _buildIdRequestField(),
            if (idFieldsConfig.idCard!) SizedBox(height: 16),
            // Proof of Address Fields
            if (idFieldsConfig.proofOfAddress!) _buildProofOfAddressField(),
            if (idFieldsConfig.proofOfAddress!) SizedBox(height: 16),

            // Passport Photo
            if (idFieldsConfig.passport!)
              ImageInput(
                label: 'Passport Photo',
                image: passportImage,
                onImageSelected: (ImageResult imageResult) {
                  setState(() => passportImage = imageResult);
                },
                onImageRemoved: () => setState(() => passportImage = null),
              ),
            if (idFieldsConfig.passport!) SizedBox(height: 16),

            // House Picture
            if (idFieldsConfig.housePicture!)
              ImageInput(
                label: 'Building Photo',
                image: buildingImage,
                onImageSelected: (ImageResult imageResult) {
                  setState(() => buildingImage = imageResult);
                },
                includeLocationOverlay: true,
                onImageRemoved: () => setState(() => buildingImage = null),
              ),
            if (idFieldsConfig.housePicture!) SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildIdRequestField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'ID Type',
              style: TextStyle(
                fontSize: 16,
              ),
            ),
            AppPallete.kRequired,
          ],
        ),
        SizedBox(height: 8),
        CustomDropdown<IdentityType>(
          value: selectedIDType,
          hint: 'Select ID type',
          items: IdentityType.values,
          displayStringForOption: (type) => type.displayName,
          onChanged: (value) {
            setState(() {
              selectedIDType = value;
            });
          },
          validator: (value) =>
              value == null ? 'Please select an ID type' : null,
        ),
        const SizedBox(
          height: 16,
        ),
        CustomTextFormField(
          controller: _idNumberController,
          label: 'ID Number',
          hintText: 'Enter ID number',
          validator: (val) {
            if (!val!.isNotEmpty) {
              return "ID Number is required";
            }
            if (selectedIDType == IdentityType.NIN && val.length != 11) {
              return "NIN number must be 11 characters";
            }
            if (selectedIDType == IdentityType.VOTERS_CARD &&
                (val.length < 17 || val.length > 19)) {
              return "Voter's card Id number must be between 17 and 19";
            }
            if (selectedIDType == IdentityType.PASSPORT &&
                (val.length < 9 || val.length > 11)) {
              return "Passport number must be between 9 and 11";
            }
            if (selectedIDType == IdentityType.DRIVERS_LICENCE &&
                val.length != 11) {
              return "Driver's License number must be 11 characters";
            }
            return null;
          },
        ),
        SizedBox(height: 16),
        ImageInput(
          label: 'Upload ID',
          image: idImage,
          onImageSelected: (ImageResult imageResult) {
            setState(() => idImage = imageResult);
          },
          onImageRemoved: () => setState(() => idImage = null),
        ),
      ],
    );
  }

  Widget _buildProofOfAddressField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Utility Bill Type',
              style: TextStyle(
                fontSize: 16,
              ),
            ),
            AppPallete.kRequired,
          ],
        ),
        SizedBox(height: 8),
        CustomDropdown<ProofOfAddress>(
          value: utilityBillType,
          hint: 'Select utility bill type',
          items: ProofOfAddress.values,
          displayStringForOption: (type) => type.displayName,
          onChanged: (value) {
            setState(() {
              utilityBillType = value;
            });
          },
          validator: (value) =>
              value == null ? 'Please select a utility bill type' : null,
        ),
        const SizedBox(
          height: 16,
        ),
        ImageInput(
          label: 'Upload Utility Bill',
          image: utilityBillImage,
          onImageSelected: (ImageResult imageResult) {
            setState(() => utilityBillImage = imageResult);
          },
          onImageRemoved: () => setState(() => utilityBillImage = null),
        ),
      ],
    );
  }

  void _showVerificationStartedDialog() async {
    final result = await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          elevation: 5.0,
          backgroundColor: pluginTheme!.background,
          child: Container(
            padding:
                EdgeInsets.only(left: 20.0, right: 20.0, bottom: 40, top: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Spacer(),
                    IconButton(
                      icon: Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                Container(
                  padding: EdgeInsets.all(14.0),
                  decoration: BoxDecoration(
                    color: Color(0xFF07AA38).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(50.0),
                  ),
                  child: Icon(
                    CupertinoIcons.checkmark_alt_circle_fill,
                    color: Color(0xFF07AA38),
                    size: 70,
                  ),
                ),
                const SizedBox(height: 16),
                Text('Submitted Successfully',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: pluginTheme!.subheadingText)),
                const SizedBox(height: 12),
                Text(
                    textAlign: TextAlign.center,
                    style: TextStyle(color: pluginTheme!.bodyText),
                    'Your verification is in progress. You will be notified once completed.')
              ],
            ),
          ),
        );
      },
    );

    if (result == null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }
}
