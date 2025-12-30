# dav_flutter_sdk

A Flutter plugin for address verification and identity management.

## Getting Started

This plugin provides functionality for address verification and identity verification with customizable UI components.

For full setup and platform configuration (Android/iOS), see:

- docs/SETUP.md

## Installation

Add the following to your `pubspec.yaml`:

```yaml
dependencies:
  dav_flutter_sdk: <latest_version>
```

## Usage

### Initialization

Initialize the SDK with required parameters:

```dart
await DavFlutterSdk.initialize(
  clientKey: 'YOUR_CLIENT_KEY',
  userInformation: UserConfig(
    userRefId: 'USER_REFERENCE_ID',
    firstname: 'John',
    lastname: 'Doe',
    email: 'john.doe@example.com',
    phoneNumber: '+1234567890',
    gender: Gender.Male,
    addressType: AddressType.HOME,
  ),
  notification: DavNotification(
    id: 21,
    channelKey: 'Verification_Channel',
    channelName: 'Your App Name',
    channelDescription: 'Verification App Notification Channel',
  ),
  // Simplified theming - just provide the primary colors
  primaryLight: const Color(0xFF4A148C), // Primary color for light theme
  primaryDark: const Color(0xFF7E57C2),  // Primary color for dark theme
  // Optional configurations
  mapScreenConfig: MapScreenConfig(
    initialZoom: 16.0,
    enableSatelliteView: true,
    titleText: 'Confirm Your Location',
  ),
  // Document upload automatically enabled if any field is true
  idFieldsConfig: IdFieldsConfig(
    idCard: true,
    passport: true,
    housePicture: false,
    proofOfAddress: false,
  ),
);
```

### Starting the Verification UI

To start the verification process after initialize:

```dart
final result = await DavFlutterSdk.start(context);
```

### Checking Verification Status

```dart
final status = await DavFlutterSdk.getUserAccountStatus('USER_REFERENCE_ID');
```

### Listening to verification updates (optional)

Native background handling will emit progress updates you can listen to:

```dart
DavFlutterSdk.verificationUpdates.listen((event) {
  // event: { type: 'progress', duration: int, latitude: double, longitude: double, inBuffer: bool }
});
```

## Advanced Configuration

For advanced theme customization, you can still use the PluginThemeBuilder, but the simpler approach with primaryLight and primaryDark is recommended:

```dart
// Advanced customization (legacy approach)
final themeBuilder = PluginThemeBuilder()
    .setPrimaryColor(
      light: const Color(0xFF4A148C),
      dark: const Color(0xFF7E57C2),
    );

// Use in initialization
await DavFlutterSdk.initialize(
  // Other parameters...
  themeBuilder: themeBuilder,
);
```

For more information and detailed documentation, visit the project website or contact support.
