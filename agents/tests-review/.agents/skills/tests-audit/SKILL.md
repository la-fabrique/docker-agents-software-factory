---
name: tests-audit
description: Audit existing tests. Finds useless tests, and plants bugs to find those the tests miss. Use to review test quality. Report only.
license: Apache-2.0
---

# Tests audit

Audit the tests in scope. Fix nothing: the output is a report.

## Scripts

The scripts are in the `scripts` folder next to this file. They need `python3`. Run them from the repository. If
you cannot run them, stop and report it.

- `run_tests.py '<command>'` runs tests. It prints the result, the end of the output and the path of the full
  output.
- `mutate.py <plan.json>` does a list of mutations. For each one, it changes the code, runs the tests and
  restores the code. It prints one result per mutation.

Both stop after 9 minutes. To change it, use `--timeout <seconds>` for `run_tests.py` and `--budget <seconds>` for
`mutate.py`. Give the shell tool a longer timeout than the script.

## Before you start

1. Find how the project runs its tests: CI workflows, `Makefile`, `Taskfile`, package manifests, README.
   Use the project's own command. Learn how to run a single test file and a single test.
2. Run the tests in scope once with `run_tests.py`. Tests that already fail are **out of scope**: report them and do
   not change them.
3. Run `git diff --quiet HEAD`. If tracked files differ from the last commit, stop and report it. Do this
   after the test run. Ignore untracked files that the tests create.

## Mutating code

Do every mutation with `mutate.py`. Never change production code yourself. Write all the mutations you can choose
now in one plan, outside the repository:

```json
{
  "test": "command that runs the tests in scope",
  "mutations": [
    {"id": "1", "file": "src/price.py", "old": "total < limit", "new": "total <= limit"}
  ]
}
```

- `file` is relative to the root of the repository.
- `old` must be in the file exactly once. If it is not, add `"line"`, the line number where `old` starts.
- To run other tests for one mutation, add `"test"` to it. Use the fastest command that runs all the tests that
  cover the function.

Results:

- `SURVIVED`: the tests pass.
- `FAILED`: read the output. Decide if a test failed on an assertion, or if the code does not compile or import.
- `TIMEOUT`: the tests did not end. This proves nothing. Use another mutation.
- `NOT RUN`: no time left. Put these mutations in a new plan.

## Step 1: classify each test

Read each test in scope with the code it covers. Put it in exactly one class:

- **Tautology**: asserts what the code already says. It cannot fail.
- **Mock**: tests a mock, not the real behaviour.
- **Phantom**: still passes when the body of the function it is meant to test is empty.
- **Guard**: really fails when the behaviour breaks.

Rules:

- Use evidence, not the test's name or comments.
- Using a mock does not make a test a **Mock** test. Replacing a real boundary (network, clock, database,
  filesystem) to exercise real logic is fine. It is a **Mock** test when its assertions only check what the
  mock was told to return, or only that it was called.
- **Phantom** and **Guard** are proven by running, not by reading. Empty the body of the covered function
  (return a zero value, or nothing). Use a command that runs all its tests in scope and does not stop at the
  first failure. Put these mutations of all the functions in one plan. A test that passes is **Phantom**. A test that fails on an assertion is **Guard**.
- A test that fails only because the mutated code does not compile or import proves nothing. Use another
  mutation.
- If you cannot decide, keep it as **Guard** and say why in the report. When in doubt, never mark a test as useless.

## Step 2: plant bugs

For each function covered by a test in scope, plant small bugs, **one per mutation**. Put the bugs of all the
functions in one plan. Use realistic mistakes:

- change a comparison (`<` to `<=`, `==` to `!=`) or invert a boolean condition
- move a boundary or an index by one
- swap two arguments, or return the wrong one of two values
- remove a branch, an early return, an error check or a validation
- change a constant, a default value or a unit
- skip a side effect (a write, a call, an event)

Plant one to three bugs per function, one per distinct behaviour. Do not count a bug that does not change
observable behaviour.

If a test fails on an assertion, the bug is **caught**. If every test passes, the bug **survives**.

For each bug that survives, record: file, function, line, original code, mutated code, and one sentence on the
behaviour that no test checks. This record is used to plant the bug again.

If the scope is too large for one run, start with the functions changed most recently and list the ones you
skipped. Never report a function as audited if you did not mutate it.

## Before you finish

- `git diff --quiet HEAD` must succeed: no tracked file differs from the last commit. If one does, run
  `git restore .` and check again.
- Run the tests in scope one last time. The result must match your first run.

## Report

Return this, and nothing else:

1. **Tests**: one line per test with file, test name, class and a one-line reason. For a **Mock** test, add
   the real behaviour it should check instead.
2. **Caught bugs**: one line per bug with file, function and the mutation.
3. **Surviving bugs**: the full record of each one.
4. **Counts**: tests per class, bugs planted, bugs caught, bugs survived.
5. **Not audited**: tests that failed before the audit, functions skipped, and why.
