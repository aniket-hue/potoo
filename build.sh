#!/bin/sh
set -eu
cd "$(dirname "$0")"
app=Potoo.app/Contents
mkdir -p "$app/MacOS" "$app/Resources"
cp -f Resources/*.ttf Resources/*.png Resources/*.icns Resources/*.txt "$app/Resources/"
# Releases use ARCHS="arm64 x86_64" so one app runs on both kinds of Mac.
archs=${ARCHS:-$(uname -m)}
parts=$(mktemp -d)
trap 'rm -rf "$parts"' EXIT
pids=
for arch in $archs; do
    swiftc -O -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/review-swift-cache" \
        -target "$arch-apple-macos14.0" $(find Sources -name '*.swift') -o "$parts/$arch" &
    pids="$pids $!"
done
for pid in $pids; do wait "$pid"; done
lipo -create "$parts"/* -output "$app/MacOS/Review"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>local.review.mac</string>
    <key>CFBundleName</key><string>Potoo</string>
    <key>CFBundleIconFile</key><string>Potoo.icns</string>
    <key>ATSApplicationFontsPath</key><string>.</string>
    <key>CFBundleExecutable</key><string>Review</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
</dict>
</plist>
PLIST
codesign --force --sign - Potoo.app
