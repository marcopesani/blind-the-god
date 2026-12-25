#!/bin/sh
# Stops when the settings that protect the Apple secrets are missing on GitHub. A job that names a missing environment
# creates it without protection, so this runs first, in a job that names none.
# It only reports what the settings are. It protects nothing itself: who can change this file can remove the check.
# Needs GH_TOKEN, GITHUB_REPOSITORY and SECRETS_IN_REPOSITORY (true when a secret is still outside the environment).
set -eu

fail() {
	echo "::error::$1. Signing and uploading stay off. See store/README.md, section 'Protection'."
	exit 1
}

ask() { gh api "repos/$GITHUB_REPOSITORY/$1" 2> /dev/null; }
# has <text in JSON> <jq condition>
has() { printf %s "$1" | jq -e "$2" > /dev/null; }

[ "$SECRETS_IN_REPOSITORY" = false ] || fail "Apple secrets are still repository secrets, so every branch can read them"

environment=$(ask environments/app-store) || fail "The environment app-store does not exist"
has "$environment" 'any(.protection_rules[]?; .type == "required_reviewers")' || fail "The environment app-store has no required reviewer"
has "$environment" '.can_admins_bypass == false' || fail "Administrators can skip the rules of the environment app-store"
has "$environment" '.deployment_branch_policy.custom_branch_policies == true' || fail "The environment app-store is open to every branch"
refs=$(ask environments/app-store/deployment-branch-policies) || fail "The allowed branches of app-store cannot be read"
has "$refs" '[.branch_policies[] | "\(.type) \(.name)"] | sort == ["branch main", "tag v*"]' ||
	fail "The environment app-store must allow the branch main and the tags v*, and nothing else"

main=$(ask rules/branches/main) || fail "The rules of main cannot be read"
has "$main" '[.[].type] | contains(["pull_request", "non_fast_forward", "deletion"])' ||
	fail "main has no active ruleset that asks for pull requests and blocks force pushes and deletion"
rulesets=$(ask rulesets) || fail "The rulesets cannot be read"
has "$rulesets" 'any(.[]; .target == "tag" and .enforcement == "active")' || fail "No active ruleset protects the version tags"
echo "The environment and the rulesets are in place."
