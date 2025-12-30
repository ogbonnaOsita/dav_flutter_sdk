import 'dart:convert';
import 'dart:io';

import 'package:dav_flutter_sdk/core/utils/constants.dart';
import 'package:dav_flutter_sdk/data/enums/media.dart';
import 'package:dav_flutter_sdk/data/enums/permissions.dart';
import 'package:dav_flutter_sdk/data/models/image_result.dart';
import 'package:dav_flutter_sdk/data/models/media.dart';
import 'package:dav_flutter_sdk/dav_flutter_sdk_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ImageInput extends StatefulWidget {
  final String label;
  final ImageResult? image;
  final Function(ImageResult) onImageSelected;
  final String? Function(ImageResult?)? validator;
  final Function()? onImageRemoved;

  // Camera options with default values
  final double quality;
  final double? maxWidth;
  final double? maxHeight;
  final bool includeBase64;
  final MediaType mediaType;
  final bool saveToPhotos;
  final bool includeLocationOverlay;
  final int selectionLimit;

  const ImageInput({
    super.key,
    required this.label,
    required this.onImageSelected,
    this.image,
    this.validator,
    this.onImageRemoved,
    // Default camera options
    this.quality = 0.8,
    this.maxWidth = 1200,
    this.maxHeight = 1200,
    this.includeBase64 = false,
    this.mediaType = MediaType.photo,
    this.saveToPhotos = false,
    this.includeLocationOverlay = false,
    this.selectionLimit = 1,
  });

  @override
  State<ImageInput> createState() => _ImageInputState();
}

class _ImageInputState extends State<ImageInput> {
  bool _isLoading = false;
  final _davSdk = DavFlutterSdkPlatform.instance;

  Future<void> _showImageSourceDialog(
      Function(ImageResult) onImageSelected) async {
    await showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SizedBox(
          height: 150,
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.camera_alt),
                title: Text('Take Photo'),
                onTap: () async {
                  Navigator.pop(context);
                  await _takePhoto(onImageSelected);
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library),
                title: Text('Choose from Library'),
                onTap: () async {
                  Navigator.pop(context);
                  await _pickFromGallery(onImageSelected);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _takePhoto(Function(ImageResult) onImageSelected) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final cameraOptions = _buildCameraOptions();
      final imageResult = await _davSdk.openCameraNative(cameraOptions);
      onImageSelected(imageResult);
    } on PlatformException catch (e) {
      if (e.code == 'user_cancelled') {
        return;
      } else if (e.code == 'CAMERA_PERMISSION_DENIED') {
        await _handleCameraPermissionAndRetry(onImageSelected);
      } else if (e.code == 'STORAGE_PERMISSION_DENIED') {
        await _handleStoragePermissionAndRetryCamera(onImageSelected);
      } else {
        _showErrorDialog('Failed to take photo: ${e.message}');
      }
    } catch (e) {
      _showErrorDialog('Failed to take photo: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickFromGallery(Function(ImageResult) onImageSelected) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final pickerOptions = _buildPickerOptions();
      final imageResults = await _davSdk.openImagePickerNative(pickerOptions);
      if (imageResults.isNotEmpty) {
        onImageSelected(imageResults.first);
      }
    } on PlatformException catch (e) {
      if (e.code == 'user_cancelled') {
        return;
      } else if (e.code == 'STORAGE_PERMISSION_DENIED') {
        await _handleStoragePermissionAndRetryGallery(onImageSelected);
      } else {
        _showErrorDialog('Failed to pick image: ${e.message}');
      }
    } catch (e) {
      _showErrorDialog('Failed to pick image: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Build camera options using widget properties
  CameraOptions _buildCameraOptions() {
    return CameraOptions(
      quality: widget.quality,
      maxWidth: widget.maxWidth,
      maxHeight: widget.maxHeight,
      includeBase64: widget.includeBase64,
      mediaType: widget.mediaType,
      saveToPhotos: widget.saveToPhotos,
      includeLocationOverlay: widget.includeLocationOverlay,
    );
  }

  /// Build picker options using widget properties
  PickerOptions _buildPickerOptions() {
    return PickerOptions(
      quality: widget.quality,
      maxWidth: widget.maxWidth,
      maxHeight: widget.maxHeight,
      includeBase64: widget.includeBase64,
      mediaType: widget.mediaType,
      selectionLimit: widget.selectionLimit,
    );
  }

  // Helper method for camera permission
  Future<void> _handleCameraPermissionAndRetry(
      Function(ImageResult) onImageSelected) async {
    try {
      final granted = await _davSdk.requestCameraPermissionNative();
      if (granted) {
        // Continue with camera operation without resetting loading state
        await _takePhotoDirectly(onImageSelected);
      } else {
        _showPermissionDeniedDialog('Camera');
      }
    } catch (e) {
      _showErrorDialog('Failed to request camera permission: $e');
    }
  }

  // Helper method for storage permission when coming from camera
  Future<void> _handleStoragePermissionAndRetryCamera(
      Function(ImageResult) onImageSelected) async {
    try {
      final granted = await _davSdk.requestPhotoLibraryPermissionNative();
      if (granted) {
        // Continue with camera operation without resetting loading state
        await _takePhotoDirectly(onImageSelected);
      } else {
        _showPermissionDeniedDialog('Storage');
      }
    } catch (e) {
      _showErrorDialog('Failed to request storage permission: $e');
    }
  }

  // Helper method for storage permission when coming from gallery
  Future<void> _handleStoragePermissionAndRetryGallery(
      Function(ImageResult) onImageSelected) async {
    try {
      final granted = await _davSdk.requestPhotoLibraryPermissionNative();
      if (granted) {
        // Continue with gallery operation without resetting loading state
        await _pickFromGalleryDirectly(onImageSelected);
      } else {
        _showPermissionDeniedDialog('Storage');
      }
    } catch (e) {
      _showErrorDialog('Failed to request storage permission: $e');
    }
  }

  // Direct camera operation without loading state management
  Future<void> _takePhotoDirectly(Function(ImageResult) onImageSelected) async {
    final cameraOptions = _buildCameraOptions();
    final imageResult = await _davSdk.openCameraNative(cameraOptions);
    onImageSelected(imageResult);
  }

  // Direct gallery operation without loading state management
  Future<void> _pickFromGalleryDirectly(
      Function(ImageResult) onImageSelected) async {
    final pickerOptions = _buildPickerOptions();
    final imageResults = await _davSdk.openImagePickerNative(pickerOptions);
    if (imageResults.isNotEmpty) {
      onImageSelected(imageResults.first);
    }
  }

  // Enhanced permission denied dialog with settings option
  void _showPermissionDeniedDialog(String permissionType) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$permissionType Permission Required'),
        content: Text(
            'This app needs $permissionType permission to function properly. Would you like to open settings to grant permission?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                await _davSdk.openAppSettingsNative(type: AppSettingsType.app);
              } catch (e) {
                _showErrorDialog('Failed to open settings: $e');
              }
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text("Error loading image, please select another image."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormField<ImageResult>(
      validator: widget.validator ??
          (value) {
            if (value == null) {
              return 'Please select an image';
            }
            return null;
          },
      initialValue: widget.image,
      builder: (FormFieldState<ImageResult> state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 16,
                  ),
                ),
                AppPallete.kRequired,
              ],
            ),
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.grey[500]!,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      state.value != null
                          ? 'Image selected (${state.value!.fileName ?? 'Unknown'})'
                          : 'Upload file (jpg, png)',
                      style: TextStyle(color: Colors.grey[600], fontSize: 16),
                    ),
                  ),
                  if (_isLoading)
                    Container(
                      padding:
                          EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.indigo[600]!,
                          ),
                        ),
                      ),
                    )
                  else if (state.value != null)
                    GestureDetector(
                      onTap: () {
                        if (widget.onImageRemoved != null) {
                          widget.onImageRemoved!();
                        }
                        state.didChange(null);
                      },
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Remove',
                          style: TextStyle(color: Colors.red[600]),
                        ),
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: () => _showImageSourceDialog((imageResult) {
                        widget.onImageSelected(imageResult);
                        state.didChange(imageResult);
                        state.validate();
                      }),
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.indigo.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Upload',
                          style: TextStyle(color: Colors.indigo[600]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (state.hasError)
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  state.errorText!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
            if (state.value != null && !_isLoading)
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: _buildImagePreview(state.value!, state),
              ),
          ],
        );
      },
    );
  }

  /// Build image preview widget with better error handling
  Widget _buildImagePreview(
      ImageResult imageResult, FormFieldState<ImageResult> state) {
    return Stack(
      alignment: Alignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: _buildImageWidget(imageResult),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(
              Icons.change_circle_rounded,
              color: Colors.white,
              size: 32,
            ),
            onPressed: _isLoading
                ? null
                : () => _showImageSourceDialog((imageResult) {
                      widget.onImageSelected(imageResult);
                      state.didChange(imageResult);
                      state.validate();
                    }),
          ),
        ),
      ],
    );
  }

  /// Build the actual image widget with multiple fallback strategies
  Widget _buildImageWidget(ImageResult imageResult) {
    print('Debug: ImageResult URI: ${imageResult.uri}');
    print('Debug: ImageResult fileName: ${imageResult.fileName}');
    print('Debug: ImageResult fileSize: ${imageResult.fileSize}');

    // Strategy 1: Try using the URI directly (like React Native)
    if (imageResult.uri.startsWith('file://') ||
        imageResult.uri.startsWith('/')) {
      return Image.file(
        File(imageResult.uri.startsWith('file://')
            ? imageResult.uri.substring(7)
            : imageResult.uri),
        height: 200,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          print('Error loading image from file path: $error');
          return _buildImageFallback(imageResult);
        },
      );
    }

    // Strategy 2: Try as network image if it looks like a URL
    if (imageResult.uri.startsWith('http')) {
      return Image.network(
        imageResult.uri,
        height: 200,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          print('Error loading image from network: $error');
          return _buildImageFallback(imageResult);
        },
      );
    }

    // Strategy 3: Try as asset if nothing else works
    return _buildImageFallback(imageResult);
  }

  /// Fallback widget when image loading fails or use base64 if available
  Widget _buildImageFallback(ImageResult imageResult) {
    // If we have base64 data, try to use it
    if (imageResult.base64 != null && imageResult.base64!.isNotEmpty) {
      try {
        final bytes = base64Decode(imageResult.base64!);
        return Image.memory(
          bytes,
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            print('Error loading image from base64: $error');
            return _buildPlaceholder(imageResult);
          },
        );
      } catch (e) {
        print('Error decoding base64: $e');
      }
    }

    return _buildPlaceholder(imageResult);
  }

  /// Build placeholder when all image loading strategies fail
  Widget _buildPlaceholder(ImageResult imageResult) {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported,
              size: 48,
              color: Colors.grey[400],
            ),
            SizedBox(height: 8),
            Text(
              'Image Preview Failed',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
            Text(
              '${imageResult.fileName ?? 'Unknown'} (${imageResult.width.toInt()} x ${imageResult.height.toInt()})',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 4),
            Text(
              'File: ${imageResult.uri}',
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
