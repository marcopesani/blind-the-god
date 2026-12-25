#!/bin/sh
# Stops a release that does not come from main. A tag must also name the version of the game: v0.1.0 for 0.1.0.
# Needs the full history. SIGN=true means that the run wants to sign.
set -eu

fail() {
	echo "::error::$1"
	exit 1
}

version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
if [ "$GITHUB_REF_TYPE" = tag ]; then
	[ "$GITHUB_REF_NAME" = "v$version" ] || fail "The tag is $GITHUB_REF_NAME, but config/version in project.godot is $version"
	git merge-base --is-ancestor HEAD origin/main || fail "The commit of $GITHUB_REF_NAME is not on main"
elif [ "$SIGN" = true ]; then
	[ "$GITHUB_REF" = refs/heads/main ] || fail "Only main or a version tag can be signed, not $GITHUB_REF_NAME"
fi
