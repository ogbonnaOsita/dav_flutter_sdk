# DAV Flutter SDK - Complete Integration Guide

> **Version:** 1.0.1+9  
> **Last Updated:** October 20, 2025  
> **Minimum Requirements:** Flutter 3.3.0+, Dart 3.6.0+, iOS 14.0+, Android API 23+

---

## 📋 Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Installation](#installation)
4. [Android Setup](#android-setup)
5. [iOS Setup](#ios-setup)
6. [Flutter/Dart Integration](#flutterdart-integration)
7. [SDK Initialization](#sdk-initialization)
8. [Starting Verification](#starting-verification)
9. [Monitoring Verification Status](#monitoring-verification-status)
10. [Real-time Updates](#real-time-updates)
11. [Complete Example](#complete-example)
12. [Troubleshooting](#troubleshooting)
13. [Best Practices](#best-practices)

---

## Overview

The DAV Flutter SDK is a comprehensive Digital Address Verification solution that provides:

- ✅ **Background location monitoring** with geofencing
- ✅ **Native iOS (Swift) and Android (Kotlin)** implementations
- ✅ **Automatic retry mechanism** with exponential backoff
- ✅ **Complete verification UI flow** (permissions, map, ID collection)
- ✅ **Real-time status updates** via event streams
- ✅ **Battery-optimized** background processing

---

## Prerequisites

### Required Accounts & API Keys

1. **Google Maps API Key**

   - Enable the following APIs:
     - Maps SDK for Android
     - Maps SDK for iOS
     - Places API
     - Geocoding API
   - Create API key and restrict it appropriately

2. **DAV Backend Access**

   - Contact DAV provider for your `clientKey`

3. **Development Environment**
   - Flutter SDK 3.3.0 or higher
   - Xcode 14+ (for iOS)
   - Android Studio with SDK 23+ (for Android)
   - CocoaPods (for iOS dependencies)

---

## Installation

### Step 1: Add to pubspec.yaml

Add the DAV Flutter SDK to your project's `pubspec.yaml`:

```yaml
dependencies:
  # DAV Flutter SDK
  dav_flutter_sdk: ^1.0.1
```

Then run:

```bash
flutter pub get
```

---

## Android Setup

### Step 1: Update `android/app/build.gradle`

#### Requirements

##### Development Environment

- **Android Studio**: Flamingo (2022.2.1) or newer
- **JDK**: 11 or newer

##### Project Configuration

- **minSdk**: 23
- **targetSdk**: 36
- **compileSdk**: 36
- **Android Gradle Plugin**: 8.0+

##### Required Dependencies

```gradle
android {
    defaultConfig {
        minSdk 23
        targetSdk 36
        multiDexEnabled true
    }

    compileOptions {
        coreLibraryDesugaringEnabled true
        sourceCompatibility JavaVersion.VERSION_11
        targetCompatibility JavaVersion.VERSION_11
    }
}

dependencies {
    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'
}
```

##### Configuration for Kotlin DSL (build.gradle.kts)
```gradle
android {
    compileSdk = 34

    defaultConfig {
        minSdk = 23
        targetSdk = 34
        multiDexEnabled = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}
```

#### Key Differences: Groovy vs Kotlin DSL

| Configuration | Groovy (`.gradle`) | Kotlin DSL (`.gradle.kts`) |
|---------------|-------------------|---------------------------|
| Property assignment | `minSdk 23` | `minSdk = 23` |
| Boolean properties | `multiDexEnabled true` | `multiDexEnabled = true` |
| Core library desugaring | `coreLibraryDesugaringEnabled true` | `isCoreLibraryDesugaringEnabled = true` |
| Dependencies | `coreLibraryDesugaring 'lib:1.0'` | `coreLibraryDesugaring("lib:1.0")` |
| String quotes | Single or double `'lib'` or `"lib"` | Double quotes only `"lib"` |


### Step 2: Update `android/app/src/main/AndroidManifest.xml`

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <!-- ================================== -->
    <!-- REQUIRED PERMISSIONS -->
    <!-- ================================== -->

    <!-- Network -->
    <uses-permission android:name="android.permission.INTERNET" />

    <!-- Location Permissions -->
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />

    <!-- Background Services -->
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />

    <!-- Camera and Media (for ID capture) -->
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES" /> <!-- Android 13+ -->
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"
                     android:maxSdkVersion="32" /> <!-- Android 12 and lower -->

    <!-- Notifications (Android 13+) -->
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />

    <!-- Boot Receiver (optional but recommended) -->
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />

    <application
        android:name="${applicationName}"
        android:label="@string/app_name"
        android:icon="@mipmap/ic_launcher">

        <!-- ================================== -->
        <!-- GOOGLE MAPS API KEY -->
        <!-- ================================== -->
        <meta-data android:name="com.google.android.geo.API_KEY" android:value="YOUR_GOOGLE_API_KEY" />

        <!-- ================================== -->
        <!-- NATIVE VERIFICATION SERVICES -->
        <!-- ================================== -->

        <!-- Location Verification Service (Native) -->
        <service
            android:name="com.example.dav_flutter_sdk.LocationVerificationService"
            android:foregroundServiceType="location"
            android:enabled="true"
            android:exported="false" />

        <!-- Boot Receiver (resumes verification after reboot) -->
        <receiver
            android:name="com.example.dav_flutter_sdk.VerificationBootReceiver"
            android:enabled="true"
            android:exported="false">
            <intent-filter android:priority="1000">
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
                <category android:name="android.intent.category.DEFAULT" />
            </intent-filter>
        </receiver>

        <!-- Main Activity -->
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">

            <meta-data
              android:name="io.flutter.embedding.android.NormalTheme"
              android:resource="@style/NormalTheme" />

            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>

        <meta-data
            android:name="flutterEmbedding"
            android:value="2" />
    </application>

    <!-- Optional: Process Text Query (for text selection) -->
    <queries>
        <intent>
            <action android:name="android.intent.action.PROCESS_TEXT"/>
            <data android:mimeType="text/plain"/>
        </intent>
    </queries>
</manifest>
```

### Step 3: ProGuard Rules (for Release Builds)

If using code obfuscation, add to `android/app/proguard-rules.pro`:

```proguard
# Keep DAV SDK classes
-keep class com.example.dav_flutter_sdk.** { *; }

# Keep Google Maps
-keep class com.google.android.gms.maps.** { *; }
-keep interface com.google.android.gms.maps.** { *; }

# Keep WorkManager
-keep class androidx.work.** { *; }
```

---

## iOS Setup

### Step 1: Update `ios/Podfile`

```ruby
# Uncomment this line and set minimum iOS version
platform :ios, '14.0'

# CocoaPods analytics sends network stats synchronously affecting flutter build latency.
ENV['COCOAPODS_DISABLE_STATS'] = 'true'

project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}

def flutter_root
  generated_xcode_build_settings_path = File.expand_path(File.join('..', 'Flutter', 'Generated.xcconfig'), __FILE__)
  unless File.exist?(generated_xcode_build_settings_path)
    raise "#{generated_xcode_build_settings_path} must exist. If you're running pod install manually, make sure flutter pub get is executed first"
  end

  File.foreach(generated_xcode_build_settings_path) do |line|
    matches = line.match(/FLUTTER_ROOT\=(.*)/)
    return matches[1].strip if matches
  end
  raise "FLUTTER_ROOT not found in #{generated_xcode_build_settings_path}. Try deleting Generated.xcconfig, then run flutter pub get"
end

require File.expand_path(File.join('packages', 'flutter_tools', 'bin', 'podhelper'), flutter_root)

flutter_ios_podfile_setup

# Add Google Maps SDK
pod 'GoogleMaps'

target 'Runner' do
  use_frameworks!
  use_modular_headers!

  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))

  target 'RunnerTests' do
    inherit! :search_paths
  end
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
  end
end
```

### Step 2: Update `ios/Runner/Info.plist`

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- ================================== -->
    <!-- GOOGLE MAPS API KEY -->
    <!-- ================================== -->
    <key>GoogleMapsApiKey</key>
    <string>YOUR_GOOGLE_MAPS_API_KEY_HERE</string>

    <!-- ================================== -->
    <!-- LOCATION PERMISSIONS -->
    <!-- ================================== -->
    <key>NSLocationWhenInUseUsageDescription</key>
    <string>This app needs access to your location to verify your address.</string>

    <key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
    <string>This app needs continuous access to your location to perform address verification, even when the app is in the background.</string>

    <!-- ================================== -->
    <!-- BACKGROUND MODES -->
    <!-- ================================== -->
    <key>UIBackgroundModes</key>
    <array>
        <string>fetch</string>
        <string>processing</string>
        <string>location</string>
    </array>

    <!-- ================================== -->
    <!-- BACKGROUND TASK IDENTIFIERS -->
    <!-- ================================== -->
    <key>BGTaskSchedulerPermittedIdentifiers</key>
    <array>
        <string>com.dav.refresh</string>
        <string>com.dav.processing</string>
        <string>com.dav.updateRetry</string>
    </array>

    <!-- ================================== -->
    <!-- CAMERA & PHOTO PERMISSIONS -->
    <!-- ================================== -->
    <key>NSCameraUsageDescription</key>
    <string>This app needs camera access to capture your ID documents.</string>

    <key>NSPhotoLibraryUsageDescription</key>
    <string>This app needs photo library access to select ID document images.</string>
</dict>
</plist>
```

### Step 3: Update `ios/Runner/AppDelegate.swift`

```ruby
import Flutter
import UIKit

#Import the GoogleMaps SDK
import GoogleMaps
import dav_flutter_sdk

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    # Add your goolge maps api key (Read from info.plist)
    if let apiKey = Bundle.main.object(forInfoDictionaryKey: "GoogleMapsApiKey") as? String {
      GMSServices.provideAPIKey(apiKey)
    } else {
        fatalError("Google Maps API key not found in Info.plist")
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

### Step 4: Install iOS Dependencies

```bash
cd ios
pod install
cd ..
```

---

## Flutter/Dart Integration

### Step 1: Create DAV Configuration File

Create `lib/utils/dav_config.dart`:

```dart
import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool _isInitialized = false;

class DavConfig {
  // Check if DAV is initialized
  bool get isInitialized => _isInitialized;

  /// Initialize DAV SDK with user data
  /// This should be called ONCE after user login
  Future<bool> initializeWithUser({
    required String userRefId,
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    Gender gender = Gender.Male,
    AddressType addressType = AddressType.HOME,
  }) async {
    if (_isInitialized) {
      debugPrint('DAV SDK already initialized');
      return true;
    }

    try {
      debugPrint('Initializing DAV SDK with user data...');

      await DavFlutterSdk.initialize(
        // Your backend client key
        clientKey: 'YOUR_CLIENT_KEY_HERE (FRT123JHIOHKH098HGH34JHIOHKH098HGH34)', 

        // User information
        userInformation: UserConfig(
          userRefId: userRefId,
          firstname: firstName,
          lastname: lastName,
          email: email,
          phoneNumber: phoneNumber,
          gender: gender,
          addressType: addressType,
        ),

        // Notification configuration
        notification: DavNotification(
          id: 21,
          channelKey: 'verification_channel',
          channelName: 'Your App Name',
          channelDescription: 'Address Verification Notifications',
        ),

        // Map screen customization
        mapScreenConfig: MapScreenConfig(
          initialZoom: 16.0,
          enableSatelliteView: true,
          enableHybidView: true,
          titleText: 'Confirm Your Location',
          searchHintText: 'Search for your address',
          confirmButtonText: 'Confirm Location',
        ),

        // Theme colors
        primaryLight: const Color(0xFF4A148C),
        primaryDark: const Color(0xFF7E57C2),

        // ID collection settings - document upload step automatically enabled if any field is true
        idFieldsConfig: IdFieldsConfig(
          idCard: true,
          passport: true,
          housePicture: false,
          proofOfAddress: false,
        ),
      );

      // Verify initialization
      final isSDKInitialized = await DavFlutterSdk.isInitialized();
      if (isSDKInitialized) {
        debugPrint('✅ DAV SDK initialized successfully');
        _isInitialized = true;
        return true;
      } else {
        debugPrint('❌ DAV SDK initialization failed');
        _isInitialized = false;
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error initializing DAV SDK: $e');
      _isInitialized = false;
      return false;
    }
  }

  /// Reset initialization state (e.g., on logout)
  void reset() {
    _isInitialized = false;
    debugPrint('DAV SDK reset');
  }
}

// Provider for DavConfig (if using Riverpod)
final davConfigProvider = Provider<DavConfig>((ref) => DavConfig());
```

### Step 2: Create Account Status Provider

Create `lib/providers/account_status_provider.dart`:

```dart
import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider for checking verification status
final accountStatusProvider = AutoDisposeAsyncNotifierProvider<
    AccountStatusNotifier, VerificationStatus?>(() {
  return AccountStatusNotifier();
});

class AccountStatusNotifier
    extends AutoDisposeAsyncNotifier<VerificationStatus?> {

  @override
  Future<VerificationStatus?> build() async {
    // Get current user (adjust based on your auth system)
    final userRefId = _getCurrentUserRefId();

    if (userRefId == null) {
      return VerificationStatus.NOT_STARTED;
    }

    try {
      final status = await DavFlutterSdk.getUserAccountStatus(userRefId);
      return status;
    } catch (e) {
      debugPrint('Error checking verification status: $e');
      return VerificationStatus.NOT_STARTED;
    }
  }

  /// Manually refresh the status
  Future<void> checkStatus() async {
    state = const AsyncValue.loading();

    final userRefId = _getCurrentUserRefId();

    if (userRefId == null) {
      state = const AsyncValue.data(VerificationStatus.NOT_STARTED);
      return;
    }

    try {
      final status = await DavFlutterSdk.getUserAccountStatus(userRefId);
      state = AsyncValue.data(status);
    } catch (e) {
      debugPrint('Error checking status: $e');
      state = const AsyncValue.data(VerificationStatus.NOT_STARTED);
    }
  }

  // Helper method - implement based on your auth system
  String? _getCurrentUserRefId() {
    // TODO: Get from your auth provider
    return 'USER_REF_ID';
  }
}
```

---

## SDK Initialization

### When to Initialize

Initialize the DAV SDK **after user login** and **before** starting verification:

```dart
// In your login success handler or home screen initialization
Future<void> _initializeDav() async {
  final davConfig = ref.read(davConfigProvider);

  final success = await davConfig.initializeWithUser(
    userRefId: currentUser.id,
    firstName: currentUser.firstName,
    lastName: currentUser.lastName,
    email: currentUser.email,
    phoneNumber: currentUser.phoneNumber,
    gender: Gender.Male, // or Gender.Female
    addressType: AddressType.HOME, // or AddressType.WORK, AddressType.OTHER
  );

  if (success) {
    print('DAV SDK ready to use');
  } else {
    print('DAV SDK initialization failed');
  }
}
```

---

## Starting Verification

### Option 1: Using Instance Method (Deprecated)

```dart
@Deprecated('Use DavFlutterSdk.start(context) instead')
final result = await DavFlutterSdk().startScreen(context);
```

### Option 2: Using Static Method (Recommended)

```dart
// Ensure DAV is initialized first
final davConfig = ref.read(davConfigProvider);
if (!davConfig.isInitialized) {
  // Initialize first
  final success = await davConfig.initializeWithUser(/* user data */);
  if (!success) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to start verification. Please try again.'),
        backgroundColor: Colors.red,
      ),
    );
    return;
  }
}

// Start verification UI
try {
  final result = await DavFlutterSdk.start(context);

  if (result != null) {
    debugPrint('Verification flow completed: $result');
    // Refresh status
    await ref.read(accountStatusProvider.notifier).checkStatus();
  } else {
    debugPrint('Verification flow was cancelled');
  }
} catch (e) {
  debugPrint('Error starting verification: $e');
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Error: ${e.toString()}'),
      backgroundColor: Colors.red,
    ),
  );
}
```

---

## Monitoring Verification Status

### Method 1: Direct Status Check

```dart
Future<void> _checkVerificationStatus() async {
  try {
    final status = await DavFlutterSdk.getUserAccountStatus(userRefId);

    switch (status) {
      case VerificationStatus.NOT_STARTED:
        print('User has not started verification');
        break;
      case VerificationStatus.PENDING:
        print('Verification is in progress');
        break;
      case VerificationStatus.VERIFIED:
        print('User is verified ✅');
        break;
      case VerificationStatus.FAILED:
        print('Verification failed ❌');
        break;
    }
  } catch (e) {
    debugPrint('Error checking status: $e');
  }
}
```

### Method 2: Using Provider (Recommended)

```dart
class MyWidget extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(accountStatusProvider);

    return statusAsync.when(
      data: (status) {
        if (status == null) {
          return Text('Status unknown');
        }

        return Text('Status: ${status.name}');
      },
      loading: () => CircularProgressIndicator(),
      error: (err, stack) => Text('Error: $err'),
    );
  }
}
```

---

## Real-time Updates

### Listening to Verification Progress

```dart
class MyHomePage extends StatefulWidget {
  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  StreamSubscription<Map<String, dynamic>>? _verificationSubscription;
  StreamSubscription<AccountResponse>? _statusSubscription;

  Map<String, dynamic>? _latestUpdate;
  VerificationStatus? _currentStatus;

  @override
  void initState() {
    super.initState();
    _setupStreams();
  }

  void _setupStreams() {
    // Listen to verification progress updates
    _verificationSubscription = DavFlutterSdk.verificationUpdates.listen(
      (update) {
        setState(() {
          _latestUpdate = update;
        });

        debugPrint('Verification update: $update');
        // update contains: { type, duration, latitude, longitude, inBuffer }
      },
      onError: (error) {
        debugPrint('Error in verification updates: $error');
      },
    );

    // Listen to account status changes (RECOMMENDED)
    _statusSubscription = DavFlutterSdk.accountStatusUpdates.listen(
      (account) {
        setState(() {
          _currentStatus = account.status;

          // Clear progress when verification completes
          if (account.status == VerificationStatus.VERIFIED ||
              account.status == VerificationStatus.FAILED) {
            _latestUpdate = null;
          }
        });

        debugPrint('Status changed to: ${account.status}');

        // Show notification to user
        if (account.status == VerificationStatus.VERIFIED) {
          _showSuccessMessage('Verification completed! ✅');
        } else if (account.status == VerificationStatus.FAILED) {
          _showErrorMessage('Verification failed. Please try again.');
        }
      },
      onError: (error) {
        debugPrint('Error in status stream: $error');
      },
    );
  }

  @override
  void dispose() {
    _verificationSubscription?.cancel();
    _statusSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Show verification status
          if (_currentStatus != null)
            _buildStatusBadge(_currentStatus!),

          // Show live progress
          if (_latestUpdate != null)
            _buildProgressCard(_latestUpdate!),

          // Start verification button
          ElevatedButton(
            onPressed: () async {
              await DavFlutterSdk.start(context);
            },
            child: Text('Start Verification'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(VerificationStatus status) {
    Color color;
    String text;
    IconData icon;

    switch (status) {
      case VerificationStatus.NOT_STARTED:
        color = Colors.grey;
        text = 'Not Started';
        icon = Icons.pending_outlined;
        break;
      case VerificationStatus.PENDING:
        color = Colors.orange;
        text = 'In Progress';
        icon = Icons.pending;
        break;
      case VerificationStatus.VERIFIED:
        color = Colors.green;
        text = 'Verified';
        icon = Icons.verified;
        break;
      case VerificationStatus.FAILED:
        color = Colors.red;
        text = 'Failed';
        icon = Icons.error_outline;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard(Map<String, dynamic> update) {
    final duration = update['duration'] as int? ?? 0;
    final inBuffer = update['inBuffer'] as bool? ?? false;

    // Convert milliseconds to readable time
    final hours = duration ~/ (60 * 60 * 1000);
    final minutes = (duration % (60 * 60 * 1000)) ~/ (60 * 1000);

    return Card(
      margin: EdgeInsets.all(16),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Verification in Progress',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  inBuffer ? Icons.check_circle : Icons.location_off,
                  color: inBuffer ? Colors.green : Colors.red,
                ),
                SizedBox(width: 8),
                Text(
                  inBuffer ? 'Inside verification zone' : 'Outside verification zone',
                ),
              ],
            ),
            SizedBox(height: 8),
            Text('Time accumulated: ${hours}h ${minutes}m'),
          ],
        ),
      ),
    );
  }

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}
```

---

# Verification Status Management

This guide shows you how to check and stream verification status updates in your app using the DAV Flutter SDK.

## Table of Contents

- [Checking Verification Status (One-Time Check)](#checking-verification-status-one-time-check)
- [Streaming Verification Status (Real-Time Updates)](#streaming-verification-status-real-time-updates)
- [Complete Implementation Example](#complete-implementation-example)
- [Verification Status Types](#verification-status-types)
- [Best Practices](#best-practices)

---

## Checking Verification Status (One-Time Check)

Use this method when you need to check the verification status at a specific point in time (e.g., when a screen loads, after user action).

### Basic Status Check
```dart
try {
  final account = await DavFlutterSdk.getAccountStatus();
  
  if (account != null) {
    final status = account.status;
    
    switch (status) {
      case VerificationStatus.NOT_STARTED:
        // User hasn't started verification yet
        print('Verification not started');
        break;
      case VerificationStatus.PENDING:
        // Verification is in progress
        print('Verification in progress');
        break;
      case VerificationStatus.VERIFIED:
        // User is verified
        print('User is verified');
        break;
      case VerificationStatus.FAILED:
        // Verification failed
        print('Verification failed');
        break;
    }
  } else {
    print('Unable to retrieve account status');
  }
} catch (e) {
  print('Error checking status: $e');
}
```

### Checking if SDK is Initialized

Before checking status, you may want to verify the SDK is initialized:
```dart
bool isInitialized = await DavFlutterSdk.isInitialized();

if (isInitialized) {
  final account = await DavFlutterSdk.getAccountStatus();
  // Handle status
} else {
  // Initialize SDK first
  await DavFlutterSdk.initialize(/* your config */);
}
```

---

## Streaming Verification Status (Real-Time Updates)

Use streams when you want your UI to automatically update whenever the verification status changes, without manual polling.

### Setting Up Status Stream
```dart
import 'dart:async';
import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:flutter/material.dart';

class MyScreen extends StatefulWidget {
  const MyScreen({super.key});

  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  // Stream subscription
  StreamSubscription<AccountResponse>? _statusSubscription;
  
  // Current status
  VerificationStatus? _currentStatus;

  @override
  void initState() {
    super.initState();
    _setupStatusStream();
  }

  @override
  void dispose() {
    // IMPORTANT: Cancel subscription to prevent memory leaks
    _statusSubscription?.cancel();
    super.dispose();
  }

  void _setupStatusStream() {
    _statusSubscription = DavFlutterSdk.accountStatusUpdates.listen(
      (account) {
        if (mounted) {
          setState(() {
            _currentStatus = account.status;
          });
          
          // Handle status change
          _handleStatusChange(account.status);
        }
      },
      onError: (error) {
        print('Error in status stream: $error');
      },
    );
  }

  void _handleStatusChange(VerificationStatus status) {
    switch (status) {
      case VerificationStatus.NOT_STARTED:
        print('User needs to start verification');
        break;
      case VerificationStatus.PENDING:
        print('Verification in progress');
        break;
      case VerificationStatus.VERIFIED:
        print('User verified successfully!');
        // Maybe show a success dialog or navigate
        break;
      case VerificationStatus.FAILED:
        print('Verification failed');
        // Show error message or retry option
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verification Status')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Display current status
            Text('Status: ${_currentStatus?.toString() ?? "Unknown"}'),
            
            // Show verified badge
            if (_currentStatus == VerificationStatus.VERIFIED)
              const Icon(Icons.verified, color: Colors.blue, size: 48),
            
            // Show pending indicator
            if (_currentStatus == VerificationStatus.PENDING)
              const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
```

### Streaming Verification Progress Updates

In addition to status updates, you can also stream detailed verification progress:
```dart
StreamSubscription<Map<String, dynamic>>? _verificationSubscription;
Map<String, dynamic>? _latestVerificationUpdate;

void _setupVerificationProgressStream() {
  _verificationSubscription = DavFlutterSdk.verificationUpdates.listen(
    (update) {
      if (mounted) {
        setState(() {
          _latestVerificationUpdate = update;
        });
        
        // Access verification details
        final duration = update['duration'] as int?;
        final inBuffer = update['inBuffer'] as bool?;
        final elapsedTime = update['elapsedTime'] as int?;
        
        print('Duration: $duration ms');
        print('In Zone: $inBuffer');
        print('Elapsed: $elapsedTime ms');
      }
    },
    onError: (error) {
      print('Error in verification updates: $error');
    },
  );
}

@override
void dispose() {
  _statusSubscription?.cancel();
  _verificationSubscription?.cancel(); // Don't forget this!
  super.dispose();
}
```

---

## Complete Implementation Example

Here's a complete example combining both status checking and streaming:
```dart
import 'dart:async';
import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:flutter/material.dart';

class VerificationStatusScreen extends StatefulWidget {
  const VerificationStatusScreen({super.key});

  @override
  State<VerificationStatusScreen> createState() => _VerificationStatusScreenState();
}

class _VerificationStatusScreenState extends State<VerificationStatusScreen> {
  StreamSubscription<AccountResponse>? _statusSubscription;
  StreamSubscription<Map<String, dynamic>>? _verificationSubscription;
  
  VerificationStatus? _currentStatus;
  Map<String, dynamic>? _verificationProgress;

  @override
  void initState() {
    super.initState();
    _setupStreams();
    _checkInitialStatus();
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    _verificationSubscription?.cancel();
    super.dispose();
  }

  /// Setup real-time streams
  void _setupStreams() {
    // Status stream
    _statusSubscription = DavFlutterSdk.accountStatusUpdates.listen(
      (account) {
        if (mounted) {
          setState(() {
            _currentStatus = account.status;
            
            // Clear progress when verification completes or fails
            if (account.status == VerificationStatus.VERIFIED ||
                account.status == VerificationStatus.FAILED ||
                account.status == VerificationStatus.NOT_STARTED) {
              _verificationProgress = null;
            }
          });
        }
      },
      onError: (error) => print('Status stream error: $error'),
    );

    // Verification progress stream
    _verificationSubscription = DavFlutterSdk.verificationUpdates.listen(
      (update) {
        if (mounted) {
          setState(() {
            _verificationProgress = update;
          });
        }
      },
      onError: (error) => print('Verification stream error: $error'),
    );
  }

  /// Check initial status (one-time check)
  Future<void> _checkInitialStatus() async {
    try {
      final isInitialized = await DavFlutterSdk.isInitialized();
      
      if (isInitialized) {
        final account = await DavFlutterSdk.getAccountStatus();
        
        if (mounted && account != null) {
          setState(() {
            _currentStatus = account.status;
          });
        }
      }
    } catch (e) {
      print('Error checking initial status: $e');
    }
  }

  /// Manually refresh status
  Future<void> _refreshStatus() async {
    try {
      final account = await DavFlutterSdk.getAccountStatus();
      
      if (mounted && account != null) {
        setState(() {
          _currentStatus = account.status;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status: ${account.status}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verification Status'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshStatus,
            tooltip: 'Refresh Status',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshStatus,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildStatusCard(),
            const SizedBox(height: 16),
            if (_currentStatus == VerificationStatus.PENDING)
              _buildProgressCard(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await DavFlutterSdk().startScreen(context);
        },
        child: const Icon(Icons.location_on),
      ),
    );
  }

  Widget _buildStatusCard() {
    String statusText;
    IconData statusIcon;
    Color statusColor;

    switch (_currentStatus) {
      case VerificationStatus.VERIFIED:
        statusText = 'Verified';
        statusIcon = Icons.verified;
        statusColor = Colors.green;
        break;
      case VerificationStatus.PENDING:
        statusText = 'In Progress';
        statusIcon = Icons.pending;
        statusColor = Colors.orange;
        break;
      case VerificationStatus.FAILED:
        statusText = 'Failed';
        statusIcon = Icons.error_outline;
        statusColor = Colors.red;
        break;
      case VerificationStatus.NOT_STARTED:
      default:
        statusText = 'Not Started';
        statusIcon = Icons.location_on_outlined;
        statusColor = Colors.grey;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(statusIcon, color: statusColor, size: 48),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Verification Status',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ),
            if (_currentStatus == VerificationStatus.PENDING)
              const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard() {
    if (_verificationProgress == null) {
      return const SizedBox.shrink();
    }

    final duration = _verificationProgress!['duration'] as int? ?? 0;
    final inBuffer = _verificationProgress!['inBuffer'] as bool? ?? false;
    final elapsedTime = _verificationProgress!['elapsedTime'] as int? ?? 0;

    return Card(
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'Verification Progress',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildProgressRow('Duration', _formatDuration(duration)),
            _buildProgressRow(
              'Location Status',
              inBuffer ? 'In Zone ✓' : 'Outside Zone',
            ),
            _buildProgressRow('Elapsed Time', _formatDuration(elapsedTime)),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  String _formatDuration(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${seconds}s';
    }
  }
}
```

---

## Verification Status Types

The SDK provides four verification status types:

| Status | Description | Typical Action |
|--------|-------------|----------------|
| `VerificationStatus.NOT_STARTED` | User has not begun verification | Show "Start Verification" button |
| `VerificationStatus.PENDING` | Verification is in progress | Show loading indicator, live updates |
| `VerificationStatus.VERIFIED` | User successfully verified | Show verified badge, unlock features |
| `VerificationStatus.FAILED` | Verification failed | Show error message, offer retry |

---

## Best Practices

### 1. Always Cancel Subscriptions
```dart
@override
void dispose() {
  _statusSubscription?.cancel();
  _verificationSubscription?.cancel();
  super.dispose();
}
```

**Why?** Prevents memory leaks and ensures streams don't update disposed widgets.

### 2. Check if Widget is Mounted
```dart
_statusSubscription = DavFlutterSdk.accountStatusUpdates.listen(
  (account) {
    if (mounted) {  // ✅ Always check this
      setState(() {
        _currentStatus = account.status;
      });
    }
  },
);
```

**Why?** Prevents calling `setState()` on a disposed widget, which causes errors.

### 3. Handle Stream Errors
```dart
_statusSubscription = DavFlutterSdk.accountStatusUpdates.listen(
  (account) {
    // Handle data
  },
  onError: (error) {
    print('Stream error: $error');
    // Show error UI or retry
  },
);
```

**Why?** Ensures your app doesn't crash on stream errors.

### 4. Combine Streams with One-Time Checks
```dart
@override
void initState() {
  super.initState();
  _setupStreams();        // For real-time updates
  _checkInitialStatus();  // For immediate initial value
}
```

**Why?** Streams may not emit immediately, so checking initial status ensures UI shows data right away.

### 5. Use Pull-to-Refresh
```dart
RefreshIndicator(
  onRefresh: _refreshStatus,
  child: YourContent(),
)
```

**Why?** Gives users manual control to refresh status when needed.

### 6. Clear Progress When Verification Ends
```dart
if (account.status == VerificationStatus.VERIFIED ||
    account.status == VerificationStatus.FAILED) {
  _verificationProgress = null;  // Clear progress data
}
```

**Why?** Prevents showing stale progress data after verification completes.

---

## Common Use Cases

### Show Verified Badge Next to User Name
```dart
Row(
  children: [
    Text(userName),
    if (_currentStatus == VerificationStatus.VERIFIED)
      const Icon(Icons.verified, color: Colors.blue, size: 16),
  ],
)
```

### Conditionally Enable Features
```dart
ElevatedButton(
  onPressed: _currentStatus == VerificationStatus.VERIFIED
      ? _onPremiumFeature
      : null,  // Disabled if not verified
  child: const Text('Premium Feature'),
)
```

### Show Verification Prompt
```dart
if (_currentStatus == VerificationStatus.NOT_STARTED)
  Card(
    child: ListTile(
      leading: const Icon(Icons.verified_user),
      title: const Text('Complete Verification'),
      subtitle: const Text('Unlock all features'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        await DavFlutterSdk().startScreen(context);
      },
    ),
  )
```

### Handle Verification Completion
```dart
void _handleStatusChange(VerificationStatus status) {
  if (status == VerificationStatus.VERIFIED) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Verified! 🎉'),
        content: const Text('Your address has been verified successfully.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
```

---

## Troubleshooting

### Stream Not Emitting Updates

**Problem:** Status stream doesn't update.

**Solution:** Ensure SDK is initialized before setting up streams:
```dart
void _setupStreams() async {
  final isInitialized = await DavFlutterSdk.isInitialized();
  
  if (!isInitialized) {
    await DavFlutterSdk.initialize(/* config */);
  }
  
  _statusSubscription = DavFlutterSdk.accountStatusUpdates.listen(/*...*/);
}
```

### Status Always Shows null

**Problem:** `_currentStatus` is always null.

**Solution:** Call `_checkInitialStatus()` in `initState()`:
```dart
@override
void initState() {
  super.initState();
  _checkInitialStatus();  // Get initial value
  _setupStreams();        // Then listen for changes
}
```

### Memory Leaks

**Problem:** App uses more memory over time.

**Solution:** Always cancel subscriptions in `dispose()`:
```dart
@override
void dispose() {
  _statusSubscription?.cancel();
  super.dispose();
}
```

---

## Summary

✅ **One-Time Check:** Use `DavFlutterSdk.getAccountStatus()` for checking status at specific moments

✅ **Real-Time Updates:** Use `DavFlutterSdk.accountStatusUpdates` stream for automatic UI updates

✅ **Verification Progress:** Use `DavFlutterSdk.verificationUpdates` stream for detailed progress

✅ **Always Clean Up:** Cancel subscriptions in `dispose()` to prevent memory leaks

✅ **Check Mounted:** Always verify widget is mounted before calling `setState()`

---

## Additional Resources

- [DAV Flutter SDK Documentation](https://pub.dev/packages/dav_flutter_sdk)
- [Flutter Streams Guide](https://dart.dev/tutorials/language/streams)
- [State Management Best Practices](https://docs.flutter.dev/development/data-and-backend/state-mgmt)

---

**Need Help?**

If you encounter any issues, please reach out to our support team or check the SDK documentation for more examples.

## Complete Example

Here's a complete working example integrating all the pieces:

```dart
import 'dart:async';
import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  runApp(
    ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DAV SDK Demo',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  StreamSubscription<Map<String, dynamic>>? _verificationSubscription;
  StreamSubscription<AccountResponse>? _statusSubscription;

  Map<String, dynamic>? _latestUpdate;
  VerificationStatus? _currentStatus;
  bool _isInitializing = false;

  @override
  void initState() {
    super.initState();
    _setupStreams();
    _initializeAndCheckStatus();
  }

  void _setupStreams() {
    _verificationSubscription = DavFlutterSdk.verificationUpdates.listen(
      (update) {
        if (mounted) {
          setState(() => _latestUpdate = update);
        }
      },
    );

    _statusSubscription = DavFlutterSdk.accountStatusUpdates.listen(
      (account) {
        if (mounted) {
          setState(() {
            _currentStatus = account.status;
            if (account.status == VerificationStatus.VERIFIED ||
                account.status == VerificationStatus.FAILED) {
              _latestUpdate = null;
            }
          });
        }
      },
    );
  }

  Future<void> _initializeAndCheckStatus() async {
    setState(() => _isInitializing = true);

    final davConfig = ref.read(davConfigProvider);

    if (!davConfig.isInitialized) {
      await davConfig.initializeWithUser(
        userRefId: 'USER_123',  // Replace with actual user ID
        firstName: 'John',
        lastName: 'Doe',
        email: 'john.doe@example.com',
        phoneNumber: '+1234567890',
      );
    }

    // Check current status
    try {
      final status = await DavFlutterSdk.getUserAccountStatus('USER_123');
      if (mounted) {
        setState(() {
          _currentStatus = status;
          _isInitializing = false;
        });
      }
    } catch (e) {
      debugPrint('Error checking status: $e');
      if (mounted) {
        setState(() => _isInitializing = false);
      }
    }
  }

  @override
  void dispose() {
    _verificationSubscription?.cancel();
    _statusSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Address Verification'),
      ),
      body: _isInitializing
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Status Card
                  if (_currentStatus != null) ...[
                    _buildStatusCard(),
                    SizedBox(height: 16),
                  ],

                  // Progress Card (only during PENDING)
                  if (_currentStatus == VerificationStatus.PENDING &&
                      _latestUpdate != null) ...[
                    _buildProgressCard(),
                    SizedBox(height: 16),
                  ],

                  // Action Button
                  _buildActionButton(),
                ],
              ),
            ),
    );
  }

  Widget _buildStatusCard() {
    final status = _currentStatus!;

    Color color;
    String title;
    String subtitle;
    IconData icon;

    switch (status) {
      case VerificationStatus.NOT_STARTED:
        color = Colors.grey;
        title = 'Not Started';
        subtitle = 'Begin your address verification';
        icon = Icons.location_off;
        break;
      case VerificationStatus.PENDING:
        color = Colors.orange;
        title = 'Verification in Progress';
        subtitle = 'Stay at your location to complete verification';
        icon = Icons.pending;
        break;
      case VerificationStatus.VERIFIED:
        color = Colors.green;
        title = 'Verified ✓';
        subtitle = 'Your address has been verified';
        icon = Icons.verified;
        break;
      case VerificationStatus.FAILED:
        color = Colors.red;
        title = 'Verification Failed';
        subtitle = 'Please try again';
        icon = Icons.error_outline;
        break;
    }

    return Card(
      elevation: 4,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard() {
    final duration = _latestUpdate!['duration'] as int? ?? 0;
    final inBuffer = _latestUpdate!['inBuffer'] as bool? ?? false;

    final hours = duration ~/ (60 * 60 * 1000);
    final minutes = (duration % (60 * 60 * 1000)) ~/ (60 * 1000);

    return Card(
      color: inBuffer ? Colors.green[50] : Colors.orange[50],
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  inBuffer ? Icons.check_circle : Icons.location_off,
                  color: inBuffer ? Colors.green : Colors.orange,
                ),
                SizedBox(width: 8),
                Text(
                  inBuffer
                      ? 'Inside verification zone'
                      : 'Outside verification zone',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            SizedBox(height: 12),
            LinearProgressIndicator(
              value: duration / (6 * 60 * 60 * 1000), // 6 hours threshold
              backgroundColor: Colors.grey[300],
              color: Colors.blue,
            ),
            SizedBox(height: 8),
            Text(
              'Time accumulated: ${hours}h ${minutes}m',
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton() {
    if (_currentStatus == VerificationStatus.PENDING) {
      return ElevatedButton.icon(
        onPressed: null, // Disabled during verification
        icon: Icon(Icons.pending),
        label: Text('Verification in Progress...'),
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.all(16),
          backgroundColor: Colors.grey,
        ),
      );
    }

    return ElevatedButton.icon(
      onPressed: _startVerification,
      icon: Icon(Icons.location_on),
      label: Text(
        _currentStatus == VerificationStatus.NOT_STARTED
            ? 'Start Verification'
            : 'Start New Verification',
      ),
      style: ElevatedButton.styleFrom(
        padding: EdgeInsets.all(16),
        backgroundColor: Colors.blue,
      ),
    );
  }

  Future<void> _startVerification() async {
    try {
      final result = await DavFlutterSdk.start(context);

      if (result != null) {
        debugPrint('Verification completed: $result');
        await _initializeAndCheckStatus();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
```

---

## Troubleshooting

### Common Issues

#### 1. **"Google Maps API key not found"**

**Solution:**

- Verify Google Maps API key is added to:
  - Android: `AndroidManifest.xml` → `<meta-data android:name="com.google.android.geo.API_KEY" .../>`
  - iOS: `Info.plist` → `<key>GoogleMapsApiKey</key>`
- Ensure the API key has the required APIs enabled in Google Cloud Console

#### 2. **"Location permission denied"**

**Solution:**

- Check permission descriptions are added to `Info.plist` (iOS) and `AndroidManifest.xml` (Android)
- Request permissions before starting verification
- Guide users to settings if permissions are permanently denied

#### 3. **"Verification not resuming after app restart"**

**Solution:**

- Verify background modes are enabled in `Info.plist` (iOS)
- Check foreground service is declared in `AndroidManifest.xml` (Android)
- Ensure battery optimization is disabled (Android)

#### 4. **"App crashes on iOS launch"**

**Solution:**

- This was fixed in v1.0.1+9 (circular dependency in ApiClient)
- Clean build: `flutter clean && cd ios && pod deintegrate && pod install && cd ..`
- Rebuild: `flutter build ios`

#### 5. **"Background verification stops on Android"**

**Solution:**

- Add app to battery optimization whitelist
- Ensure `FOREGROUND_SERVICE_LOCATION` permission is granted
- Check WorkManager is working: `adb logcat | grep WorkManager`

---

## Best Practices

### 1. **Initialize Once Per Session**

```dart
// ✅ Good: Initialize after login
await davConfig.initializeWithUser(currentUser);

// ❌ Bad: Initialize multiple times
await DavFlutterSdk.initialize(...);
await DavFlutterSdk.initialize(...); // Redundant
```

### 2. **Use Streams for Real-time Updates**

```dart
// ✅ Good: Listen to streams
DavFlutterSdk.accountStatusUpdates.listen((account) {
  // Update UI automatically
});

// ❌ Bad: Poll status repeatedly
Timer.periodic(Duration(seconds: 5), (timer) {
  DavFlutterSdk.getUserAccountStatus(userId);
});
```

### 3. **Handle Stream Cleanup**

```dart
// ✅ Good: Cancel subscriptions in dispose
@override
void dispose() {
  _subscription?.cancel();
  super.dispose();
}

// ❌ Bad: Leave streams running
// Leads to memory leaks
```

### 4. **Check Initialization Before Use**

```dart
// ✅ Good: Verify initialization
if (await DavFlutterSdk.isInitialized()) {
  await DavFlutterSdk.start(context);
}

// ❌ Bad: Assume it's initialized
await DavFlutterSdk.start(context); // May crash
```

### 5. **Provide User Feedback**

```dart
// ✅ Good: Show progress and results
_statusSubscription = DavFlutterSdk.accountStatusUpdates.listen((account) {
  if (account.status == VerificationStatus.VERIFIED) {
    showSuccessDialog();
  }
});

// ❌ Bad: Silent verification
// User doesn't know what's happening
```

### 6. **Handle Errors Gracefully**

```dart
// ✅ Good: Catch and handle errors
try {
  await DavFlutterSdk.start(context);
} catch (e) {
  showErrorDialog('Verification failed: $e');
}

// ❌ Bad: Let errors crash the app
await DavFlutterSdk.start(context); // Uncaught exception
```

---

## Support & Resources

- **Documentation:** [GitHub Repository](https://github.com/polarisdigitech/dav_flutter_sdk)
- **Issues:** [GitHub Issues](https://github.com/polarisdigitech/dav_flutter_sdk/issues)
- **Example App:** See `example/` and `fintech_app/` folders in the repository

---

## Version History

- **1.0.1+9** (Current)

  - Fixed iOS circular dependency crash in ApiClient
  - Improved error handling and logging
  - Enhanced account switch detection
  - Added device switch handling

- **1.0.1+8**
  - Added real-time status stream
  - Improved background verification resume
  - Enhanced retry mechanism

---

## License

This SDK is proprietary software. Contact Polaris Digitech for licensing information.

---



**© 2025 Polaris Digitech. All rights reserved.**
