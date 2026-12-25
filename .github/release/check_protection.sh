#!/bin/sh
# Stops when the settings that protect the Apple secrets are missing on GitHub. A job that names a missing environment
# creates it without protection, so this runs first, in a job that names none.
# It only reports what the settings are. It protects nothing itself: who can change this file can remove the check.
# Needs GH_TOKEN, GITHUB_REPOSITORY and SECRETS_IN_REPOSITORY (true when a secret is still outside the environment).
set -eu

missing=0
# need <message when it is missing> <jq condition> <address on GitHub>
need() {
	# The answer of GitHub stays in the log: 404 is a missing setting, 403 is a setting that this job may not read.
	answer=$(gh api "repos/$GITHUB_REPOSITORY/$3") || answer=null
	printf %s "$answer" | jq -e "$2" > /dev/null 2>&1 && return
	echo "::error::$1"
	missing=1
}

[ "$SECRETS_IN_REPOSITORY" = false ] || {
	echo "::error::Apple secrets are still repository secrets, so every branch can read them"
	missing=1
}
need "The environment app-store does not exist" '.name == "app-store"' environments/app-store
need "The environment app-store has no required reviewer" 'any(.protection_rules[]; .type == "required_reviewers")' environments/app-store
need "Administrators can skip the rules of the environment app-store" '.can_admins_bypass == false' environments/app-store
need "The environment app-store must allow the branch main and the tags v*, and nothing else" \
	'[.branch_policies[] | "\(.type) \(.name)"] | sort == ["branch main", "tag v*"]' environments/app-store/deployment-branch-policies
need "main has no active ruleset that asks for pull requests and passed checks, and blocks force pushes and deletion" \
	'[.[].type] | contains(["pull_request", "required_status_checks", "non_fast_forward", "deletion"])' rules/branches/main
need "No active ruleset protects the version tags" 'any(.[]; .target == "tag" and .enforcement == "active")' rulesets

[ $missing = 0 ] || {
	echo "Signing and uploading stay off. See store/README.md, section 'Protection'."
	exit 1
}
echo "The environment and the rulesets are in place."
