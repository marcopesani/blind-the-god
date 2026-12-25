#!/bin/sh
# Writes the values of one release into export_presets.cfg. Run it from the project folder.
# Needs APP_ID and BUILD_NUMBER. For iOS it also needs APPLE_TEAM_ID.
set -eu

fail() {
	echo "::error::$1"
	exit 1
}

# set_option <key> <value as written in the file>
set_option() {
	grep -q "^$1=" export_presets.cfg || fail "export_presets.cfg has no line for $1"
	sed -i.bak "s|^$1=.*|$1=$2|" export_presets.cfg
	rm export_presets.cfg.bak
}

# Android refuses hyphens and Apple refuses underscores, so the shared ID has neither.
echo "$APP_ID" | grep -Eqx '[a-z][a-z0-9]*(\.[a-z][a-z0-9]*)+' ||
	fail "APP_ID '$APP_ID' must look like com.yourname.blindthegod: lowercase letters, digits and dots"
case "$APP_ID" in com.example.*) fail "APP_ID is still the placeholder. The stores refuse com.example" ;; esac

set_option package/unique_name "\"$APP_ID\""
set_option application/bundle_identifier "\"$APP_ID\""
set_option version/code "$BUILD_NUMBER"
set_option application/version "\"$BUILD_NUMBER\""
set_option application/app_store_team_id "\"${APPLE_TEAM_ID:-}\""
