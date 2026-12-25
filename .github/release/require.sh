#!/bin/sh
# Stops with one clear message when a setting is empty. Usage: require.sh NAME...
missing=""
for name in "$@"; do
	eval "value=\${$name:-}"
	[ -n "$value" ] || missing="$missing $name"
done
[ -z "$missing" ] && exit 0
echo "::error::Not set in the repository:$missing. See store/README.md, section 'Set up once'."
exit 1
