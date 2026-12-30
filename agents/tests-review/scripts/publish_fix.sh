#!/usr/bin/env bash
# Commit the named test files and push them to the branch of the pull request. When the push is not possible, keep
# the diff for comment.sh.
#
# Input, as environment variables: clone, files (one path per line), subject (the end of the commit title).
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

read_state
[[ $fix == true ]] || fail "this pull request was prepared in audit mode: nothing can be published"
[[ -n ${subject:-} && $subject != *$'\n'* ]] || fail "subject must be one line"
cd "$clone"
export GIT_LITERAL_PATHSPECS=1

mapfile -t paths < <(grep -v '^[[:space:]]*$' <<<"${files:-}" || true)
((${#paths[@]})) || fail "files is empty"
for path in "${paths[@]}"; do
  [[ ! -d $path ]] || fail "name each file, not a folder: $path"
  [[ $path != .github/* ]] || fail "never change CI configuration: $path"
  [[ -n $(git status --porcelain -- "$path") ]] || fail "no change in this file: $path"
done

git reset --quiet
git add -- "${paths[@]}"
others=$(git diff --name-only)
[[ -z $others ]] || fail "these files are also changed. Restore them with git restore, or add them to files if they
are test files:
$others"

git diff --cached >"$folder/fix.diff"
if [[ $fork == true ]]; then
  echo "NOT PUSHED: the branch is in a fork. comment adds the diff to the comment."
  exit 0
fi

[[ -n $(git config user.name || true) ]] || git config user.name tests-review
[[ -n $(git config user.email || true) ]] || git config user.email tests-review@users.noreply.github.com
git commit --quiet -m "test(tests-review): $subject"
if output=$(push); then
  rm "$folder/fix.diff"
  echo "PUSHED: $(git rev-parse HEAD)"
else
  echo "NOT PUSHED: the push was rejected. comment adds the diff to the comment."
  echo "$output"
fi
