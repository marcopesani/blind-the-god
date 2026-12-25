#!/bin/sh
# Stops when the tag does not name the version of the game (v0.1.0 for 0.1.0), or when its commit is not on main.
# Needs the full history.
set -eu

fail() {
	echo "::error::$1"
	exit 1
}

version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
[ "$GITHUB_REF_NAME" = "v$version" ] || fail "The tag is $GITHUB_REF_NAME, but config/version in project.godot is $version"
git merge-base --is-ancestor HEAD origin/main || fail "The commit of $GITHUB_REF_NAME is not on main"
