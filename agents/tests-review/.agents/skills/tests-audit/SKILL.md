---
name: tests-audit
description: Audit existing tests. Finds useless tests, and plants bugs to find those the tests miss. Use to review test quality. Report only.
license: Apache-2.0
---

# Tests audit

Audit the tests in scope. Fix nothing: the output is a report.

## Before you start

1. Find how the project runs its tests: CI workflows, `Makefile`, `Taskfile`, package manifests, README.
   Use the project's own command. Learn how to run a single test file and a single test.
2. Run the tests in scope once. Tests that already fail are **out of scope**: report them and do
   not change them.
3. Run `git diff --quiet HEAD`. If tracked files differ from the last commit, stop and report it. Do this
   after the test run. Ignore untracked files that the tests create.

## Mutating code

Do each mutation in **one shell command**: apply it, print `git diff -- <file>`, run the tests, then
`git restore -- <file>`, which must run even when the tests fail. If the diff is empty, the mutation was not
applied and the run proves nothing.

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
  (return a zero value, or nothing). Run all its tests in scope together, and do not stop at the first
  failure. A test that passes is **Phantom**. A test that fails on an assertion is **Guard**.
- A test that fails only because the mutated code does not compile or import proves nothing. Use another
  mutation.
- If you cannot decide, keep it as **Guard** and say why in the report. When in doubt, never mark a test as useless.

## Step 2: plant bugs

For each function covered by a test in scope, plant **one small bug at a time** and run the tests that cover
it. Use realistic mistakes:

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
