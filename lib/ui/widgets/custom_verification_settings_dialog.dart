import 'package:flutter/material.dart';
import 'package:dav_flutter_sdk/data/models/custom_verification_settings.dart';
// import 'package:dav_flutter_sdk/ui/widgets/custom_text_form_field.dart';

class CustomVerificationSettingsDialog extends StatefulWidget {
  final CustomVerificationSettings initialSettings;

  const CustomVerificationSettingsDialog({
    Key? key,
    required this.initialSettings,
  }) : super(key: key);

  @override
  State<CustomVerificationSettingsDialog> createState() =>
      _CustomVerificationSettingsDialogState();
}

class _CustomVerificationSettingsDialogState
    extends State<CustomVerificationSettingsDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _windowController;
  late final TextEditingController _thresholdController;
  late final TextEditingController _radiusController;

  @override
  void initState() {
    super.initState();
    _windowController = TextEditingController(
        text: widget.initialSettings.verificationWindow.toString());
    _thresholdController = TextEditingController(
        text: widget.initialSettings.verificationThreshold.toString());
    _radiusController = TextEditingController(
        text: widget.initialSettings.bufferRadius.toString());
  }

  @override
  void dispose() {
    _windowController.dispose();
    _thresholdController.dispose();
    _radiusController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Custom Verification Settings',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _windowController,
                decoration: InputDecoration(
                  labelText: 'Verification Window (minutes)',
                  hintText: 'Enter verification window',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter verification window';
                  }
                  final window = int.tryParse(value);
                  if (window == null || window <= 0) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _thresholdController,
                decoration: InputDecoration(
                  labelText: 'Verification Threshold (minutes)',
                  hintText: 'Enter verification threshold',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter verification threshold';
                  }
                  final threshold = int.tryParse(value);
                  if (threshold == null || threshold <= 0) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _radiusController,
                decoration: InputDecoration(
                  labelText: 'Buffer Radius (meters)',
                  hintText: 'Enter buffer radius',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter buffer radius';
                  }
                  final radius = double.tryParse(value);
                  if (radius == null || radius <= 0) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancel'),
                  ),
                  SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        final settings = CustomVerificationSettings(
                          verificationWindow: int.parse(_windowController.text),
                          verificationThreshold:
                              int.parse(_thresholdController.text),
                          bufferRadius: double.parse(_radiusController.text),
                        );
                        Navigator.pop(context, settings);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(0, 40),
                    ),
                    child: Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
