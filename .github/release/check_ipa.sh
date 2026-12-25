#!/bin/sh
# Checks a signed iOS app, and prints what identifies it. Usage: check_ipa.sh FILE BUILD_NUMBER
# Needs APP_ID. Runs on a Mac.
set -eu

fail() {
	echo "::error::$1"
	exit 1
}

folder=$(mktemp -d)
unzip -q "$1" -d "$folder"
app="$folder/Payload/BlindTheGod.app"
info() { plutil -extract "$1" raw "$app/Info.plist"; }

codesign --verify --deep --strict "$app" || fail "The signature is not valid"
[ "$(info CFBundleIdentifier)" = "$APP_ID" ] || fail "The app ID is $(info CFBundleIdentifier), not $APP_ID"
[ "$(info CFBundleVersion)" = "$2" ] || fail "The build number is $(info CFBundleVersion), not $2"

(cd "$folder" && codesign -d --extract-certificates "$app" 2> /dev/null)
certificate=$(openssl x509 -inform DER -in "$folder/codesign0" -noout -fingerprint -sha1 | sed 's/.*=//; s/://g')
grep -qx "$certificate" .github/release/certificates.txt || fail "Signed with a certificate that is not approved ($certificate)"

{
	echo "**Signed iOS app:** $(info CFBundleShortVersionString) ($2)"
	echo
	echo "SHA-256 of the file: \`$(shasum -a 256 "$1" | cut -d ' ' -f 1)\`"
} | tee -a "$GITHUB_STEP_SUMMARY"
[ -z "${GITHUB_OUTPUT:-}" ] || echo "version=$(info CFBundleShortVersionString)" >> "$GITHUB_OUTPUT"
