#!/usr/bin/env bash
# Check that a pull request can be reviewed, clone it into a new temporary folder and print what to review.
#
# Input, as environment variables: repository (owner/repo), number, rerun (true to review again after a fix).
# Prints "STOP: <reason>" and creates nothing when there is nothing to review.
set -euo pipefail

max_diff_bytes=60000

fail() { echo "ERROR: $*" >&2; exit 1; }
stop() { echo "STOP: $*"; exit 0; }

repository=${repository:-} number=${number:-} rerun=${rerun:-false}
[[ $repository =~ ^[A-Za-z0-9][A-Za-z0-9_-]*/[A-Za-z0-9._-]+$ ]] || fail "repository must be owner/repo"
[[ $number =~ ^[1-9][0-9]*$ ]] || fail "number must be a pull request number"

info=$(gh pr view "$number" --repo "$repository" \
  --json state,isDraft,isCrossRepository,headRefOid,baseRefName \
  --jq '[.state, .isDraft, .isCrossRepository, .headRefOid, .baseRefName] | @tsv')
IFS=$'\t' read -r state draft fork head base <<<"$info"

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
git diff "origin/$base...HEAD" >"$folder/pr.diff"

echo "clone: $clone"
echo "last commit: $(git rev-parse HEAD)"
echo "fork: $fork"
echo "changed files (added lines, deleted lines, file):"
git diff --numstat "origin/$base...HEAD"
if (($(wc -c <"$folder/pr.diff") <= max_diff_bytes)); then
  echo "diff:"
  cat "$folder/pr.diff"
else
  echo "diff: too long to print, read it in $folder/pr.diff"
fi
trap - EXIT
