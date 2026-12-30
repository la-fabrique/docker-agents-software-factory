#!/usr/bin/env python3
"""Run a test command and print a short result. The full output goes to a log file inside the .git folder.

    run_tests.py [--timeout SECONDS] '<command>'

Exits with 0 when the tests pass, 1 when they fail or time out.
"""

import argparse
import os
import signal
import subprocess
import sys
import time
from pathlib import Path


def git(*args):
    result = subprocess.run(["git", *args], capture_output=True, text=True)
    if result.returncode:
        sys.exit(f"ERROR: git {' '.join(args)}: {result.stderr.strip()}")
    return result.stdout.strip()


def log_folder():
    folder = Path(git("rev-parse", "--absolute-git-dir")) / "tests-audit-logs"
    folder.mkdir(exist_ok=True)
    return folder


def run(command, timeout, log):
    """Run a shell command. Return its exit code (None after a timeout) and its duration."""
    start = time.monotonic()
    with open(log, "wb") as output:
        process = subprocess.Popen(
            ["bash", "-c", command],
            stdin=subprocess.DEVNULL,
            stdout=output,
            stderr=subprocess.STDOUT,
            start_new_session=True,
        )
        try:
            code = process.wait(timeout)
        except subprocess.TimeoutExpired:
            code = None
        finally:
            if process.poll() is None:  # timeout, or this script is being stopped
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()
    return code, time.monotonic() - start


def tail(log, lines, size):
    """Return the end of a log."""
    text = Path(log).read_bytes()[-size:].decode("utf-8", "replace")
    return "\n".join(text.strip().splitlines()[-lines:])


def exit_on_sigterm():
    """Turn SIGTERM into an exception, so that `finally` blocks run."""
    signal.signal(signal.SIGTERM, lambda *_: sys.exit("ERROR: stopped"))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--timeout", type=float, default=540)
    parser.add_argument("command")
    args = parser.parse_args()
    exit_on_sigterm()
    log = log_folder() / f"run-{time.time_ns()}.log"
    code, seconds = run(args.command, args.timeout, log)
    result = "TIMEOUT" if code is None else "PASSED" if code == 0 else f"FAILED (exit {code})"
    print(f"{result} in {seconds:.1f} s, full output: {log}")
    print(tail(log, 10, 1500) if code == 0 else tail(log, 60, 6000))
    sys.exit(code != 0)


if __name__ == "__main__":
    main()
