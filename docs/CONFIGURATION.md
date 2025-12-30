## Overview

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
   - Xcode 16+ (for iOS)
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

# Configuration

## Android Configuration

- **Android Studio**: Flamingo (2022.2.1) or newer
- **JDK**: 11 or newer

##### Project Configuration

- **minSdk**: 23
- **targetSdk**: 36
- **compileSdk**: 36
- **Android Gradle Plugin**: 8.0+

### Gradle Configuration

1. Step 1: Update `android/app/build.gradle`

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
   ```

dependencies {
coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'
}

````

##### Configuration for Kotlin DSL (build.gradle.kts)
```gradle
android {
    compileSdk = 36

    defaultConfig {
        minSdk = 23
        targetSdk = 36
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
````

#### Key Differences: Groovy vs Kotlin DSL

| Configuration           | Groovy (`.gradle`)                  | Kotlin DSL (`.gradle.kts`)              |
| ----------------------- | ----------------------------------- | --------------------------------------- |
| Property assignment     | `minSdk 23`                         | `minSdk = 23`                           |
| Boolean properties      | `multiDexEnabled true`              | `multiDexEnabled = true`                |
| Core library desugaring | `coreLibraryDesugaringEnabled true` | `isCoreLibraryDesugaringEnabled = true` |
| Dependencies            | `coreLibraryDesugaring 'lib:1.0'`   | `coreLibraryDesugaring("lib:1.0")`      |
| String quotes           | Single or double `'lib'` or `"lib"` | Double quotes only `"lib"`              |

2. Step 2: Update `android/app/src/main/AndroidManifest.xml`

Add to `android/app/src/main/AndroidManifest.xml`:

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

### Android Background Service Implementation:

The SDK automatically handles:

- Location tracking in foreground and background
- Power-efficient location updates
- Automatic service restoration after device reboot
- Notification channel management
- Background task scheduling

The background service uses:

- Foreground service with location type for reliable tracking
- Wake lock to prevent device sleep during critical operations
- Boot completion receiver for service restoration
- Adaptive location update intervals based on verification state

For optimal performance, ensure:

- Battery optimization is disabled for the app
- Location permissions are granted with "Allow all the time"
- Notification permissions are granted for Android 13+

## iOS Configuration

1. **iOS Deployment Target**:  
   The plugin requires iOS 14.0 or higher. Update your Podfile:

   ```ruby
   platform :ios, '14.0'
   ```

   also add the Google Maps Sdk after the flutter_ios_podfile_setup:

   ```ruby
   flutter_ios_podfile_setup

   pod 'GoogleMaps'
   ```

2. **Required Permissions**:  
    Add to your `ios/Runner/Info.plist`:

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

3. **Google Maps Configuration**:
   Add your Google Maps API key to `ios/Runner/Info.plist`:

   ```xml
   <key>GoogleMapsApiKey</key>
   <string>YOUR_GOOGLE_MAPS_API_KEY</string>
   ```

   And update your `AppDelegate.swift`:

   ```swift
   import Flutter
   import UIKit
   import GoogleMaps

   @main
   @objc class AppDelegate: FlutterAppDelegate {
     override func application(
       _ application: UIApplication,
       didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
     ) -> Bool {
       GeneratedPluginRegistrant.register(with: self)

       // Initialize Google Maps
       if let apiKey = Bundle.main.object(forInfoDictionaryKey: "GoogleMapsApiKey") as? String {
         GMSServices.provideAPIKey(apiKey)
       }

       return super.application(application, didFinishLaunchingWithOptions: launchOptions)
     }
   }
   ```

### iOS Background Service Implementation

The SDK implements three types of background tasks managed by BGTaskManager:

1. **Refresh Task** (`com.dav.refresh`):

   - Runs every 15 minutes to update location data
   - Automatically adjusts frequency based on power mode
   - Uses significant location changes when in background

2. **Processing Task** (`com.dav.processing`):

   - Handles verification data processing
   - Manages geofence calculations
   - Tracks time spent within verification zone

3. **Update Retry Task** (`com.dav.updateRetry`):
   - Handles failed server updates
   - Implements exponential backoff retry strategy
   - Maximum 10 retry attempts

The BGTaskManager automatically handles:

- Task scheduling and execution
- Power mode adaption
- State persistence
- Error recovery
- Task coordination

For optimal performance, ensure:

- Background App Refresh is enabled in iOS settings
- Location Services are set to "Always Allow"
- Low Power Mode is disabled during critical verifications
