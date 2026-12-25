#!/bin/sh
# Asks Apple to validate the signed app. With UPLOAD=true it then uploads this same file, and waits until Apple has
# processed it. Running it again is safe: a build that Apple has already is not sent twice.
# Usage: send_ipa.sh FILE VERSION BUILD_NUMBER
set -eu

.github/release/require.sh APP_ID TESTFLIGHT_TESTER APP_STORE_CONNECT_KEY APP_STORE_CONNECT_KEY_ID APP_STORE_CONNECT_ISSUER_ID
export KEY_FILE="$RUNNER_TEMP/key.p8"
trap 'rm -f "$KEY_FILE"' EXIT
(umask 077 && printf '%s\n' "$APP_STORE_CONNECT_KEY" > "$KEY_FILE")

apple() {
	xcrun altool "$@" --p8-file-path "$KEY_FILE" \
		--api-key "$APP_STORE_CONNECT_KEY_ID" --api-issuer "$APP_STORE_CONNECT_ISSUER_ID"
}

ruby .github/release/app_store.rb check "$2" "$3"
if grep -qx uploaded=true "$GITHUB_OUTPUT"; then
	echo "::notice::Apple has $2 ($3) already, so nothing is sent."
else
	apple --validate-app "$1"
	[ "$UPLOAD" = true ] || exit 0
	# Validation takes minutes, and somebody may have changed the groups since the first look.
	ruby .github/release/app_store.rb audience "$2" "$3"
	apple --upload-package "$1" --wait
fi
[ "$UPLOAD" != true ] || ruby .github/release/app_store.rb confirm "$2" "$3"
