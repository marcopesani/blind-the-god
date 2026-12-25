#!/bin/sh
# Stops unless an earlier Release run can be trusted as the source of a signed app. The name of its branch is not enough:
# an old run on main may have used an older workflow, from before the protections.
# The approval is the part that a workflow cannot make up: GitHub stores it when the reviewer lets the signing job start.
# Writes the ID of the file to GITHUB_OUTPUT, so that exactly this file is used.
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
		--arg sha "${sha:-}" --arg protected "${protected:-}" "$3" > /dev/null 2>&1 || fail "$1"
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
signing=$(ask environments/app-store-sign)
uploading=$(ask environments/app-store)
rulesets=$(ask 'rulesets?per_page=100')
protected=$(printf '%s\n' "$signing" "$uploading" "$rulesets" |
	jq -rs '[.[0].updated_at, .[1].updated_at, .[2][].updated_at] | map(sub("\\.[0-9]+"; "") | fromdate) | max') ||
	fail "The time of the protections cannot be read"
must "The run is older than the last change of the protections. Make a new build" "$run" '(.created_at | fromdate) > ($protected | tonumber)'

artifacts=$(ask "actions/runs/$RUN/artifacts?name=app-store-$BUILD")
must "The run has to have exactly one signed app with this number, made from its own commit" "$artifacts" '.total_count == 1 and (.artifacts
	| length == 1 and (.[0] | .name == "app-store-\($build)" and .expired == false and (.id | type) == "number" and .workflow_run.head_sha == $sha))'

# Each attempt has its own signing job. The file belongs to the one that was running when the file was made. It cannot be
# from an attempt before the one that made the archive, which is the second part of the number.
jobs=$(ask "actions/runs/$RUN/jobs?filter=all&per_page=100")
must "GitHub does not show all jobs of the run" "$jobs" '.total_count == (.jobs | length)'
must "No successful signing job made this file" "$(printf '%s\n' "$artifacts" "$jobs" | jq -s .)" '(.[0].artifacts[0].created_at | fromdate) as $made
	| ($build | split(".")[1] | tonumber) as $attempt | [.[1].jobs[] | select(.name == "iOS, sign" and .conclusion == "success"
		and .head_sha == $sha and .run_attempt >= $attempt and (.started_at | fromdate) <= $made and $made <= (.completed_at | fromdate))]
	| length > 0'

# GitHub does not say which attempt an approval was for. So there have to be as many approvals of the signing as signing
# jobs that ran. A rejection stops too.
approvals=$(ask "actions/runs/$RUN/approvals")
must "The owner did not approve each signing in that run" "$(printf '%s\n' "$approvals" "$jobs" | jq -s .)" \
	'[.[0][] | select(any(.environments[]; .name == "app-store-sign"))] as $answers
		| ([.[1].jobs[] | select(.name == "iOS, sign" and (.conclusion == "success" or .conclusion == "failure")) | .started_at] | unique | length) as $ran
		| all($answers[]; .state == "approved" and .user.login == $owner) and ($answers | length) >= $ran'

[ -z "${GITHUB_OUTPUT:-}" ] || printf %s "$artifacts" | jq -r '"artifact=\(.artifacts[0].id)"' >> "$GITHUB_OUTPUT"
echo "Build $BUILD comes from $sha, and its signing was approved."
