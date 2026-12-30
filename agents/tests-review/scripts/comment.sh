#!/usr/bin/env bash
# Write the comment of tests-review on the pull request, or update it when it exists. Adds the marker, and the diff
# that publish_fix.sh could not push.
#
# Input, as environment variables: clone, body_file (the path of a Markdown file).
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

marker='<!-- tests-review -->'
max_characters=65536 # limit of GitHub

read_state
[[ -s ${body_file:-} ]] || fail "body_file is missing or empty: ${body_file:-}"

comment=$folder/comment.out.md
{
  echo "$marker"
  grep -vxF -- "$marker" "$body_file" || true
} >"$comment"
if [[ -s $folder/fix.diff ]]; then
  {
    printf '\n<details><summary>Test changes, not pushed</summary>\n\n~~~~~~~~~~diff\n'
    cat "$folder/fix.diff"
    printf '\n~~~~~~~~~~\n\n</details>\n'
  } >>"$comment"
fi
size=$(LC_ALL=C.UTF-8 wc -m <"$comment")
((size <= max_characters)) || fail "the comment has $size characters with the diff, the limit is $max_characters"

# shellcheck disable=SC2016
id=$(gh api graphql --paginate -f owner="${repository%/*}" -f name="${repository#*/}" -F number="$number" -f query='
  query($owner: String!, $name: String!, $number: Int!, $endCursor: String) {
    repository(owner: $owner, name: $name) { pullRequest(number: $number) {
      comments(first: 100, after: $endCursor) {
        nodes { databaseId viewerDidAuthor body }
        pageInfo { hasNextPage endCursor }
      } } } }' --jq '.data.repository.pullRequest.comments.nodes[]
        | select(.viewerDidAuthor and (.body | startswith("'"$marker"'"))) | .databaseId')
id=${id%%$'\n'*}

if [[ -n $id ]]; then
  gh api -X PATCH "repos/$repository/issues/comments/$id" -F body=@"$comment" --jq '"UPDATED: " + .html_url'
else
  gh api -X POST "repos/$repository/issues/$number/comments" -F body=@"$comment" --jq '"CREATED: " + .html_url'
fi
