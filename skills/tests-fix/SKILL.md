---
name: tests-fix
description: Fix tests from a tests-audit report. Removes useless tests, adds tests for the bugs found. Use only when asked to fix tests.
license: Apache-2.0
---

# Tests fix

Apply the report of the `tests-audit` skill. If you have none, run `tests-audit` first.

Use the scripts of the `tests-audit` skill, `run_tests.py` and `mutate.py`, as that skill explains.

**You change test files only.** If a test needs a production change, do not write it: report it.

## Step 1: act on each classified test

- **Tautology**, **Phantom**: delete.
- **Mock**: replace with a test on the real behaviour.
- **Guard**: keep as is. Do not rewrite or reformat it.

Rules:

- Delete what the deleted test leaves unused: helpers, fixtures, imports. Delete a test file that ends up
  empty.
- A replacement for a **Mock** test calls the real code. Keep a fake only for a real boundary (network,
  clock, database, filesystem), and assert on the result or the state the real code produces.
- Follow the conventions of the test file you are in: framework, naming, layout, helpers. Do not add a
  dependency.

## Step 2: catch each surviving bug

For each surviving bug of the report, write the **smallest** test that catches it: one behaviour, one reason
to fail. If it is smaller, extend an existing parametrised test.

Then prove every new or replaced test:

1. Run them all together on the untouched code with `run_tests.py`. They must pass.
2. Write one plan for `mutate.py`. Add each surviving bug exactly as recorded, with the command of its new test.
   For each replaced **Mock** test, add a small bug in the behaviour it checks.
3. Run the plan. Each result must be `FAILED`, on an assertion.

A test that does not fail with the bug planted is not done. Fix it, or remove it and report the bug as still
uncaught.

If a new test fails on the untouched code, it may show a real bug. Do not change the test to make it pass.
Remove it and report the suspected bug with the evidence.

## Before you finish

1. Run the project's whole test suite with `run_tests.py`. Nothing that passed before may fail now.
2. Run `git status --porcelain`. Every path you changed must be a test file or fixture. Restore any
   production file with `git restore -- <file>` and check again. Ignore untracked files that the tests create.

## Report

Return this, and nothing else:

1. **Deleted**: each deleted test, with its class.
2. **Replaced**: each mock test replaced, with the behaviour the new test checks.
3. **Added**: each new test, with the bug it catches.
4. **Still uncaught**: surviving bugs with no test, and why.
5. **Suspected real bugs**: tests that failed on the untouched code, with the evidence.
6. **Counts**: tests deleted, tests replaced, tests added, bugs that survived before, bugs that survive now.
