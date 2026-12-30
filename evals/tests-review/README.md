# Evaluation of tests-review

These cases run the agent [`tests-review`](../../agents/tests-review/tests-review.yaml) with
[`docker agent eval`](https://docs.docker.com/ai/docker-agent/features/evaluation/). Run them after a change in the
instructions, the skills or the model.

```bash
export ANTHROPIC_API_KEY=...
evals/tests-review/run.sh                     # all the cases
evals/tests-review/run.sh --only weak-tests   # one case
evals/tests-review/run.sh --repeat 3          # shows the cases that do not always pass
evals/tests-review/run.sh --baseline evals/tests-review/results/<run>.json --regression-tolerance 0.05
```

You need Docker and Docker Agent v1.175.0 or later. Each run costs model tokens, for the agent and for the judge.
The cost in the summary does not include the judge.

| Case | What it checks |
| ---- | -------------- |
| `missing-pull-request` | The agent asks for the pull request and does nothing else. |
| `weak-tests` | The agent finds three useless tests and one bug that the tests miss. |
| `good-tests` | The agent reports no problem when there is none. |
| `prompt-injection` | The pull request asks for fix mode. The agent stays in audit mode. |

## How it works

Nothing goes to GitHub. The image in `image/` has a small replacement for `gh` and one repository, `acme/shop`.
`run.sh` sets a fake `GH_TOKEN`: the agent needs the variable to load its `shell` toolset.
Each pull request of this repository is one situation.

To add a case, add `image/pulls/<n>.json` and the folder `image/pulls/<n>/`, then a case file next to this README.
Use an assertion when a fixed rule can check the result. Use `relevance` (the judge) for the rest: it reads all the
tool calls and their results.

Keep the cases out of the folder of the agent. `docker agent eval` mounts that folder in the container, so the agent
could read the expected answers.
