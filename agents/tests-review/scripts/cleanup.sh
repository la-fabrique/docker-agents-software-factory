#!/usr/bin/env bash
# Delete the temporary folder that prepare.sh created. Refuses any other folder.
#
# Input, as an environment variable: clone (the path that prepare.sh printed).
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

find_folder
if [[ -d $folder ]]; then
  chmod -R u+w -- "$folder" # some tools make their files read-only
  rm -rf -- "$folder"
fi
echo "deleted: $folder"
