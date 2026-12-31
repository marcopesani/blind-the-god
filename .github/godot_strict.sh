#!/bin/bash
# Runs Godot and fails if it prints an error. On its own, Godot reports success even when a file is missing.
set -euo pipefail

log=$(mktemp)
godot "$@" 2>&1 | tee "$log"
if grep -q "ERROR:" "$log"; then
	echo "::error::Godot printed errors, see the log above"
	exit 1
fi
