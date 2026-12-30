<div align="center">

<img src="assets/hero.svg" alt="Docker Agents Software Factory: four single-task agents (issue, branch, pull request, review), each connected to GitHub rather than to each other." width="100%">

# Docker Agents Software Factory

**Single-task, autonomous [Docker Agent](https://docker.github.io/docker-agent/) agents that run your software factory on GitHub.**

[![Status: under construction](https://img.shields.io/badge/status-under%20construction-e8590c?style=for-the-badge)](#docker-agents-software-factory)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-2d3c4b?style=for-the-badge)](LICENSE)
[![Built on Docker Agent](https://img.shields.io/badge/built%20on-Docker%20Agent-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://github.com/docker/docker-agent)

</div>

> [!CAUTION]
> 🚧 **Under construction.** This repository is just starting. The first agent is here, but it is not ready for
> production.

## Why

A general-purpose coding agent can do almost anything, which makes it hard to trust: you cannot say in advance
what it will touch, what rights it needs, or how to check its work.

This project takes the opposite path. Each agent does **one task**, on its own, and reports its work where
your team already works: in GitHub. A small agent with a narrow job is easier to understand, to limit and to
review. Several of them, side by side, make a software factory.

## Design principles

1. **One agent, one task.**   
   Each agent does a single job. Its scope fits in one sentence.
2. **Autonomous.**  
   A run goes from start to finish with no direct human intervention. Nobody watches a terminal or answers prompts.
3. **GitHub is the interface.**  
   Agents read and write issues, pull requests, comments, labels and statuses. Humans steer them the same way: they reply to a comment, add or remove a label, review or merge a pull request. Agents never call each other: they coordinate through GitHub, with no central orchestrator.
4. **Isolated by default.**  
   An agent runs in an isolated environment: a container, a sandbox, a GitHub Actions runner, a Kubernetes pod or anything similar. Never on a developer's machine.
5. **Standard Docker Agent definitions.**  
   An agent is a plain [Docker Agent](https://github.com/docker/docker-agent) definition: portable, readable, with no dependency on a platform. See the [Docker Agent documentation](https://docker.github.io/docker-agent/).
6. **Least privilege.**  
   Each agent gets only the GitHub permissions and the tools its task needs.

## How it fits together

Something happens on GitHub: an issue is opened, a label is added, a comment is posted, a pull request is
updated. This starts the agent in charge of that task, in its own isolated environment. The agent does its job
and leaves the result on GitHub: a comment, a label, a branch, a pull request, a review.

That result is the next signal. A human picks it up, or another agent does. The whole history stays in GitHub,
where anyone on the team can read it, answer it or stop it.

## Agents

| Agent | What it does |
| ----- | ------------ |
| [`tests-review`](agents/tests-review/tests-review.yaml) | Audits the tests of a pull request and comments on it. It also fixes the tests when you ask for it. |

## Skills

Agents share these skills. You can also use them on their own. Each agent folder holds a copy of the skills it
uses, in `.agents/skills`, so the folder is all you need to run the agent. Edit `skills/`, then run
`scripts/sync-skills.py` to update the copies. CI checks them on every pull request.

| Skill | What it does |
| ----- | ------------ |
| [`tests-audit`](skills/tests-audit/SKILL.md) | Finds useless tests, and plants bugs to find those the tests miss. Report only. |
| [`tests-fix`](skills/tests-fix/SKILL.md) | Applies the `tests-audit` report. Changes test files only. |

## Evaluating the agents

[`evals/tests-review`](evals/tests-review/README.md) measures the behaviour of `tests-review` on a small fake GitHub.
Run it after a change in the instructions, the skills or the model.

## Running the agents

There are two ways to run an agent from this repository. The comments at the top of each agent file give the
command, the variables and the token permissions. The message you send names the task, for example the pull
request. The environment holds only the secrets and the settings that stay the same for every run.

- **On its own.** [Docker Agent](https://docker.github.io/docker-agent/) and a GitHub token are enough. Run it in the isolated environment you prefer:
  a container, a sandbox, GitHub Actions, Kubernetes. Start a single run with `docker agent run --exec`, from a
  cron job for example, or talk to the agent from an [AG-UI](https://docs.ag-ui.com) client with
  `docker agent serve ag-ui`.
- **In Agent Factory.** These agents are designed with
  [Agent Factory](https://github.com/la-fabrique/agent-factory) in mind, the open-source, self-hosted agent
  factory from the same team. Agent Factory is the recommended way to publish and run them at scale. It is not
  a requirement.

## License

[Apache-2.0](LICENSE).

<sub>Docker Agents Software Factory is an independent open-source project. It is not affiliated with, endorsed
or sponsored by Docker, Inc. or GitHub, Inc. Docker and Docker Agent are trademarks of Docker, Inc. GitHub is a
trademark of GitHub, Inc.</sub>
