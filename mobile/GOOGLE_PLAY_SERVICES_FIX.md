# Google Play Services Fix Guide

## Problem
Error: "Google Play services missing or without correct permission"

This error occurs when:
1. Google Play Services is not installed on the device/emulator
2. Google Play Services is outdated
3. The app doesn't have proper permissions configured
4. Firebase dependencies are not properly configured

---

## Solutions

### Solution 1: Update Google Play Services on Emulator/Device

#### For Android Emulator:
1. **Use an emulator with Google Play Store**
   ```bash
   # Create a new emulator with Google APIs
   # In Android Studio:
   # Tools → Device Manager → Create Device
   # Select a device with "Play Store" icon
   ```

2. **Or use a device with Google Play Services**
   - Look for devices marked with the Play Store icon
   - Recommended: Pixel 5 API 33 or higher with Google Play

#### For Physical Device:
1. Open **Google Play Store** on your device
2. Search for **"Google Play Services"**
3. Update to the latest version
4. Restart your device

---

### Solution 2: Add Internet Permission (Required for Firebase)

Update your `AndroidManifest.xml`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Add these permissions BEFORE <application> tag -->
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
    
    <application
        android:label="mobile"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        <!-- ... rest of your application config ... -->
    </application>
</manifest>
```

---

### Solution 3: Update Build Configuration

Ensure your `android/app/build.gradle.kts` has the correct configuration:

```kotlin
android {
    namespace = "com.example.mobile"
    compileSdk = 34  // Use latest
    
    defaultConfig {
        applicationId = "com.example.mobile"
        minSdk = 23  // Firebase requires minimum 23
        targetSdk = 34  // Use latest
        versionCode = 1
        versionName = "1.0"
        
        // Add this for multidex support (if needed)
        multiDexEnabled = true
    }
}

dependencies {
    // Add this if you have many dependencies
    implementation("androidx.multidex:multidex:2.0.1")
}
```

---

### Solution 4: Clean and Rebuild

```bash
# Navigate to project directory
cd /Users/anubhavaaryan/Desktop/projects/lila-assignment/draft3/mobile

# Clean Flutter build
flutter clean

# Get dependencies
flutter pub get

# Clean Android build
cd android
./gradlew clean
cd ..

# Rebuild and run
flutter run
```

---

### Solution 5: Check Firebase Configuration

Verify `google-services.json` is properly placed:

```bash
# Should be at:
android/app/google-services.json

# Verify it exists
ls -la android/app/google-services.json
```

If missing or incorrect:
1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project
3. Go to Project Settings → General
4. Under "Your apps" → Android app
5. Download `google-services.json`
6. Place it in `android/app/` directory

---

### Solution 6: Update Gradle Dependencies

Check `android/build.gradle.kts` (root level):

```kotlin
buildscript {
    dependencies {
        classpath("com.google.gms:google-services:4.4.0")  // Latest version
    }
}
```

---

### Solution 7: Add Google Play Services Availability Check

Add this to your Flutter app to check Google Play Services status:

```dart
// Add this package to pubspec.yaml
dependencies:
  google_api_availability: ^6.0.2

// Then use it in your app:
import 'package:google_api_availability/google_api_availability.dart';

Future<void> checkGooglePlayServices() async {
  final availability = GoogleApiAvailability.instance;
  final status = await availability.checkGooglePlayServicesAvailability();
  
  if (status != GooglePlayServicesAvailability.success) {
    print('Google Play Services not available: $status');
    
    // Try to make it available
    final canResolve = await availability.isUserResolvableError(status);
    if (canResolve) {
      await availability.makeGooglePlayServicesAvailable();
    }
  }
}
```

---

## Quick Fix Commands

Run these commands in order:

```bash
# 1. Clean everything
flutter clean
cd android && ./gradlew clean && cd ..

# 2. Get dependencies
flutter pub get

# 3. Run with verbose logging to see the exact error
flutter run -v

# 4. If still failing, try running on a different emulator
flutter emulators
flutter emulators --launch <emulator_name>
```

---

## Recommended Emulator Setup

### Create a New Emulator with Google Play:

1. Open Android Studio
2. **Tools → Device Manager**
3. Click **Create Device**
4. Select **Pixel 5** or **Pixel 6**
5. Select **System Image** with **Play Store** icon (e.g., API 33 or 34)
6. Click **Next** → **Finish**

### Verify Emulator has Google Play:

```bash
# List available emulators
flutter emulators

# Look for emulators with "Play Store" in the name
# Example output:
# Pixel_5_API_33 • Pixel 5 API 33 • Google • android
```

---

## Testing the Fix

After applying the fixes:

```bash
# 1. Start the emulator
flutter emulators --launch Pixel_5_API_33

# 2. Run the app
flutter run

# 3. Check for Firebase initialization
# You should see in logs:
# [firebase_core] Successfully initialized Firebase!
```

---

## Common Issues and Solutions

### Issue 1: "Google Play Services is updating"
**Solution:** Wait for the update to complete, then restart the emulator

### Issue 2: "This app won't run without Google Play Services"
**Solution:** Use an emulator with Google Play Store, not just Google APIs

### Issue 3: Firebase not initializing
**Solution:** Check `google-services.json` is in the correct location

### Issue 4: Build fails with "Could not find google-services.json"
**Solution:** 
```bash
# Verify file exists
ls android/app/google-services.json

# If missing, download from Firebase Console
```

---

## Verification Checklist

- [ ] Using emulator with Google Play Store (not just Google APIs)
- [ ] Google Play Services is up to date
- [ ] `google-services.json` exists in `android/app/`
- [ ] Internet permission added to `AndroidManifest.xml`
- [ ] `com.google.gms.google-services` plugin applied in `build.gradle.kts`
- [ ] Ran `flutter clean` and `flutter pub get`
- [ ] Ran `./gradlew clean` in android directory
- [ ] minSdk is 23 or higher
- [ ] Firebase initialized successfully in app

---

## Still Having Issues?

### Check Logs:
```bash
# Run with verbose logging
flutter run -v

# Check Android logs
adb logcat | grep -i "google\|firebase\|play"
```

### Verify Firebase Setup:
```bash
# Check if Firebase is properly configured
flutter pub run firebase_core:check
```

### Try iOS (if available):
```bash
# iOS doesn't have this issue
flutter run -d ios
```

---

## Alternative: Use Firebase Emulator Suite

For development without Google Play Services:

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login to Firebase
firebase login

# Initialize emulators
firebase init emulators

# Start emulators
firebase emulators:start
```

Then configure your Flutter app to use emulators (see `API_DOCUMENTATION.md`).

---

**Note:** This error is specific to Android. iOS builds will not have this issue.

