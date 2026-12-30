#!/usr/bin/env python3
"""Plant bugs one at a time, run the tests on each, and restore the code.

    mutate.py [--budget SECONDS] plan.json

    {
      "test": "command that runs the tests in scope",
      "mutations": [
        {"id": "1", "file": "src/a.py", "old": "x < y", "new": "x <= y", "line": 12, "test": "other command"}
      ]
    }

`old` must be in the file exactly once. If it is not, give `line`, the line where it starts. `test` is optional
in a mutation. Nothing runs when an entry is wrong, when a file to change differs from the last commit, or when
the tests fail on the untouched code.

Results: SURVIVED (the tests pass), FAILED (read the output: an assertion, or code that does not compile?),
TIMEOUT, NOT RUN (the time budget is used up: run these again in a new plan).
"""

import argparse
import json
import os
import sys
import time
from pathlib import Path

sys.dont_write_bytecode = True
from run_tests import exit_on_sigterm, git, log_folder, run, tail  # noqa: E402


def load(plan_file, root):
    """Check the whole plan. Return a list of (id, path, position, original, mutated, command)."""
    try:
        plan = json.loads(Path(plan_file).read_text(encoding="utf-8"))
        entries = plan["mutations"]
        if not entries:
            sys.exit("ERROR: the plan has no mutation")
    except (OSError, ValueError, KeyError, TypeError) as error:
        sys.exit(f"ERROR: cannot read the plan: {error!r}")
    errors, mutations, dirty = [], [], {}
    for number, entry in enumerate(entries, 1):
        name = f"mutation {number}"
        try:
            name = str(entry.get("id", number))
            path = root / entry["file"]
            old, new = entry["old"].encode(), entry["new"].encode()
            command = entry.get("test") or plan["test"]
            line = entry.get("line")
            if path.is_symlink() or not path.resolve().is_relative_to(root) or not path.is_file():
                raise ValueError(f"not a file of the repository: {entry['file']}")
            if path not in dirty:
                dirty[path] = bool(git("status", "--porcelain", "--ignored", "--", f":(top,literal){entry['file']}"))
            if dirty[path]:
                raise ValueError(f"{entry['file']} is not the same as in the last commit: restore it first")
            if not old or old == new:
                raise ValueError("`old` is empty or equal to `new`")
            original = path.read_bytes()
            found = [i for i in range(len(original)) if original.startswith(old, i)]
            if line is not None:
                found = [i for i in found if original.count(b"\n", 0, i) + 1 == line]
            if len(found) != 1:
                raise ValueError(f"`old` found {len(found)} times in {entry['file']}, expected 1")
            at = found[0]
            mutated = original[:at] + new + original[at + len(old):]
            place = f"{entry['file']}:{original.count(bytes([10]), 0, at) + 1}"
            mutations.append((name, path, place, original, mutated, command))
        except KeyError as error:
            errors.append(f"{name}: missing {error}")
        except (ValueError, AttributeError, TypeError) as error:
            errors.append(f"{name}: {error}")
    if errors:
        sys.exit("ERROR: nothing was run. Fix the plan:\n" + "\n".join(errors))
    return mutations


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--budget", type=float, default=540)
    parser.add_argument("plan")
    args = parser.parse_args()
    deadline = time.monotonic() + args.budget
    root = Path(git("rev-parse", "--show-toplevel")).resolve()
    mutations = load(args.plan, root)
    logs = log_folder() / f"mutate-{time.time_ns()}"
    logs.mkdir()
    exit_on_sigterm()

    durations = {}
    for command in dict.fromkeys(mutation[5] for mutation in mutations):
        log = logs / f"untouched-{len(durations) + 1}.log"
        code, seconds = run(command, max(deadline - time.monotonic(), 1), log)
        if code != 0:
            result = "time out" if code is None else "fail"
            sys.exit(f"ERROR: the tests {result} on the untouched code: {command}\n{tail(log, 40, 4000)}")
        durations[command] = seconds
        print(f"untouched code: passed in {seconds:.1f} s: {command}", flush=True)

    # Build tools and Python compare modification times, sometimes in whole seconds. Give each version of a file
    # its own second, or a test can run on the code of the previous mutation.
    stamp = int(time.time())

    def write(path, content):
        nonlocal stamp
        stamp += 2
        path.write_bytes(content)
        os.utime(path, (stamp, stamp))

    counts = {}
    for index, (name, path, place, original, mutated, command) in enumerate(mutations, 1):
        usual, left = durations[command], deadline - time.monotonic()
        limit = 3 * usual + 10
        result, output = "NOT RUN", ""
        if left > 1.5 * usual + 1:
            log = logs / f"{index}.log"
            try:
                write(path, mutated)
                code, _ = run(command, min(limit, left), log)
            finally:
                write(path, original)
            if code == 0:
                result = "SURVIVED"
            elif code is not None:
                result, output = f"FAILED (exit {code})", tail(log, 12, 1200)
            elif left >= limit:
                result, output = "TIMEOUT", tail(log, 5, 500)
        key = result.split(" (")[0]
        counts[key] = counts.get(key, 0) + 1
        print(f"\n[{name}] {result} {place}", flush=True)
        if output:
            print("    " + output.replace("\n", "\n    "), flush=True)

    print("\ntotal: " + ", ".join(f"{count} {key}" for key, count in counts.items()))
    print(f"full output of each run, by position in the plan: {logs}")


if __name__ == "__main__":
    main()
