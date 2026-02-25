#!/bin/bash

# Deploy Flutter Web App to Netlify
# This script builds and deploys your Flutter web app to Netlify

set -e  # Exit on error

echo "🚀 Deploying Flutter Web App to Netlify..."
echo ""

# Step 1: Clean previous build
echo "📦 Step 1: Cleaning previous build..."
flutter clean

# Step 2: Get dependencies
echo "📦 Step 2: Getting dependencies..."
flutter pub get

# Step 3: Build for web (release mode)
echo "📦 Step 3: Building web app (release mode)..."
flutter build web --release --base-href=/

# Step 4: Verify build output
echo ""
echo "✅ Build Complete!"
echo ""
echo "📁 Build output location: build/web/"
echo ""

# Verify required files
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

if [ "$all_present" = false ]; then
  echo ""
  echo "❌ Build verification failed! Some required files are missing."
  exit 1
fi

echo ""
echo "✅ All required files are present!"
echo ""

# Step 5: Deploy to Netlify
echo "📤 Step 5: Deploying to Netlify..."
echo ""

# Check if Netlify CLI is installed
if ! command -v netlify &> /dev/null; then
  echo "⚠️  Netlify CLI not found. Installing..."
  npm install -g netlify-cli
fi

# Check if logged in
if ! netlify status &> /dev/null; then
  echo "🔐 Please login to Netlify..."
  netlify login
fi

# Deploy
echo "🚀 Deploying to Netlify..."
netlify deploy --prod --dir=build/web

echo ""
echo "✅ Deployment complete!"
echo ""
echo "📋 Next Steps:"
echo "   1. Add your Netlify URL to Supabase CORS settings:"
echo "      - Go to Supabase Dashboard → Settings → API"
echo "      - Add: https://your-site.netlify.app"
echo "   2. Visit your site and check console (F12) for any errors"
echo ""

