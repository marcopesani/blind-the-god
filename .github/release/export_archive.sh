#!/bin/sh
# Signs the iOS archive with Apple's cloud certificate. Usage: export_archive.sh export|upload
# "export" writes the signed file to build/ipa. "upload" sends it to App Store Connect, for TestFlight.
set -eu
options="$RUNNER_TEMP/export_options.plist"
cp .github/release/export_options.plist "$options"
plutil -replace teamID -string "$APPLE_TEAM_ID" "$options"
plutil -replace destination -string "$1" "$options"
xcodebuild -exportArchive \
	-archivePath build/ios/BlindTheGod.xcarchive \
	-exportOptionsPlist "$options" \
	-exportPath build/ipa \
	-allowProvisioningUpdates \
	-authenticationKeyPath "$RUNNER_TEMP/key.p8" \
	-authenticationKeyID "$APP_STORE_CONNECT_KEY_ID" \
	-authenticationKeyIssuerID "$APP_STORE_CONNECT_ISSUER_ID"
