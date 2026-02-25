#!/bin/bash

# Build script for Hostinger deployment
# This script builds the Flutter web app optimized for Hostinger hosting

set -e  # Exit on error

echo "🚀 Building Flutter Web App for Hostinger..."
echo ""

# Step 1: Clean previous build
echo "📦 Step 1: Cleaning previous build..."
flutter clean

# Step 2: Get dependencies
echo "📦 Step 2: Getting dependencies..."
flutter pub get

# Step 3: Build for web (release mode)
echo "📦 Step 3: Building web app (release mode)..."
flutter build web --release --base-href="/"

# Step 4: Verify build output
echo ""
echo "✅ Build Complete!"
echo ""
echo "📁 Build output location: build/web/"
echo ""
echo "📊 Build Statistics:"
echo "   Total size: $(du -sh build/web | cut -f1)"
echo "   Main JS: $(ls -lh build/web/main.dart.js 2>/dev/null | awk '{print $5}' || echo 'Not found')"
echo "   Bootstrap: $(ls -lh build/web/flutter_bootstrap.js 2>/dev/null | awk '{print $5}' || echo 'Not found')"
echo ""

# Check for required files
echo "🔍 Verifying required files:"
required_files=("index.html" "main.dart.js" "flutter_bootstrap.js")
all_present=true

for file in "${required_files[@]}"; do
  if [ -f "build/web/$file" ]; then
    echo "   ✅ $file"
  else
    echo "   ❌ $file (MISSING!)"
    all_present=false
  fi
done

if [ "$all_present" = true ]; then
  echo ""
  echo "✅ All required files are present!"
  echo ""
  echo "🚀 Ready for deployment to Hostinger!"
  echo ""
  echo "📋 Deployment Instructions:"
  echo "   1. Log into your Hostinger File Manager or use FTP/SFTP"
  echo "   2. Navigate to your website's public_html directory"
  echo "   3. Upload ALL files from the 'build/web' folder"
  echo "   4. Ensure index.html is in the root of public_html"
  echo "   5. Visit your website URL to verify"
  echo ""
  echo "⚠️  Important Notes:"
  echo "   - Make sure your Supabase CORS settings include your Hostinger domain"
  echo "   - Check browser console (F12) if you see any errors"
  echo "   - Ensure all files have proper read permissions (644 for files, 755 for folders)"
else
  echo ""
  echo "❌ Build verification failed! Some required files are missing."
  echo "   Please check the build output above for errors."
  exit 1
fi

