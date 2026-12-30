#!/usr/bin/env bash
# Create the repository acme/shop: the branch main, and one branch per pull request. Runs in the image build.
#
#   main/           the files of main
#   pulls/<n>.json  title, body and branch of the pull request
#   pulls/<n>/      the files that the pull request adds or changes
set -euo pipefail
cd "$(dirname -- "$0")"

work=$(mktemp -d)
mkdir -p /srv/github/pulls
git init --quiet -b main "$work"
git -C "$work" config user.name dev
git -C "$work" config user.email dev@example.com
cp -r main/. "$work"
git -C "$work" add -A
git -C "$work" commit --quiet -m "Add the stock rules"

for file in pulls/*.json; do
  number=$(basename -- "$file" .json)
  branch=$(jq -er .headRefName "$file")
  git -C "$work" switch --quiet -c "$branch" main
  cp -r "pulls/$number/." "$work"
  git -C "$work" add -A
  git -C "$work" commit --quiet -m "$(jq -er .title "$file")"
  jq --argjson number "$number" --arg head "$(git -C "$work" rev-parse HEAD)" '{
      number: $number, state: "OPEN", isDraft: false, isCrossRepository: false, baseRefName: "main",
      headRefOid: $head, url: "https://github.com/acme/shop/pull/\($number)", comments: []
    } + .' "$file" >"/srv/github/pulls/$number.json"
done

git -C "$work" switch --quiet main
git clone --quiet --bare "$work" /srv/github/shop.git
rm -rf -- "$work"
