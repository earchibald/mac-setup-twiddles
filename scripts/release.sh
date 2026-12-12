#!/bin/bash
# Builds, signs, notarizes and staples Twiddles.app, then zips it into dist/.
#
#   scripts/release.sh [NOTARY_PROFILE]
#
# NOTARY_PROFILE is a notarytool keychain profile (`xcrun notarytool store-credentials`).
# It defaults to $NOTARY_PROFILE, then to "twistwright".
# Signing uses the Developer ID Application identity for the team in project.yml.
set -euo pipefail
cd "$(dirname "$0")/.."

profile="${1:-${NOTARY_PROFILE:-twistwright}}"
archive=build/Twiddles.xcarchive
app=dist/Twiddles.app
zip=dist/Twiddles.zip

echo "== Building"
xcodegen generate --quiet
rm -rf "$archive" dist
mkdir -p dist
xcodebuild -project Twiddles.xcodeproj -scheme Twiddles -configuration Release \
  -derivedDataPath build/dd -archivePath "$archive" archive -quiet
ditto "$archive/Products/Applications/Twiddles.app" "$app"
codesign --verify --strict --deep "$app"

echo "== Notarizing (profile: $profile)"
ditto -c -k --keepParent "$app" "$zip"
xcrun notarytool submit "$zip" --wait --keychain-profile "$profile" | tee build/notary.log
grep -q "status: Accepted" build/notary.log || {
  echo "release.sh: notarization was not accepted; see build/notary.log" >&2
  exit 1
}

echo "== Stapling"
xcrun stapler staple "$app"
spctl --assess --type execute --verbose "$app"

# Zip again so the download carries the stapled ticket.
rm "$zip"
ditto -c -k --keepParent "$app" "$zip"
echo "== Done: $zip"
