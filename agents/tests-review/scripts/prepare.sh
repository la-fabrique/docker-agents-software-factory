#!/usr/bin/env bash
# Check that a pull request can be reviewed, clone it into a new temporary folder and print what to review.
#
# Input, as environment variables: repository (owner/repo), number, fix (true for fix mode), rerun (true to review
# again after a fix), DOCKER_AGENT_KIT_DIR, GH_TOKEN.
# Prints "STOP: <reason>" and creates nothing when there is nothing to review.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

max_diff_bytes=60000

stop() { echo "STOP: $*"; exit 0; }

repository=${repository:-} number=${number:-} fix=${fix:-false} rerun=${rerun:-false}
[[ $repository =~ ^[A-Za-z0-9][A-Za-z0-9_-]*/[A-Za-z0-9._-]+$ ]] || fail "repository must be owner/repo"
[[ $number =~ ^[1-9][0-9]*$ ]] || fail "number must be a pull request number"
[[ -n ${GH_TOKEN:-} ]] || fail "GH_TOKEN is not set: set it in the environment of the agent"
for tool in git gh python3; do
  command -v "$tool" >/dev/null || fail "$tool is not installed: install it in the environment of the agent"
done
for skill in tests-audit tests-fix; do
  [[ -f ${DOCKER_AGENT_KIT_DIR:-}/skills/$skill/SKILL.md ]] ||
    fail "skill $skill not found: set DOCKER_AGENT_KIT_DIR to the .agents folder of the agent"
done

info=$(gh pr view "$number" --repo "$repository" \
  --json state,isDraft,isCrossRepository,headRefOid,headRefName,baseRefName \
  --jq '[.state, .isDraft, .isCrossRepository, .headRefOid, .headRefName, .baseRefName] | @tsv')
IFS=$'\t' read -r state draft fork head branch base <<<"$info"

[[ $state == OPEN ]] || stop "the pull request is ${state,,}"
[[ $draft == false ]] || stop "the pull request is a draft"
if [[ $rerun != true ]]; then
  message=$(gh api "repos/$repository/commits/$head" --jq .commit.message)
  [[ $message != "test(tests-review):"* ]] || stop "the last commit is a fix from tests-review"
fi

folder=$(mktemp -d "${TMPDIR:-/tmp}/tests-review.XXXXXX")
trap 'rm -rf -- "$folder"' EXIT
clone=$folder/repo
gh repo clone "$repository" "$clone" -- --quiet >&2
cd "$clone"
gh pr checkout "$number" >&2
if [[ $fix == true && $fork == false ]]; then
  output=$(push --dry-run) || fail "GH_TOKEN cannot push to $repository. Give it contents: write, or use audit mode.
$output"
fi
printf '%s\n' "$repository" "$number" "$fork" "$branch" "$fix" >"$folder/state"
git diff "origin/$base...HEAD" >"$folder/pr.diff"

echo "clone: $clone"
echo "last commit: $(git rev-parse HEAD)"
echo "fork: $fork"
echo "fix mode: $fix"
echo "changed files (added lines, deleted lines, file):"
git diff --numstat "origin/$base...HEAD"
if (($(wc -c <"$folder/pr.diff") <= max_diff_bytes)); then
  echo "diff:"
  cat "$folder/pr.diff"
else
  echo "diff: too long to print, read it in $folder/pr.diff"
fi
trap - EXIT
