#!/bin/bash
# Xcode projesini arsivler ve TestFlight'a yukler. GitHub'da macOS uzerinde calisir.
set -euo pipefail
cd "$(dirname "$0")/.."
sed -i '' -e "s/TEAMID0000/$TEAM_ID/" -e "s#^application/version=\"1\"#application/version=\"$BUILD\"#" export_presets.cfg
mkdir -p build/ios && touch build/.gdignore
"$GODOT" --headless --path . --import > build/import.log 2>&1 || true
"$GODOT" --headless --path . --export-release iOS build/ios/SonFener.ipa > build/export.log 2>&1 || { tail -40 build/export.log; exit 1; }
test -s build/ios/SonFener.pck
xcodebuild archive -project build/ios/SonFener.xcodeproj -scheme SonFener -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/ios/SonFener.xcarchive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" > build/archive.log 2>&1 || { grep -E 'error|FAILED' build/archive.log | tail -30; exit 1; }
cat > build/ios/options.plist <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>destination</key><string>upload</string>
<key>signingStyle</key><string>automatic</string>
<key>teamID</key><string>$TEAM_ID</string>
<key>manageAppVersionAndBuildNumber</key><false/>
</dict></plist>
P
xcodebuild -exportArchive -archivePath build/ios/SonFener.xcarchive -exportOptionsPlist build/ios/options.plist \
  -exportPath build/ios/out -allowProvisioningUpdates \
  -authenticationKeyPath "$KEY_PATH" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID" 2>&1 | grep -vE '^\s*$' | tail -40
