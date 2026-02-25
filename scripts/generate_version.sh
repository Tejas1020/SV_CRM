#!/bin/bash
# Script to generate version.json with build timestamp
# This should be run before or after `flutter build web`

# Get the version from pubspec.yaml
VERSION=$(grep "^version:" pubspec.yaml | sed 's/version: //' | sed 's/ //g')

# Get current timestamp
TIMESTAMP=$(date +%s)000
BUILD_TIME=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Create version.json
cat > web/version.json <<EOF
{
  "version": "$VERSION",
  "build_time": "$BUILD_TIME",
  "timestamp": $TIMESTAMP
}
EOF

# Also copy to build/web if it exists
if [ -d "build/web" ]; then
  cp web/version.json build/web/version.json
fi

echo "✅ Version file generated: version=$VERSION, timestamp=$TIMESTAMP"















