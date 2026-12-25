#!/bin/sh
# Signs the iOS archive with the certificate and the profile from the secrets, and writes build/ipa/BlindTheGod.ipa.
# It has no key for the Apple account and never asks Apple for anything, so it cannot make or renew a certificate or a
# profile. When one of them ends, it stops. Needs a Mac.
set -eu

fail() {
	echo "::error::$1 See store/README.md, section 'Signing'."
	exit 1
}

.github/release/require.sh APP_ID APPLE_TEAM_ID IOS_CERTIFICATE_P12 IOS_CERTIFICATE_PASSWORD IOS_PROFILE

work=$(mktemp -d)
keychain="$work/signing.keychain-db"
installed=""
clean_up() {
	security delete-keychain "$keychain" 2> /dev/null || true
	security list-keychains -d user -s login.keychain-db
	rm -rf "$work" ${installed:+"$installed"}
}
trap clean_up EXIT
umask 077

# The profile: made for this app and team, still valid, and for the App Store.
printf %s "$IOS_PROFILE" | base64 --decode > "$work/profile"
security cms -D -i "$work/profile" > "$work/profile.plist" 2> /dev/null || fail "IOS_PROFILE is not a provisioning profile."
profile() { plutil -extract "$1" raw "$work/profile.plist"; }
[ "$(profile 'Entitlements.application-identifier')" = "$APPLE_TEAM_ID.$APP_ID" ] || fail "The profile is for another app."
! profile ProvisionedDevices > /dev/null 2>&1 || fail "The profile is for test devices, not for the App Store."
[ "$(profile ExpirationDate)" \> "$(date -u +%Y-%m-%dT%H:%M:%SZ)" ] || fail "The profile ended on $(profile ExpirationDate)."

# The certificate: approved in this repository, and the one that the profile names.
password=$(uuidgen)
security create-keychain -p "$password" "$keychain"
security set-keychain-settings -lut 1800 "$keychain"
security unlock-keychain -p "$password" "$keychain"
printf %s "$IOS_CERTIFICATE_P12" | base64 --decode > "$work/certificate.p12"
security import "$work/certificate.p12" -k "$keychain" -f pkcs12 -P "$IOS_CERTIFICATE_PASSWORD" -T /usr/bin/codesign > /dev/null 2>&1 ||
	fail "IOS_CERTIFICATE_P12 does not open with IOS_CERTIFICATE_PASSWORD."
security set-key-partition-list -S apple-tool:,apple: -s -k "$password" "$keychain" > /dev/null
certificate=$(profile DeveloperCertificates.0 | base64 --decode | shasum | cut -d ' ' -f 1 | tr a-f A-F)
security find-identity -p codesigning "$keychain" | grep -q "$certificate" || fail "The profile is for another certificate."
grep -qx "$certificate" "${APPROVED_CERTIFICATES:-.github/release/certificates.txt}" ||
	fail "The certificate $certificate is not in certificates.txt."
security list-keychains -d user -s "$keychain" login.keychain-db

profiles="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$profiles"
installed="$profiles/$(profile UUID).mobileprovision"
cp "$work/profile" "$installed"

options="$work/export_options.plist"
cp .github/release/export_options.plist "$options"
plutil -insert teamID -string "$APPLE_TEAM_ID" "$options"
plutil -insert signingCertificate -string "$certificate" "$options"
plutil -insert provisioningProfiles -json "{\"$APP_ID\": \"$(profile UUID)\"}" "$options"
xcodebuild -exportArchive \
	-archivePath build/ios/BlindTheGod.xcarchive \
	-exportOptionsPlist "$options" \
	-exportPath build/ipa
