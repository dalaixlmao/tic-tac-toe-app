#!/bin/bash

# Google Play Services Fix Script
# This script helps resolve "Google Play services missing or without correct permission" error

echo "🔧 Google Play Services Fix Script"
echo "=================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Step 1: Check if we're in the right directory
echo "📍 Step 1: Checking directory..."
if [ ! -f "pubspec.yaml" ]; then
    echo -e "${RED}❌ Error: pubspec.yaml not found. Please run this script from the Flutter project root.${NC}"
    exit 1
fi
echo -e "${GREEN}✅ In correct directory${NC}"
echo ""

# Step 2: Check if google-services.json exists
echo "📍 Step 2: Checking google-services.json..."
if [ -f "android/app/google-services.json" ]; then
    echo -e "${GREEN}✅ google-services.json found${NC}"
else
    echo -e "${RED}❌ google-services.json NOT found!${NC}"
    echo -e "${YELLOW}⚠️  Please download it from Firebase Console and place it in android/app/${NC}"
    echo ""
fi

# Step 3: Clean Flutter build
echo "📍 Step 3: Cleaning Flutter build..."
flutter clean
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Flutter clean successful${NC}"
else
    echo -e "${RED}❌ Flutter clean failed${NC}"
fi
echo ""

# Step 4: Get Flutter dependencies
echo "📍 Step 4: Getting Flutter dependencies..."
flutter pub get
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Flutter pub get successful${NC}"
else
    echo -e "${RED}❌ Flutter pub get failed${NC}"
fi
echo ""

# Step 5: Clean Android build
echo "📍 Step 5: Cleaning Android build..."
cd android
./gradlew clean
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Gradle clean successful${NC}"
else
    echo -e "${RED}❌ Gradle clean failed${NC}"
fi
cd ..
echo ""

# Step 6: Check available emulators
echo "📍 Step 6: Checking available emulators..."
echo ""
flutter emulators
echo ""

# Step 7: Recommendations
echo "📍 Step 7: Recommendations"
echo "=========================="
echo ""
echo -e "${YELLOW}To fix Google Play Services issues:${NC}"
echo ""
echo "1️⃣  Use an emulator with Google Play Store (not just Google APIs)"
echo "   Look for emulators with 'Play Store' in the name"
echo ""
echo "2️⃣  Create a new emulator if needed:"
echo "   - Open Android Studio"
echo "   - Tools → Device Manager → Create Device"
echo "   - Select Pixel 5 or Pixel 6"
echo "   - Choose system image with Play Store icon (API 33 or 34)"
echo ""
echo "3️⃣  Launch emulator with Play Store:"
echo "   flutter emulators --launch <emulator_name>"
echo ""
echo "4️⃣  Run the app:"
echo "   flutter run"
echo ""
echo "5️⃣  If still failing, check logs:"
echo "   flutter run -v"
echo ""

# Step 8: Check for common issues
echo "📍 Step 8: Checking configuration..."
echo ""

# Check minSdk
MIN_SDK=$(grep -r "minSdk" android/app/build.gradle.kts | grep -o '[0-9]\+' | head -1)
if [ ! -z "$MIN_SDK" ]; then
    if [ "$MIN_SDK" -ge 23 ]; then
        echo -e "${GREEN}✅ minSdk is $MIN_SDK (Firebase requires 23+)${NC}"
    else
        echo -e "${RED}❌ minSdk is $MIN_SDK (Firebase requires 23+)${NC}"
    fi
fi

# Check if google-services plugin is applied
if grep -q "com.google.gms.google-services" android/app/build.gradle.kts; then
    echo -e "${GREEN}✅ Google Services plugin is applied${NC}"
else
    echo -e "${RED}❌ Google Services plugin is NOT applied${NC}"
fi

# Check AndroidManifest for INTERNET permission
if grep -q "android.permission.INTERNET" android/app/src/main/AndroidManifest.xml; then
    echo -e "${GREEN}✅ INTERNET permission is set${NC}"
else
    echo -e "${RED}❌ INTERNET permission is NOT set${NC}"
fi

echo ""
echo "=================================="
echo -e "${GREEN}🎉 Cleanup complete!${NC}"
echo ""
echo "Next steps:"
echo "1. Launch an emulator with Google Play Store"
echo "2. Run: flutter run"
echo ""
echo "For detailed instructions, see: GOOGLE_PLAY_SERVICES_FIX.md"
echo ""

