#!/bin/bash
set -euo pipefail
device="$(xcrun simctl list -j devices available | python3 -c 'import json,sys; print(next(d["udid"] for k,v in sorted(json.load(sys.stdin)["devices"].items(),reverse=True) if "iOS" in k and int(k.split("iOS-")[-1].split("-")[0])>=26 for d in v if "iPhone" in d["name"]))')"
echo "Testing $device on $(xcrun --sdk iphonesimulator --show-sdk-version)"
xcrun simctl boot "$device"
trap 'xcrun simctl shutdown "$device" || true' EXIT
mkdir -p build/Original.app
python3 - <<'PY'
import plistlib
with open('build/Original.app/Info.plist','wb') as f:
    plistlib.dump(dict(CFBundleIdentifier='com.iosvn.testing.original', CFBundleName='Original', CFBundleExecutable='Original', CFBundlePackageType='APPL',CFBundleVersion='1',CFBundleShortVersionString='1.0',MinimumOSVersion='15.1',UILaunchScreen={},NSPhotoLibraryUsageDescription='Test image picker'),f)
PY
xcrun --sdk iphonesimulator clang -isysroot "$(xcrun --sdk iphonesimulator --show-sdk-path)" -target "$(uname -m)-apple-ios15.1-simulator" -fobjc-arc -Wno-deprecated-declarations -Wno-incomplete-implementation -IZaloTweak/src AlbumTests/OriginalCheck.m -framework CallKit -framework ImageIO -framework PhotosUI -framework CoreGraphics -framework QuartzCore -framework UniformTypeIdentifiers -framework AVKit -framework UIKit -framework Foundation -framework AVFoundation -framework Photos -framework CoreMedia -o build/Original.app/Original
codesign --force --sign - --timestamp=none build/Original.app
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" build/Original.app
photos="$(xcrun simctl get_app_container "$device" com.iosvn.testing.original data)"
xcrun simctl launch --stderr="$PWD/build/photos.log" "$device" com.iosvn.testing.original
for _ in {1..160}; do
  [[ -s "$photos/Documents/result" ]] && break
  sleep .5
done
cat "$photos/Documents/result" || true
echo
if ! grep -q '^PASS' "$photos/Documents/result"; then tail -40 build/photos.log; exit 1; fi
xcrun simctl terminate "$device" com.iosvn.testing.original || true
