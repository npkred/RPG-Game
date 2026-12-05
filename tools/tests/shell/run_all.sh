#!/usr/bin/env bash
# =============================================================================
# Runs every shell test suite in this folder  -  tools/tests/shell/run_all.sh
#
# The suites (test_*.sh) test the project's helper scripts: the git hook,
# tools/setup_dev.sh, tools/check_all.sh, tools/godot_check.sh with its
# self-test, and the scripts inside .github/workflows/ci.yml. They say nothing
# about the game. They use stand-ins for Python, gdformat, gdlint and Godot, so
# nothing has to be installed and nothing is downloaded (see lib.sh).
#
#     bash tools/tests/shell/run_all.sh        all suites, about 20 seconds
#     bash tools/tests/shell/test_check_all.sh one suite, every check listed
#
# Prints one line per suite and a final "RESULT: PASS" or "RESULT: FAIL" line.
# For a suite that failed, its failed checks are printed in full.
# Exit code: 0 = every suite passed, 1 = at least one failed.
#
# tools/check_all.sh (step 1) and GitHub run this file. Made for Linux and
# macOS (bash 3.2 or newer); it is not meant for Windows.
# =============================================================================
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ "$#" -gt 0 ]; then
    echo "run_all.sh: this script takes no options (got \"$1\")" >&2
    exit 2
fi
if ! OUTPUT="$(mktemp "${TMPDIR:-/tmp}/shell_tests_output.XXXXXX")"; then
    echo "run_all.sh: cannot create a temporary file" >&2
    exit 2
fi
trap 'rm -f "$OUTPUT"' EXIT

suites=0
suites_failed=0
checks=0

for suite in "$HERE"/test_*.sh; do
    name="$(basename "$suite")"
    suites=$((suites + 1))
    status=0
    bash "$suite" >"$OUTPUT" 2>&1 || status=$?
    # The last line of a suite: "<name>: 12 passed, 0 failed"
    passed="$(sed -n 's/^.*: \([0-9][0-9]*\) passed, [0-9][0-9]* failed$/\1/p' "$OUTPUT" | tail -n 1)"
    failed="$(sed -n 's/^.*: [0-9][0-9]* passed, \([0-9][0-9]*\) failed$/\1/p' "$OUTPUT" | tail -n 1)"
    if [ "$status" -eq 0 ] && [ -n "$passed" ] && [ "${failed:-1}" -eq 0 ]; then
        checks=$((checks + passed))
        echo "PASS  $name - $passed checks"
    else
        suites_failed=$((suites_failed + 1))
        if [ -n "$passed" ] && [ "${failed:-0}" -gt 0 ]; then
            echo "FAIL  $name - $failed of $((passed + failed)) checks failed:"
        else
            echo "FAIL  $name - the suite did not run to its end (exit code $status):"
        fi
        # Everything except the lines of the checks that passed.
        grep -v '^ok    ' "$OUTPUT" | sed 's/^/      /'
    fi
done

echo ""
if [ "$suites_failed" -gt 0 ]; then
    echo "RESULT: FAIL - $suites_failed of $suites suites failed. The scripts in tools/ or .githooks/ and their"
    echo "        tests no longer agree (this is about the check tools, not about the game)."
    exit 1
fi
echo "RESULT: PASS - $suites suites, $checks checks."
exit 0
