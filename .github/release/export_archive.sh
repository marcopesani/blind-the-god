#!/bin/sh
# Signs the archive with Apple's cloud certificate and writes the .ipa to build/ipa. Runs last, so that the Apple key is
# not on the disk while Godot and the project build. The key is removed at the end, also after an error.
# Effect on the Apple account: each run makes a new provisioning profile, and a new certificate when Apple needs one.
set -eu

.github/release/require.sh APP_ID APPLE_TEAM_ID APP_STORE_CONNECT_KEY APP_STORE_CONNECT_KEY_ID APP_STORE_CONNECT_ISSUER_ID

key="$RUNNER_TEMP/key.p8"
trap 'rm -f "$key"' EXIT
trap 'exit 1' INT TERM
(umask 077 && printf '%s\n' "$APP_STORE_CONNECT_KEY" > "$key")
unset APP_STORE_CONNECT_KEY

plutil -insert teamID -string "$APPLE_TEAM_ID" .github/release/export_options.plist
xcodebuild -exportArchive \
	-archivePath build/ios/BlindTheGod.xcarchive \
	-exportOptionsPlist .github/release/export_options.plist \
	-exportPath build/ipa \
	-allowProvisioningUpdates \
	-authenticationKeyPath "$key" \
	-authenticationKeyID "$APP_STORE_CONNECT_KEY_ID" \
	-authenticationKeyIssuerID "$APP_STORE_CONNECT_ISSUER_ID"
