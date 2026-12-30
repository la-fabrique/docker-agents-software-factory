#!/usr/bin/env bash
# Evaluate the agent tests-review. Every argument goes to `docker agent eval`. See README.md.
#
#   ANTHROPIC_API_KEY=... evals/tests-review/run.sh --only weak-tests
set -euo pipefail
evals=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
agent=$evals/../../agents/tests-review
image=tests-review-eval

fail() { echo "ERROR: $*" >&2; exit 1; }

[[ -n ${ANTHROPIC_API_KEY:-} ]] || fail "ANTHROPIC_API_KEY is not set: the agent and the judge need it"
docker info >/dev/null 2>&1 || fail "Docker does not answer: start it"
docker agent eval --help >/dev/null 2>&1 || fail "docker agent is not installed: install Docker Agent v1.175.0 or later"

docker build --quiet --tag "$image" "$evals/image" >/dev/null
exec docker agent eval "$agent/tests-review.yaml" "$evals" \
  --base-image "$image" \
  --judge-model anthropic/claude-sonnet-5-6 \
  --env ANTHROPIC_API_KEY \
  --env DOCKER_AGENT_KIT_DIR=/configs/.agents \
  --env GH_TOKEN=fake \
  --concurrency 4 \
  "$@"
