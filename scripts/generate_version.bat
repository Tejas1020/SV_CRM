@echo off
REM Windows batch script to generate version.json with build timestamp
REM This should be run before or after `flutter build web`

REM Get the version from pubspec.yaml (basic extraction)
for /f "tokens=2" %%a in ('findstr /c:"version:" pubspec.yaml') do set VERSION=%%a

REM Get current timestamp (milliseconds since epoch)
REM Note: This requires PowerShell or can be done manually
powershell -Command "$timestamp = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds(); $buildTime = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); @{\"version\"=\"%VERSION%\";\"build_time\"=\"$buildTime\";\"timestamp\"=$timestamp} | ConvertTo-Json | Out-File -Encoding utf8 web\version.json"

REM Copy to build/web if it exists
if exist build\web (
    copy web\version.json build\web\version.json >nul
)

echo ✅ Version file generated: version=%VERSION%















