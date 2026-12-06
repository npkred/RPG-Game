#!/usr/bin/env bash
# =============================================================================
# Game tests  -  tools/godot_tests.sh
#
# Starts the game without a window and lets tests/run_tests.tscn play it:
# walking, chests, the sword, the bow, room exits, thorns and goo, the cave,
# the boss, game over and pause. It also checks that every exit of every room
# leads to a real room and entry point.
#
#     tools/godot_tests.sh
#     GODOT="/path/to/Godot_v4.7.2-stable_linux.x86_64" tools/godot_tests.sh
#
# Prints one PASS / FAIL line per test and a final "RESULT:" line.
# Exit code: 0 = every test passed, 1 = a test failed or the game printed an
# engine error, 2 = Godot was not found or could not run.
#
# GitHub runs this after every push. tools/check_all.sh runs it in step 5
# when Godot is installed. To add a test, see the top of tests/run_tests.gd.
# =============================================================================
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ORIGINAL_DIR="$(pwd)"
TEST_SCENE="res://tests/run_tests.tscn"
TEST_FILE="tests/run_tests.tscn"
TIMEOUT_SECS="${GODOT_TESTS_TIMEOUT:-600}"
# Engine lines that mean something went wrong while the game ran.
ERROR_LINES='^(SCRIPT ERROR|ERROR|USER ERROR|SHADER ERROR): '
# Printed by some Godot builds when they close; it does not mean anything broke.
HARMLESS='^ERROR: [0-9]+ resources still in use at exit'
MAX_LINES_SHOWN=40

GODOT_BIN=""
LOG_DIR=""
LOG_DIR_IS_TEMP=0
RUN_STATUS=0

usage() {
    cat <<'EOF'
Usage: tools/godot_tests.sh

Starts the game without a window and runs the game tests in
tests/run_tests.tscn (they play the game and check that it works).

Exit code: 0 = every test passed, 1 = a test failed, 2 = Godot not found.

Optional environment variables:
  GODOT                 Godot program to use (default: "godot", then "godot4")
  GODOT_TESTS_LOG_DIR   folder for the log files (default: a new temp folder)
  GODOT_TESTS_TIMEOUT   seconds one Godot call may take (default: 600)
EOF
}

is_positive_integer() {
    case "$1" in
        '' | *[!0-9]* | 0*) return 1 ;;
        *) return 0 ;;
    esac
}

cannot_run() {
    {
        echo "godot_tests: CANNOT RUN - $1"
        echo ""
        echo "  The game tests need the Godot program."
        echo "  Put Godot on your PATH under the name \"godot\" (or \"godot4\"), or tell"
        echo "  this script where it is, for example:"
        echo "      GODOT=\"/path/to/Godot_v4.7.2-stable_linux.x86_64\" tools/godot_tests.sh"
        echo "  (On GitHub these tests run automatically, so it is fine to skip them here.)"
    } >&2
}

find_godot() {
    local candidate
    if [ -n "${GODOT:-}" ]; then
        candidate="$GODOT"
        case "$candidate" in
            /* | [A-Za-z]:*) ;;
            */*) candidate="$ORIGINAL_DIR/$candidate" ;;
        esac
        if command -v "$candidate" >/dev/null 2>&1; then
            GODOT_BIN="$candidate"
            return 0
        fi
        cannot_run "GODOT is set to \"$GODOT\", but there is no such program."
        return 1
    fi
    for candidate in godot godot4; do
        if command -v "$candidate" >/dev/null 2>&1; then
            GODOT_BIN="$candidate"
            return 0
        fi
    done
    cannot_run "Godot was not found on this computer."
    return 1
}

# run_godot <log file> <arguments...>: runs Godot with a time limit (when this
# computer has GNU "timeout"); sets RUN_STATUS (124 = time limit reached).
run_godot() {
    local log="$1"
    shift
    RUN_STATUS=0
    if command -v timeout >/dev/null 2>&1 && timeout 5 true >/dev/null 2>&1 </dev/null; then
        timeout "$TIMEOUT_SECS" "$GODOT_BIN" "$@" >"$log" 2>&1 </dev/null || RUN_STATUS=$?
    else
        "$GODOT_BIN" "$@" >"$log" 2>&1 </dev/null || RUN_STATUS=$?
    fi
}

# clean <log file>: the log without carriage returns and colour codes.
clean() {
    local esc
    esc="$(printf '\033')"
    sed -e 's/\r$//' -e "s/${esc}\[[0-9;]*m//g" "$1"
}

# error_lines <clean log>: engine error lines (plus their "at:" line).
error_lines() {
    awk -v errors="$ERROR_LINES" -v harmless="$HARMLESS" '
        $0 ~ errors && $0 !~ harmless { print; keep = 1; next }
        keep && /^ +at: / { print; keep = 0; next }
        { keep = 0 }
    ' "$1"
}

finish_fail() {
    echo ""
    echo "RESULT: FAIL - $1"
    echo "  Logs: $LOG_DIR"
    return 1
}

main() {
    local arg clean_log summary errors failed

    for arg in "$@"; do
        case "$arg" in
            -h | --help)
                usage
                return 0
                ;;
            *)
                echo "godot_tests: unknown option \"$arg\"" >&2
                usage >&2
                return 2
                ;;
        esac
    done
    if ! is_positive_integer "$TIMEOUT_SECS"; then
        echo "godot_tests: GODOT_TESTS_TIMEOUT must be a whole number of seconds, not \"$TIMEOUT_SECS\"." >&2
        return 2
    fi
    if ! cd "$ROOT" || [ ! -f project.godot ] || [ ! -f "$TEST_FILE" ]; then
        echo "godot_tests: CANNOT RUN - project.godot or $TEST_FILE is missing in \"$ROOT\"." >&2
        return 2
    fi
    find_godot || return 2

    if [ -n "${GODOT_TESTS_LOG_DIR:-}" ]; then
        LOG_DIR="$GODOT_TESTS_LOG_DIR"
        case "$LOG_DIR" in
            /* | [A-Za-z]:*) ;;
            *) LOG_DIR="$ORIGINAL_DIR/$LOG_DIR" ;;
        esac
        if ! mkdir -p "$LOG_DIR"; then
            echo "godot_tests: cannot create the log folder \"$LOG_DIR\"." >&2
            return 2
        fi
    else
        if ! LOG_DIR="$(mktemp -d "${TMPDIR:-/tmp}/godot-tests.XXXXXX")"; then
            echo "godot_tests: cannot create a temporary folder for the logs." >&2
            return 2
        fi
        LOG_DIR_IS_TEMP=1
    fi
    clean_log="$LOG_DIR/tests_clean.log"

    echo "Game tests (tools/godot_tests.sh)"
    echo "  Godot program : $GODOT_BIN"
    echo ""

    # 1. Import first: a fresh copy of the project has no converted pictures.
    run_godot "$LOG_DIR/tests_import.log" --headless --path . --import
    if [ "$RUN_STATUS" -eq 126 ] || [ "$RUN_STATUS" -eq 127 ]; then
        cannot_run "\"$GODOT_BIN\" could not be started (exit code $RUN_STATUS)."
        return 2
    fi
    if [ "$RUN_STATUS" -eq 124 ]; then
        finish_fail "importing the project took longer than ${TIMEOUT_SECS} seconds."
        return 1
    fi

    # 2. The tests. --fixed-fps 60: every frame lasts exactly 1/60 second, so the
    # results do not depend on how fast the computer is.
    run_godot "$LOG_DIR/tests_run.log" --headless --path . --fixed-fps 60 "$TEST_SCENE"
    clean "$LOG_DIR/tests_run.log" >"$clean_log"
    grep -E '^  (PASS|FAIL)  |^        - ' "$clean_log"
    summary="$(grep -E '^GAME TESTS: [0-9]+ passed, [0-9]+ failed$' "$clean_log" | tail -n 1)"
    errors="$(error_lines "$clean_log")"

    if [ "$RUN_STATUS" -eq 124 ]; then
        echo ""
        echo "Last lines Godot printed:"
        tail -n "$MAX_LINES_SHOWN" "$clean_log" | sed 's/^/    | /'
        finish_fail "the tests did not finish within ${TIMEOUT_SECS} seconds (a test waits forever?)."
        return 1
    fi
    if [ -z "$summary" ]; then
        echo ""
        echo "Last lines Godot printed:"
        tail -n "$MAX_LINES_SHOWN" "$clean_log" | sed 's/^/    | /'
        finish_fail "the test scene stopped before its end (exit code $RUN_STATUS). The lines above say why."
        return 1
    fi
    if [ -n "$errors" ]; then
        echo ""
        echo "The game printed engine errors while the tests ran:"
        printf '%s\n' "$errors" | head -n "$MAX_LINES_SHOWN" | sed 's/^/    | /'
    fi
    failed="$(printf '%s\n' "$summary" | sed 's/^GAME TESTS: [0-9]* passed, \([0-9]*\) failed$/\1/')"
    if [ "$failed" != "0" ]; then
        finish_fail "${summary#GAME TESTS: }. Each FAIL line above says what did not work."
        return 1
    fi
    if [ -n "$errors" ]; then
        finish_fail "every test passed, but the game printed engine errors (listed above)."
        return 1
    fi
    if [ "$RUN_STATUS" -ne 0 ]; then
        finish_fail "every test passed, but Godot ended with exit code $RUN_STATUS."
        return 1
    fi
    if [ "$LOG_DIR_IS_TEMP" -eq 1 ]; then
        rm -rf "$LOG_DIR"
    fi
    echo ""
    echo "RESULT: PASS - ${summary#GAME TESTS: }."
    return 0
}

main "$@"
