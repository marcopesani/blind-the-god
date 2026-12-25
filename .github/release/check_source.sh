#!/bin/sh
# Stops unless an earlier Release run can be trusted as the source of a signed app. The name of its branch is not enough:
# an old run on main may have used an older workflow, from before the protections.
# The approval is the part that a workflow cannot make up: GitHub stores it when the reviewer lets the signing job start.
# Needs GH_TOKEN, GITHUB_REPOSITORY and GITHUB_REPOSITORY_OWNER. Usage: check_source.sh RUN_ID BUILD_NUMBER
set -eu

fail() {
	echo "::error::$1. See store/README.md, section 'Release on iOS'." >&2
	exit 1
}
ask() { gh api "repos/$GITHUB_REPOSITORY/$1" || fail "GitHub does not show $1"; }
# must <message when it is not so> <JSON> <jq condition>
must() {
	printf %s "$2" | jq -e --arg repository "$GITHUB_REPOSITORY" --arg owner "$GITHUB_REPOSITORY_OWNER" --arg build "$BUILD" \
		--arg protected "${protected:-}" "$3" > /dev/null 2>&1 || fail "$1"
}

RUN=$1 BUILD=$2
echo "$RUN" | grep -Eqx '[0-9]+' || fail "The run has to be a number"

run=$(ask "actions/runs/$RUN")
must "The run is not from the Release workflow of this repository" "$run" \
	'.path == ".github/workflows/release.yml" and .head_repository.full_name == $repository'
must "The run was not started by a version tag, or by hand on main or a version tag" "$run" \
	'(.event == "push" and (.head_branch | test("^v[0-9.]+$"))) or (.event == "workflow_dispatch" and (.head_branch | test("^(main|v[0-9.]+)$")))'
must "The build number does not belong to that run" "$run" '.run_number as $number | $build | test("^\($number)\\.[0-9]+$")'

sha=$(printf %s "$run" | jq -r .head_sha)
comparison=$(ask "compare/main...$sha")
must "The commit of the run is not on main" "$comparison" '.status == "identical" or .status == "behind"'

# The newest change of a protection. A build from before it was made under other rules.
environment=$(ask environments/app-store)
rulesets=$(ask 'rulesets?per_page=100')
protected=$(printf '%s\n%s' "$environment" "$rulesets" | jq -rs '[.[0].updated_at, .[1][].updated_at] | map(sub("\\.[0-9]+"; "") | fromdate) | max') ||
	fail "The time of the protections cannot be read"
must "The run is older than the last change of the protections. Make a new build" "$run" '(.created_at | fromdate) > ($protected | tonumber)'

approvals=$(ask "actions/runs/$RUN/approvals")
must "The owner did not approve the signing in that run" "$approvals" \
	'any(.[]; .state == "approved" and .user.login == $owner and any(.environments[]; .name == "app-store"))
		and all(.[]; .state == "approved")'
# The whole run may have failed later, at the upload. The signing itself has to have passed, in any attempt.
jobs=$(ask "actions/runs/$RUN/jobs?filter=all&per_page=100")
must "The signing in that run did not succeed" "$jobs" \
	'any(.jobs[]; .name == "iOS, sign" and .conclusion == "success")'
echo "Build $BUILD comes from $sha, and its signing was approved."
