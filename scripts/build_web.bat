@echo off
REM Complete build script for Flutter web with automatic version generation
REM Usage: scripts\build_web.bat

echo 🚀 Starting Flutter web build with automatic cache management...

REM Step 1: Generate version file
echo 📋 Step 1: Generating version.json...
call scripts\generate_version.bat

REM Step 2: Clean previous build
echo 🧹 Step 2: Cleaning previous build...
flutter clean

REM Step 3: Get dependencies
echo 📦 Step 3: Getting dependencies...
flutter pub get

REM Step 4: Build web
echo 🔨 Step 4: Building Flutter web...
flutter build web --release

REM Step 5: Ensure version.json is in build directory
if exist web\version.json if exist build\web (
    copy web\version.json build\web\version.json >nul
    echo ✅ Copied version.json to build/web
)

echo.
echo ✅ Build complete!
echo 📁 Output: build/web/
echo.
echo 📤 Ready to deploy! Upload all files from build/web/ to your server.















