#!/usr/bin/env bash
# Archive StationCoach and upload the ipa to TestFlight.
# Run this on a Mac, from the repository root, with the secrets from docs/testflight.md
# exported in the environment. The script refuses to continue when one is missing.

set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

required=(
  APPLE_TEAM_ID
  APP_STORE_CONNECT_API_KEY_ID
  APP_STORE_CONNECT_ISSUER_ID
  APP_STORE_CONNECT_API_KEY_P8_BASE64
  IOS_DISTRIBUTION_CERTIFICATE_P12_BASE64
  IOS_DISTRIBUTION_CERTIFICATE_PASSWORD
  IOS_PROVISIONING_PROFILE_BASE64
)

missing=0
for name in "${required[@]}"; do
  if [[ -z "${!name:-}" ]]; then
    echo "Missing ${name}. See docs/testflight.md." >&2
    missing=1
  fi
done
if [[ "$missing" -ne 0 ]]; then
  exit 1
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

key_dir="$work/private_keys"
mkdir -p "$key_dir"
echo "$APP_STORE_CONNECT_API_KEY_P8_BASE64" | base64 --decode > "$key_dir/AuthKey_${APP_STORE_CONNECT_API_KEY_ID}.p8"
echo "$IOS_DISTRIBUTION_CERTIFICATE_P12_BASE64" | base64 --decode > "$work/distribution.p12"
echo "$IOS_PROVISIONING_PROFILE_BASE64" | base64 --decode > "$work/profile.mobileprovision"

profile_uuid="$(security cms -D -i "$work/profile.mobileprovision" | plutil -extract UUID raw -)"
profile_name="$(security cms -D -i "$work/profile.mobileprovision" | plutil -extract Name raw -)"
mkdir -p "$HOME/Library/MobileDevice/Provisioning Profiles"
cp "$work/profile.mobileprovision" "$HOME/Library/MobileDevice/Provisioning Profiles/${profile_uuid}.mobileprovision"

keychain="$work/signing.keychain-db"
keychain_password="$(uuidgen)"
security create-keychain -p "$keychain_password" "$keychain"
security set-keychain-settings -lut 21600 "$keychain"
security unlock-keychain -p "$keychain_password" "$keychain"
security import "$work/distribution.p12" -P "$IOS_DISTRIBUTION_CERTIFICATE_PASSWORD" -A -t cert -f pkcs12 -k "$keychain"
security set-key-partition-list -S apple-tool:,apple: -s -k "$keychain_password" "$keychain"
security list-keychains -d user -s "$keychain" $(security list-keychains -d user | tr -d '"')

cat > "$work/ExportOptions.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key>
  <string>app-store-connect</string>
  <key>destination</key>
  <string>export</string>
  <key>signingStyle</key>
  <string>manual</string>
  <key>teamID</key>
  <string>${APPLE_TEAM_ID}</string>
  <key>uploadSymbols</key>
  <true/>
  <key>provisioningProfiles</key>
  <dict>
    <key>dev.isaimartinez.StationCoach</key>
    <string>${profile_name}</string>
  </dict>
</dict>
</plist>
EOF

archive="$work/StationCoach.xcarchive"
xcodebuild \
  -project ios/StationCoach.xcodeproj \
  -scheme StationCoach \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$archive" \
  DEVELOPMENT_TEAM="$APPLE_TEAM_ID" \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="Apple Distribution" \
  PROVISIONING_PROFILE_SPECIFIER="$profile_name" \
  archive

xcodebuild \
  -exportArchive \
  -archivePath "$archive" \
  -exportPath "$work/export" \
  -exportOptionsPlist "$work/ExportOptions.plist"

API_PRIVATE_KEYS_DIR="$key_dir" xcrun altool \
  --upload-app \
  --type ios \
  --file "$work/export/StationCoach.ipa" \
  --apiKey "$APP_STORE_CONNECT_API_KEY_ID" \
  --apiIssuer "$APP_STORE_CONNECT_ISSUER_ID"

echo "Upload submitted. App Store Connect still has to process the build before TestFlight shows it."
