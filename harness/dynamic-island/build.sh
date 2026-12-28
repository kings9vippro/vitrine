#!/bin/sh
# Compile the Spotify-window Dynamic Island independently of the full player harness.
set -e
SRC=$(cd "$(dirname "$0")/../../tweak/Sources" && pwd)
OUT=$(dirname "$0")/build
rm -rf "$OUT"; mkdir -p "$OUT/DynamicIslandHarness.app"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
xcrun -sdk iphonesimulator clang -target arm64-apple-ios17.0-simulator -fobjc-arc -g -O0 \
    -I"$SRC" -isysroot "$SDK" -Wall -Werror -Wno-deprecated-declarations \
    "$(dirname "$0")/main.m" "$(dirname "$0")/stubs.m" \
    "$SRC"/Shared/DeviceProfile/DeviceProfile.m "$SRC"/Shared/DynamicIsland/DynamicIsland.m \
    -framework UIKit -framework QuartzCore -framework Foundation \
    -o "$OUT/DynamicIslandHarness.app/DynamicIslandHarness"
cat > "$OUT/DynamicIslandHarness.app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>DynamicIslandHarness</string>
<key>CFBundleIdentifier</key><string>com.vitrine.dynamicislandharness</string>
<key>CFBundleName</key><string>DynamicIslandHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>UILaunchScreen</key><dict/>
<key>UIDeviceFamily</key><array><integer>1</integer></array>
</dict></plist>
PLIST
echo "built $OUT/DynamicIslandHarness.app"
