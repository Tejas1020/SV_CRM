#!/bin/bash
# Complete build script for Flutter web with automatic version generation
# Usage: ./scripts/build_web.sh

echo "🚀 Starting Flutter web build with automatic cache management..."

# Step 1: Generate version file
echo "📋 Step 1: Generating version.json..."
./scripts/generate_version.sh

# Step 2: Clean previous build
echo "🧹 Step 2: Cleaning previous build..."
flutter clean

# Step 3: Get dependencies
echo "📦 Step 3: Getting dependencies..."
flutter pub get

# Step 4: Build web
echo "🔨 Step 4: Building Flutter web..."
flutter build web --release

# Step 5: Ensure version.json is in build directory
if [ -f "web/version.json" ] && [ -d "build/web" ]; then
  cp web/version.json build/web/version.json
  echo "✅ Copied version.json to build/web"
fi

echo ""
echo "✅ Build complete!"
echo "📁 Output: build/web/"
echo "📋 Version: $(grep -o '"version": "[^"]*"' web/version.json | cut -d'"' -f4)"
echo ""
echo "📤 Ready to deploy! Upload all files from build/web/ to your server."















