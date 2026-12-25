#!/bin/sh
# Stops when the settings that protect the Apple secrets are missing or too weak on GitHub. A job that names a missing
# environment creates it without protection, so this runs first, in a job that names none.
# This is a check against mistakes, not a barrier: who can change this file can remove it. Only the settings protect.
# What it cannot see or does not find counts as missing. Limits: store/README.md, section 'Protection'.
# Needs GH_TOKEN, GITHUB_REPOSITORY, GITHUB_REPOSITORY_OWNER and SECRETS_IN_REPOSITORY (true when a secret is still
# outside the environment).
set -eu

missing=0
report() {
	echo "::error::$1"
	missing=1
}
# The answer of GitHub stays in the log: 404 is a missing setting, 403 is a setting that this job may not read.
ask() { gh api "repos/$GITHUB_REPOSITORY/$1" || echo null; }
# need <message when it is missing> <JSON> <jq condition>
need() {
	printf %s "$2" | jq -e --arg owner "$GITHUB_REPOSITORY_OWNER" "$3" > /dev/null 2>&1 || report "$1"
}

[ "$SECRETS_IN_REPOSITORY" = false ] || report "Apple secrets are still repository secrets, so every branch can read them"

# One environment for the signature and one for the upload: GitHub stores an approval with the name of its environment,
# and nothing else tells the two apart. It also keeps the Apple key away from the signing job.
for name in app-store-sign app-store; do
	environment=$(ask "environments/$name")
	need "The environment $name does not exist" "$environment" ".name == \"$name\""
	need "The owner of the repository must be the only required reviewer of the environment $name" "$environment" \
		'[.protection_rules[] | select(.type == "required_reviewers") | .reviewers[] | "\(.type) \(.reviewer.login)"] == ["User \($owner)"]'
	need "Administrators can skip the rules of the environment $name" "$environment" '.can_admins_bypass == false'
	need "The environment $name is not limited to chosen branches and tags" "$environment" \
		'.deployment_branch_policy.custom_branch_policies == true'
	need "The environment $name must allow the branch main and the tags v*, and nothing else" \
		"$(ask "environments/$name/deployment-branch-policies")" \
		'.total_count == 2 and ([.branch_policies[] | "\(.type) \(.name)"] | sort) == ["branch main", "tag v*"]'
done

rulesets=$(ask 'rulesets?per_page=100')
need "There are more rulesets than this check can read" "$rulesets" 'length < 100'
# find_ruleset <what it is for> <branch or tag> <the ref it has to cover> <jq condition on its rules>
# One ruleset has to do the whole job, so that nobody has to add up several of them.
find_ruleset() {
	for id in $(printf %s "$rulesets" | jq -r '.[]?.id'); do
		ruleset=$(ask "rulesets/$id")
		printf %s "$ruleset" | jq -e --arg target "$2" --arg ref "$3" ".enforcement == \"active\" and .target == \$target
			and (.conditions.ref_name | (.include | index(\$ref)) != null and .exclude == []) and ($4)" > /dev/null 2>&1 || continue
		reviewed="$id $(printf %s "$ruleset" | jq -r .updated_at)"
		grep -qxF "$reviewed" .github/release/rulesets.txt && return
		report "Nobody has confirmed who can bypass the ruleset for $1. Read it on GitHub, then add '$reviewed' to rulesets.txt"
		return
	done
	report "No active ruleset is strong enough for $1"
}
# 15368 is GitHub Actions: without it, any app can report a check with the same name as passed.
find_ruleset "main" branch refs/heads/main '(["non_fast_forward", "deletion"] - [.rules[].type] == [])
	and any(.rules[]; .type == "pull_request" and (.parameters | .required_approving_review_count >= 1
		and .dismiss_stale_reviews_on_push and .require_last_push_approval))
	and (["test", "android", "ios"] - [.rules[] | select(.type == "required_status_checks")
		| .parameters.required_status_checks[] | select(.integration_id == 15368) | .context] == [])'
find_ruleset "the version tags" tag 'refs/tags/v*' '["creation", "update", "deletion"] - [.rules[].type] == []'

[ $missing = 0 ] || {
	echo "Signing and uploading stay off. See store/README.md, section 'Protection'."
	exit 1
}
echo "The settings that this check can see are as expected. It does not replace a look at them on GitHub."
