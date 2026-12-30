# Shared by the scripts of this folder. Source it, do not run it.

fail() { echo "ERROR: $*" >&2; exit 1; }

# Check that $clone was created by prepare.sh, and set $folder.
find_folder() {
  local temp
  temp=$(realpath -- "${TMPDIR:-/tmp}")
  clone=$(realpath -m -- "${clone:?clone is required}")
  folder=$(dirname -- "$clone")
  [[ $(basename -- "$clone") == repo && $(dirname -- "$folder") == "$temp" &&
    $(basename -- "$folder") =~ ^tests-review\.[A-Za-z0-9]{6}$ ]] || fail "not a folder created by prepare: $clone"
}

# Read what prepare.sh saved about the pull request.
read_state() {
  local state
  find_folder
  [[ -f $folder/state ]] || fail "no pull request prepared in $folder"
  mapfile -t state <"$folder/state"
  repository=${state[0]} number=${state[1]} fork=${state[2]} branch=${state[3]} fix=${state[4]}
}

# Push the current commit to the branch of the pull request, with the token of gh. Never force.
push() {
  git -c credential.helper= -c credential.helper='!gh auth git-credential' \
    push "$@" origin "HEAD:refs/heads/$branch" 2>&1
}
