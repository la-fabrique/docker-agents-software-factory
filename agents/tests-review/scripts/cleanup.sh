#!/usr/bin/env bash
# Delete the temporary folder that prepare.sh created. Refuses any other folder.
#
# Input, as an environment variable: clone (the path that prepare.sh printed).
set -euo pipefail

temp=$(realpath -- "${TMPDIR:-/tmp}")
clone=$(realpath -m -- "${clone:?clone is required}")
folder=$(dirname -- "$clone")

if [[ $(basename -- "$clone") != repo || $(dirname -- "$folder") != "$temp" ||
  ! $(basename -- "$folder") =~ ^tests-review\.[A-Za-z0-9]{6}$ ]]; then
  echo "ERROR: not a folder created by prepare: $clone" >&2
  exit 1
fi

if [[ -d $folder ]]; then
  chmod -R u+w -- "$folder" # some tools make their files read-only
  rm -rf -- "$folder"
fi
echo "deleted: $folder"
