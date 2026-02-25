# Automatic Cache Clearing System

This Flutter web app now includes **automatic cache clearing** similar to LiteSpeed Cache. The system automatically detects when a new version is deployed and clears all browser caches without requiring manual intervention.

## 🎯 How It Works

1. **Version Detection**: On each page load, the app checks a `version.json` file that contains the current app version
2. **Version Comparison**: Compares the server version with the cached version stored in localStorage
3. **Automatic Clearing**: If versions don't match, automatically clears:
   - Service Workers
   - CacheStorage (all caches)
   - LocalStorage (preserving version key)
   - SessionStorage
   - IndexedDB
4. **Periodic Checks**: Also checks for updates every 5 minutes while the app is open

## 📋 Setup Instructions

### Step 1: Generate Version File

Before deploying, you need to generate/update the `version.json` file. You have three options:

#### Option A: Use the Script (Recommended)

**Mac/Linux:**
```bash
./scripts/generate_version.sh
flutter build web --release
```

**Windows:**
```cmd
scripts\generate_version.bat
flutter build web --release
```

#### Option B: Manual Generation

Edit `web/version.json` and update the version number from `pubspec.yaml`:

```json
{
  "version": "1.0.0+1",
  "build_time": "2024-01-15T10:30:00Z",
  "timestamp": 1705315800000
}
```

#### Option C: Automated Build Script

Create a build script that does both:

**Mac/Linux (`scripts/build_web.sh`):**
```bash
#!/bin/bash
./scripts/generate_version.sh
flutter clean
flutter pub get
flutter build web --release
```

**Windows (`scripts/build_web.bat`):**
```cmd
@echo off
call scripts\generate_version.bat
flutter clean
flutter pub get
flutter build web --release
```

### Step 2: Deploy Files

When deploying to your server, make sure to upload:
- ✅ All files from `build/web/`
- ✅ **Important**: The `version.json` file (should be in `build/web/version.json`)

### Step 3: Verify

After deployment, check the browser console (F12). You should see:
- `📋 Version check: { cached: 'none', server: '1.0.0+1', ... }`
- `✅ Version matches - no cache clear needed` (for returning users after first clear)

## 🔄 How Cache Clearing Works

### Scenario 1: New Deployment

1. You update code and change version in `pubspec.yaml` (e.g., `1.0.0+1` → `1.0.0+2`)
2. Run `generate_version.sh` to update `version.json`
3. Build and deploy
4. User visits the site:
   - System fetches `version.json` from server
   - Compares: cached version `1.0.0+1` ≠ server version `1.0.0+2`
   - **Automatically clears all caches**
   - Loads fresh version
   - Saves new version to localStorage

### Scenario 2: Same Version

1. User visits site with same version
2. System compares versions: `1.0.0+1` = `1.0.0+1`
3. No cache clearing needed
4. App loads normally

### Scenario 3: First Visit

1. New user visits site
2. No cached version in localStorage
3. Loads normally (cache clearing only happens on version mismatch)

## 🛠️ Advanced Configuration

### Change Version Check Interval

Edit `web/index.html` and modify:
```javascript
// Currently checks every 5 minutes
setInterval(checkVersionAndClearCache, 5 * 60 * 1000);
```

### Disable Periodic Checks

Remove or comment out the `setInterval` line if you only want to check on page load.

### Custom Version Format

The system uses the version from `pubspec.yaml`, but you can customize it in `version.json`:

```json
{
  "version": "custom-version-string-here",
  "build_time": "2024-01-15T10:30:00Z",
  "timestamp": 1705315800000
}
```

## 📝 Integration with CI/CD

### GitHub Actions Example

```yaml
- name: Generate version file
  run: |
    chmod +x scripts/generate_version.sh
    ./scripts/generate_version.sh

- name: Build Flutter Web
  run: flutter build web --release
```

### GitLab CI Example

```yaml
build_web:
  script:
    - chmod +x scripts/generate_version.sh
    - ./scripts/generate_version.sh
    - flutter build web --release
```

## 🚨 Troubleshooting

### Cache Not Clearing

1. **Check version.json exists**: Ensure `version.json` is uploaded to your server
2. **Check browser console**: Look for version check logs
3. **Verify version changed**: Make sure you updated the version in `pubspec.yaml`
4. **Check CORS**: Ensure `version.json` is accessible (not blocked by CORS)

### Too Many Cache Clears

- The system prevents multiple clears in the same session using `sessionStorage`
- Each page load in a new session will check once

### Manual Cache Clear

If you need to force clear cache manually, open browser console and run:
```javascript
localStorage.removeItem('flutter_app_cache_version');
location.reload();
```

## ✅ Benefits

1. **Automatic**: No manual cache clearing needed
2. **Smart**: Only clears when version changes
3. **Comprehensive**: Clears all types of browser storage
4. **Non-blocking**: Doesn't delay app loading
5. **User-friendly**: Works seamlessly in the background

## 📚 Related Files

- `web/index.html` - Contains the automatic cache clearing logic
- `web/version.json` - Version file (generated)
- `scripts/generate_version.sh` - Script to generate version file (Mac/Linux)
- `scripts/generate_version.bat` - Script to generate version file (Windows)
- `pubspec.yaml` - Source of version number

---

**Note**: Similar to LiteSpeed Cache, this system automatically detects changes and clears cache, but it works entirely in the browser without requiring server-side cache management.















