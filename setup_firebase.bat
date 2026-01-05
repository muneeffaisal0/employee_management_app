@echo off
echo ========================================
echo Firebase Setup Script for Flutter App
echo ========================================
echo.

echo Step 1: Login to Firebase (if not already logged in)
echo Run: flutterfire login
echo.

echo Step 2: Configure Firebase for your project
echo Run: flutterfire configure
echo.

echo Step 3: After configuration, this script will:
echo - Update firebase_options.dart with real values
echo - Add google-services.json for Android
echo - Add GoogleService-Info.plist for iOS
echo.

echo IMPORTANT: Make sure you have:
echo 1. Created a Firebase project at https://console.firebase.google.com
echo 2. Enabled Authentication and Firestore Database
echo 3. Added your app to the Firebase project
echo.

echo Press any key to continue with flutterfire configure...
pause > nul

echo.
echo Running flutterfire configure...
echo Make sure to select your Firebase project when prompted.
echo.

flutterfire configure

echo.
echo Configuration complete!
echo.
echo Next steps:
echo 1. Test the app: flutter run
echo 2. Check Firebase Console for user registrations
echo 3. Verify Firestore data is being saved
echo.

pause