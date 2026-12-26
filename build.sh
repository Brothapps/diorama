#!/bin/bash
# Compiles Diorama and assembles dist/Diorama.app
set -e; cd "$(dirname "$0")"
swift build -c release
A=dist/Diorama.app; mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources"
cp .build/release/Diorama "$A/Contents/MacOS/Diorama"
[ -f Sources/Diorama/Resources/AppIcon.icns ] || { T=$(mktemp -d); swift tools/icon.swift "$T/AppIcon.iconset"; iconutil -c icns "$T/AppIcon.iconset" -o Sources/Diorama/Resources/AppIcon.icns; }
cp Sources/Diorama/Resources/* "$A/Contents/Resources/"
cat > "$A/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Diorama</string><key>CFBundleDisplayName</key><string>Diorama</string>
<key>CFBundleIdentifier</key><string>app.panorama.diorama</string><key>CFBundleExecutable</key><string>Diorama</string>
<key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>1.0.0</string><key>CFBundleVersion</key><string>1</string>
<key>CFBundleIconFile</key><string>AppIcon</string><key>CFBundleDevelopmentRegion</key><string>ca</string><key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/><key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>NSDesktopFolderUsageDescription</key><string>Per veure els fitxers solts de l'Escriptori i desar-los en carpetes quan tu ho diguis.</string>
</dict></plist>
P
codesign --force --sign - "$A" 2>/dev/null; echo "$A"
