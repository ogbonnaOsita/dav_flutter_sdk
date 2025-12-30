# Usage

### Initialization

The SDK requires two initialization steps:


1. **Initialize with User Configuration**:
Initialize the SDK with user-specific data when you have user information:

```dart
Future<void> _initializeDavSdk() async {
  await DavFlutterSdk.initialize(
    clientKey: 'FRT123JHIOHKH098HGH34JHIOHKH098HGH34',
    userInformation: UserConfig(
      userRefId: 'user_ref_123',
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
    primaryLight: const Color(0xFF4A148C),
    primaryDark: const Color(0xFF7E57C2),
    mapScreenConfig: MapScreenConfig(
      initialZoom: 16.0,
      enableSatelliteView: true,
      showAppBar: true,
    ),
    // Document upload step will be shown if any field is enabled
    idFieldsConfig: IdFieldsConfig(
      idCard: false,
      passport: false,
      housePicture: false,
      proofOfAddress: false,
    ),
  );
}
```

### Starting Verification

Launch the verification flow when the user needs to verify their address:

```dart
// Check if SDK is initialized
bool isInitialized = await DavFlutterSdk.isInitialized();

if (isInitialized) {
  try {
    // Start the verification process
    await DavFlutterSdk().startScreen(context);

  } catch (e) {
    // Handle errors
    print('Error during verification: $e');
  }
}
```

### Checking Verification Status

Check the user's verification status at any time:

```dart
try {
  final status = await DavFlutterSdk.getUserAccountStatus('USER_REFERENCE_ID');

  switch (status) {
    case VerificationStatus.NOT_STARTED:
      // User hasn't started verification yet
      break;
    case VerificationStatus.PENDING:
      // Verification is in progress
      break;
    case VerificationStatus.VERIFIED:
      // User is verified
      break;
    case VerificationStatus.FAILED:
      // Verification failed
      break;
  }
} catch (e) {
  print('Error checking status: $e');
}
```

### Theme Customization

The SDK uses a simplified approach for theme customization. Just provide primary colors during initialization:

```dart
await DavFlutterSdk.initialize(
  // Other parameters...
  primaryLight: const Color(0xFF4A148C), // Primary color for light theme
  primaryDark: const Color(0xFF7E57C2),  // Primary color for dark theme
);
```

The SDK will automatically generate appropriate color schemes for both light and dark themes based on these primary colors. All UI components will adapt to the system theme setting.

### Map Screen Configuration

Customize the map screen appearance and behavior:

```dart
await DavFlutterSdk.initialize(
  // Other parameters...
  mapScreenConfig: MapScreenConfig(
    initialZoom: 16.0,
    enableSatelliteView: true,
    enableHybidView: true,
    titleText: 'Confirm Your Location',
    searchHintText: 'Search for your address',
    confirmButtonText: 'Confirm Location',
  ),
);
```

### ID Collection Configuration

Configure which identity documents to collect. The document upload step is automatically enabled if any field is set to true:

```dart
await DavFlutterSdk.initialize(
  // Other parameters...
  idFieldsConfig: IdFieldsConfig(
    idCard: true,       // Requires ID card upload
    passport: true,     // Requires passport photo
    housePicture: true, // Requires building/house photo
    proofOfAddress: true, // Requires utility bill or proof of address
  ),
);
```

**Note:** If all fields are set to `false` or `idFieldsConfig` is not provided, the document upload step will be skipped entirely.

## API Reference

### Core Classes

#### DavFlutterSdk

Main entry point for the SDK.

| Method                     | Description                                       |
| -------------------------- | ------------------------------------------------- |
| `initialize()`             | Initializes the SDK with configuration parameters |
| `startScreen()`            | Launches the verification flow                    |
| `isInitialized()`          | Checks if the SDK is initialized                  |
| `getUserAccountStatus()`   | Gets the current verification status for a user   |
| `getUserAccount()`         | Gets detailed account information for a user      |

### Configuration Classes

#### UserConfig

Configures user information.

| Property      | Type        | Description                    |
| ------------- | ----------- | ------------------------------ |
| `userRefId`   | String      | Unique identifier for the user |
| `firstname`   | String      | User's first name              |
| `lastname`    | String      | User's last name               |
| `email`       | String      | User's email address           |
| `phoneNumber` | String      | User's phone number            |
| `gender`      | Gender      | User's gender                  |
| `addressType` | AddressType | Type of address being verified |

#### MapScreenConfig

Configures the map screen interface.

| Property              | Type   | Description                            |
| --------------------- | ------ | -------------------------------------- |
| `initialZoom`         | double | Initial zoom level for the map         |
| `enableSatelliteView` | bool   | Whether satellite view is enabled      |
| `enableHybidView`     | bool   | Whether hybrid view is enabled         |
| `titleText`           | String | Title text for the map screen          |
| `searchHintText`      | String | Hint text for the search input         |
| `confirmButtonText`   | String | Text for the confirmation button       |
| `showWidgetsBorder`   | bool   | Whether to show borders around widgets |
| `showAppBar`          | bool   | Whether to show the app bar            |

#### IdFieldsConfig

Configures which ID documents to collect.

| Property   | Type | Description                 |
| ---------- | ---- | --------------------------- |
| `idCard`   | bool | Whether to collect ID card  |
| `passport` | bool | Whether to collect passport |
| `housePicture`   | bool | Whether to collect Building Photo  |
| `proofOfAddress` | bool | Whether to collect proof of address |

#### DavNotification

Configures notifications for the SDK.

| Property             | Type   | Description                              |
| -------------------- | ------ | ---------------------------------------- |
| `id`                 | int    | Notification ID                          |
| `channelKey`         | String | Notification channel key                 |
| `channelName`        | String | Notification channel name                |
| `channelDescription` | String | Description for the notification channel |

### Enumerations

#### VerificationStatus

Represents the status of a user's verification.

| Value         | Description                         |
| ------------- | ----------------------------------- |
| `NOT_STARTED` | User hasn't started verification    |
| `PENDING`     | Verification is in progress         |
| `VERIFIED`    | User has been successfully verified |
| `FAILED`      | Verification has failed             |

#### Gender

Represents the user's gender.

| Value    | Description   |
| -------- | ------------- |
| `Male`   | Male gender   |
| `Female` | Female gender |
| `Other`  | Other gender  |

#### AddressType

Represents the type of address.

| Value  | Description  |
| ------ | ------------ |
| `HOME` | Home address |
| `WORK` | Work address |

#### Environment

Represents the SDK environment.

| Value        | Description            |
| ------------ | ---------------------- |
| `test`       | Test environment       |
| `production` | Production environment |


### Complete Example


```dart
import 'dart:async';
import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  StreamSubscription<AccountResponse>? _statusSubscription;
  VerificationStatus? _currentStatus;

  @override
  void initState() {
    super.initState();
    _checkStatus();  // Get initial status
    _setupStream();  // Listen for updates
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    super.dispose();
  }

  // One-time check: Get current status
  Future<void> _checkStatus() async {
    try {
      final account = await DavFlutterSdk.getUserAccountStatus('user_ref_id');
      if (mounted && account != null) {
        setState(() {
          _currentStatus = account.status;
        });
      }
    } catch (e) {
      print('Error: $e');
    }
  }

  // Stream: Real-time automatic updates
  void _setupStream() {
    _statusSubscription = DavFlutterSdk.accountStatusUpdates.listen(
      (account) {
        if (mounted) {
          setState(() {
            _currentStatus = account.status;
          });
        }
      },
    );
  }

  // Initialize DAV SDK
  Future<void> _initializeDavSdk() async {
    await DavFlutterSdk.initialize(
      clientKey: 'YOUR_CLIENT_KEY',
      userInformation: UserConfig(
        userRefId: 'user_ref_123',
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
      primaryLight: const Color(0xFF4A148C),
      primaryDark: const Color(0xFF7E57C2),
      mapScreenConfig: MapScreenConfig(
        initialZoom: 16.0,
        enableSatelliteView: true,
        showAppBar: true,
      ),
      idFieldsConfig: IdFieldsConfig(
        idCard: false,
        passport: false,
        housePicture: false,
        proofOfAddress: false,
      ),
    );
  }

  // Start verification
  Future<void> _startVerification() async {
    try {
      // Check if initialized
      bool isInitialized = await DavFlutterSdk.isInitialized();
      
      if (!isInitialized) {
        await _initializeDavSdk();
      }

      final result = await DavFlutterSdk().startScreen(context);
      if (result != null) {
        print('Verification completed: $result');
      }
    } catch (e) {
      print('Error starting verification: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Demo')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Status: ${_currentStatus?.name() ?? "Loading..."}',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: _getStatusColor(_currentStatus),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _startVerification,
              child: const Text('Start Verification'),
            ),
          ],
        ),
      ),
    );
  }
}

Color _getStatusColor(VerificationStatus? status) {
    switch (status) {
      case VerificationStatus.VERIFIED:
        return Colors.green;
      case VerificationStatus.PENDING:
        return Colors.orange;
      case VerificationStatus.FAILED:
        return Colors.red;
      case VerificationStatus.NOT_STARTED:
      default:
        return Colors.grey;
    }
  }

  /// Helper method to get icon based on verification status
  IconData _getStatusIcon(VerificationStatus? status) {
    switch (status) {
      case VerificationStatus.VERIFIED:
        return Icons.check_circle;
      case VerificationStatus.PENDING:
        return Icons.hourglass_empty;
      case VerificationStatus.FAILED:
        return Icons.error;
      case VerificationStatus.NOT_STARTED:
      default:
        return Icons.pending;
    }
  }
```