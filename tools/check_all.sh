#!/usr/bin/env bash
# =============================================================================
# Full project check  -  tools/check_all.sh [--require-all]
#
# Runs every check that this computer is able to run, in this order, and prints
# one PASS / FAIL / SKIPPED line per step plus a final verdict:
#
#   1. Tool self-tests     python3 -m unittest discover -s tools/tests -p "test_*.py"
#                          bash tools/tests/shell/run_all.sh
#                          (the check tools test themselves; says nothing about
#                          the game. The second line is left out on Windows.)
#   2. Folder layout       python3 tools/scaffold.py --check
#   3. Project validator   python3 tools/validate_project.py
#   4. GDScript style      gdformat --check  and  gdlint   over src/ and tests/
#                          (tidiness only: untidy scripts cannot break the game)
#   5. Godot engine        tools/godot_check.sh   (import, load, run, export)
#
# A step is SKIPPED when the program it needs is not installed (Python,
# gdtoolkit, Godot) or when there is nothing to check (no .gd files yet).
# When not a single step could run, the verdict is "NOT CHECKED", not "PASS".
#
#   --require-all   a step skipped because a program is missing counts as a
#                   failure (for a computer that has everything installed and
#                   where no check may be left out silently). "Nothing to
#                   check yet" never fails.
#
# GitHub does not start this script: .github/workflows/ci.yml runs the same
# steps one by one, so that each gets its own line on the GitHub page.
#
# Exit code: 0 = no step failed, 1 = at least one step failed or nothing could
# be checked at all, 2 = bad option.
# Works from any folder: it changes to the project folder by itself.
# =============================================================================

# No "set -e" on purpose: one failing step must not stop the others.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

REQUIRE_ALL=0
STEP_COUNT=5
PASSED=0
FAILED=0
SKIPPED=0
MISSING=0
SUMMARY=""
STEP_OUTPUT=""
PYTHON=()
GDFORMAT=()
GDLINT=()
GDFORMAT_NAME="gdformat"

usage() {
    cat <<'EOF'
Usage: tools/check_all.sh [--require-all]

Runs all project checks that this computer can run and prints one
PASS / FAIL / SKIPPED line per step plus a final verdict.

  --require-all   a step skipped because a program is missing counts as a
                  failure
  -h, --help      show this help

Exit code: 0 = no step failed, 1 = at least one step failed or nothing could
be checked at all, 2 = bad option.
EOF
}

# ---------------------------------------------------------------------------
# Result bookkeeping
# ---------------------------------------------------------------------------

record() {
    # record <PASS|FAIL|SKIPPED|NOTHING> <step number> <title> [<reason>]
    #   SKIPPED = a needed program is missing (a failure with --require-all)
    #   NOTHING = nothing to check yet; shown as SKIPPED, never a failure
    local state="$1" number="$2" title="$3" reason="${4:-}" line
    case "$state" in
        PASS) PASSED=$((PASSED + 1)) ;;
        FAIL) FAILED=$((FAILED + 1)) ;;
        SKIPPED)
            SKIPPED=$((SKIPPED + 1))
            if [ "$REQUIRE_ALL" -eq 1 ]; then
                MISSING=$((MISSING + 1))
                reason="$reason (counted as a failure because of --require-all)"
            fi
            ;;
        NOTHING)
            SKIPPED=$((SKIPPED + 1))
            state="SKIPPED"
            ;;
    esac
    line="$(printf '%-8s %s. %s' "$state" "$number" "$title")"
    if [ -n "$reason" ]; then
        line="$line - $reason"
    fi
    echo "  => $line"
    SUMMARY="${SUMMARY}  ${line}
"
}

step_title() {
    printf '\n[%s/%s] %s\n' "$1" "$STEP_COUNT" "$2"
}

show_output() {
    # Prints the captured output of a step, indented.
    if [ -s "$STEP_OUTPUT" ]; then
        sed 's/^/      /' "$STEP_OUTPUT"
    fi
}

on_windows() {
    # True in Git Bash, MSYS2 and Cygwin.
    case "$(uname -s 2>/dev/null)" in
        MINGW* | MSYS* | CYGWIN*) return 0 ;;
    esac
    return 1
}

# ---------------------------------------------------------------------------
# Finding the programs
# ---------------------------------------------------------------------------

python_works() {
    # True when the command starts a Python 3.8+ (also rejects the Windows
    # "python3" placeholder that only opens the Microsoft Store).
    "$@" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)' >/dev/null 2>&1
}

find_python() {
    # A private environment made by tools/setup_dev.sh wins, then python3,
    # python, and the Windows launcher "py -3".
    if [ -x ".venv/bin/python" ] && python_works .venv/bin/python; then
        PYTHON=(.venv/bin/python)
    elif [ -x ".venv/Scripts/python.exe" ] && python_works .venv/Scripts/python.exe; then
        PYTHON=(.venv/Scripts/python.exe)
    elif python_works python3; then
        PYTHON=(python3)
    elif python_works python; then
        PYTHON=(python)
    elif python_works py -3; then
        PYTHON=(py -3)
    fi
}

has_gdtoolkit() {
    "$@" -c 'import gdtoolkit.formatter, gdtoolkit.linter' >/dev/null 2>&1
}

find_gdtoolkit() {
    # gdformat / gdlint come from the Python package "gdtoolkit". Prefer the
    # copy that belongs to the Python found above, else the commands on PATH,
    # else any other Python on this computer that has it (on Windows "py -3"
    # and "python" can be two different installations, and the setup may have
    # installed gdtoolkit into the other one).
    local candidate
    if [ "${#PYTHON[@]}" -gt 0 ] && has_gdtoolkit "${PYTHON[@]}"; then
        GDFORMAT=("${PYTHON[@]}" -m gdtoolkit.formatter)
        GDLINT=("${PYTHON[@]}" -m gdtoolkit.linter)
        GDFORMAT_NAME="${GDFORMAT[*]}"
    elif command -v gdformat >/dev/null 2>&1 && command -v gdlint >/dev/null 2>&1; then
        GDFORMAT=(gdformat)
        GDLINT=(gdlint)
    else
        for candidate in "python3" "python" "py -3"; do
            # $candidate is split into words on purpose ("py -3").
            # shellcheck disable=SC2086
            if python_works $candidate && has_gdtoolkit $candidate; then
                # shellcheck disable=SC2206
                GDFORMAT=($candidate -m gdtoolkit.formatter)
                # shellcheck disable=SC2206
                GDLINT=($candidate -m gdtoolkit.linter)
                GDFORMAT_NAME="${GDFORMAT[*]}"
                break
            fi
        done
    fi
    # The short name is nicer in "how to fix" hints when it works on this computer.
    if command -v gdformat >/dev/null 2>&1; then
        GDFORMAT_NAME="gdformat"
    fi
}

godot_is_available() {
    # tools/godot_check.sh uses $GODOT when it is set, else "godot" or "godot4".
    if [ -n "${GODOT:-}" ]; then
        return 0
    fi
    command -v godot >/dev/null 2>&1 || command -v godot4 >/dev/null 2>&1
}

# ---------------------------------------------------------------------------
# The steps
# ---------------------------------------------------------------------------

python_is_missing() {
    # Used by the steps that need Python: prints the hint and returns 0 when
    # no Python was found.
    if [ "${#PYTHON[@]}" -gt 0 ]; then
        return 1
    fi
    echo "      Python 3 was not found. Install it from https://www.python.org/downloads/"
    echo "      (on Windows tick \"Add python.exe to PATH\" in the installer), then run this again."
    return 0
}

# Step 1: the check tools test themselves. Two parts, both must pass:
#   - the Python unit tests of the validator and the scaffold tool
#   - the tests of the shell scripts (git hook, setup, this script, the engine
#     check). They use stand-ins for Python, gdformat and Godot and are written
#     for Linux and macOS, so they are left out on Windows; GitHub runs them.
selftest_step() {
    local number=1 title="Tool self-tests" detail="" shell_detail="" bad=0
    local shell_tests="tools/tests/shell/run_all.sh"
    step_title "$number" "$title"
    if python_is_missing; then
        record SKIPPED "$number" "$title" "Python 3 is not installed"
        return
    fi

    if "${PYTHON[@]}" -m unittest discover -s tools/tests -p "test_*.py" >"$STEP_OUTPUT" 2>&1; then
        # For example "Ran 185 tests".
        detail="$(grep -E '^Ran [0-9]+ tests? ' "$STEP_OUTPUT" | head -n 1 | sed -e 's/ in [0-9.]*s$//')"
    else
        bad=1
        show_output
    fi

    if on_windows; then
        echo "      (The tests of the shell scripts in tools/tests/shell/ are made for Linux and"
        echo "      macOS and were left out on this Windows computer. GitHub runs them.)"
    elif [ ! -f "$shell_tests" ]; then
        bad=1
        echo "      The file $shell_tests is missing."
        echo "      How to fix: restore it from git:   git checkout -- tools/tests/shell"
    elif bash "$shell_tests" >"$STEP_OUTPUT" 2>&1; then
        # "RESULT: PASS - 6 suites, 150 checks." -> "shell tests: 6 suites, 150 checks"
        shell_detail="$(grep -E '^RESULT: PASS - ' "$STEP_OUTPUT" | head -n 1 | sed -e 's/^RESULT: PASS - /shell tests: /' -e 's/\.$//')"
        detail="${detail}${detail:+; }${shell_detail}"
    else
        bad=1
        show_output
    fi

    if [ "$bad" -eq 1 ]; then
        echo "      This means the check tools themselves are broken, not your game. Ask Claude to fix tools/."
        record FAIL "$number" "$title"
    else
        record PASS "$number" "$title" "$detail"
    fi
}

# python_step <number> <title> <hint shown on failure> <python arguments...>
python_step() {
    local number="$1" title="$2" hint="$3" detail=""
    shift 3
    step_title "$number" "$title"
    if python_is_missing; then
        record SKIPPED "$number" "$title" "Python 3 is not installed"
        return
    fi
    if "${PYTHON[@]}" "$@" >"$STEP_OUTPUT" 2>&1; then
        # Show the output of a passing step only when it contains warnings.
        if grep -Eq '^WARNING ' "$STEP_OUTPUT"; then
            show_output
        fi
        # One line of detail, for example "0 errors, 1 warning".
        detail="$(grep -E '^Summary: ' "$STEP_OUTPUT" | head -n 1 | sed -e 's/^Summary: //' -e 's/ - checked.*$//')"
        record PASS "$number" "$title" "$detail"
    else
        show_output
        if [ -n "$hint" ]; then
            echo "      $hint"
        fi
        record FAIL "$number" "$title"
    fi
}

gdscript_step() {
    local number=4 title="GDScript style (gdformat + gdlint)"
    local folders=() folder first_file="" bad=0 syntax_error=0
    # gdformat and gdlint start their message with one of these two texts when
    # they cannot read a script at all (wording of gdtoolkit 4.5.0).
    local cannot_read='^(Unexpected |No terminal matches )'
    step_title "$number" "$title"

    if [ "${#GDFORMAT[@]}" -eq 0 ]; then
        echo "      gdtoolkit (gdformat + gdlint) is not installed."
        echo "      Install it with:  tools/setup_dev.sh   (Windows: tools\\setup_dev.bat)"
        record SKIPPED "$number" "$title" "gdtoolkit is not installed"
        return
    fi
    for folder in src tests; do
        if [ -d "$folder" ]; then
            folders+=("$folder")
        fi
    done
    if [ "${#folders[@]}" -gt 0 ]; then
        first_file="$(find "${folders[@]}" -type f -name '*.gd' -print 2>/dev/null | head -n 1)"
    fi
    if [ -z "$first_file" ]; then
        record NOTHING "$number" "$title" "there are no .gd files in src/ or tests/ yet"
        return
    fi

    if ! "${GDFORMAT[@]}" --check "${folders[@]}" >"$STEP_OUTPUT" 2>&1; then
        bad=1
        if grep -Eq "$cannot_read" "$STEP_OUTPUT"; then
            syntax_error=1
            echo "      gdformat could not read a script: it has a syntax error at the place marked below."
            show_output
            echo "      This is a real error, not untidiness: Godot cannot load a script with a syntax error."
            echo "      How to fix: open that script in the Godot editor (it marks the same line in"
            echo "      red) and correct it. Formatting cannot repair a syntax error."
            if grep -q '^would reformat ' "$STEP_OUTPUT"; then
                echo "      The scripts named in the lines \"would reformat ...\" above are only untidy."
                echo "      How to fix those: run   ${GDFORMAT_NAME} ${folders[*]}   (it rewrites the files for you)."
            fi
        else
            echo "      gdformat: some scripts are not formatted the standard way:"
            show_output
            echo "      This is tidiness only and cannot break the game. A script fresh from the"
            echo "      Godot editor always shows up here."
            echo "      How to fix: run   ${GDFORMAT_NAME} ${folders[*]}   (it rewrites the files for you)."
        fi
    fi
    if [ "$syntax_error" -eq 1 ]; then
        # gdlint cannot read that script either and would print the same error
        # once more.
        echo "      gdlint was left out: it runs again once the syntax error is corrected."
    elif ! "${GDLINT[@]}" "${folders[@]}" >"$STEP_OUTPUT" 2>&1; then
        bad=1
        echo "      gdlint: some scripts break the code style rules:"
        show_output
        echo "      This is tidiness only and cannot break the game."
        echo "      How to fix: each line above names file:line and the rule. Correct the code there."
    fi
    if [ "$bad" -eq 1 ]; then
        record FAIL "$number" "$title"
    else
        record PASS "$number" "$title"
    fi
}

godot_step() {
    local number=5 title="Godot engine (import, load every file, run, export)" status=0
    local tests_status=0
    step_title "$number" "$title"
    if ! godot_is_available; then
        echo "      Godot was not found (no GODOT variable, no \"godot\" or \"godot4\" on PATH)."
        echo "      To run this step here:  GODOT=\"/path/to/godot\" tools/check_all.sh"
        echo "      It always runs on GitHub, so skipping it on your computer is fine."
        record SKIPPED "$number" "$title" "Godot was not found"
        return
    fi
    # Not captured: this step takes a while and prints its own progress.
    bash tools/godot_check.sh 2>&1 | sed 's/^/      /'
    status=${PIPESTATUS[0]}
    if [ "$status" -eq 2 ]; then
        record FAIL "$number" "$title" "Godot could not be started"
        return
    fi
    # Then the game tests: Godot plays the game and checks that it works.
    echo ""
    bash tools/godot_tests.sh 2>&1 | sed 's/^/      /'
    tests_status=${PIPESTATUS[0]}
    if [ "$status" -eq 0 ] && [ "$tests_status" -eq 0 ]; then
        record PASS "$number" "$title"
    elif [ "$status" -eq 0 ]; then
        record FAIL "$number" "$title" "a game test failed"
    else
        record FAIL "$number" "$title"
    fi
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

main() {
    local arg total_bad

    for arg in "$@"; do
        case "$arg" in
            --require-all) REQUIRE_ALL=1 ;;
            -h | --help)
                usage
                return 0
                ;;
            *)
                echo "check_all: unknown option \"$arg\"" >&2
                echo "" >&2
                usage >&2
                return 2
                ;;
        esac
    done

    if ! cd "$ROOT"; then
        echo "check_all: cannot open the project folder \"$ROOT\"." >&2
        return 2
    fi
    if ! STEP_OUTPUT="$(mktemp "${TMPDIR:-/tmp}/check-all.XXXXXX")"; then
        echo "check_all: cannot create a temporary file." >&2
        return 2
    fi
    trap 'rm -f "$STEP_OUTPUT"' EXIT

    find_python
    find_gdtoolkit

    echo "Full project check (tools/check_all.sh)"
    echo "Project folder: $ROOT"

    selftest_step
    python_step 2 "Folder layout (scaffold --check)" "" tools/scaffold.py --check
    python_step 3 "Project validator" "" tools/validate_project.py
    gdscript_step
    godot_step

    echo ""
    echo "----------------------------------------------------------------------"
    echo "Summary"
    printf '%s' "$SUMMARY"
    echo ""
    total_bad=$((FAILED + MISSING))
    if [ "$FAILED" -gt 0 ]; then
        echo "RESULT: FAIL - ${PASSED} passed, ${FAILED} failed, ${SKIPPED} skipped. Scroll up: each failed step says what is wrong and how to fix it."
        return 1
    fi
    if [ "$total_bad" -gt 0 ]; then
        echo "RESULT: FAIL - ${PASSED} passed, 0 failed, but ${MISSING} step(s) could not run and --require-all"
        echo "        was given. Scroll up: each skipped step says which program is missing."
        return 1
    fi
    if [ "$PASSED" -eq 0 ]; then
        echo "RESULT: NOT CHECKED - not a single check could run on this computer, so nothing is"
        echo "        known about the project. Scroll up: each skipped step says which program is"
        echo "        missing (start with Python). GitHub still runs every check after a push."
        return 1
    fi
    if [ "$SKIPPED" -gt 0 ]; then
        echo "RESULT: PASS - ${PASSED} passed, 0 failed, ${SKIPPED} skipped (skipped steps were NOT checked on this computer; GitHub runs them all)."
    else
        echo "RESULT: PASS - all ${PASSED} steps passed."
    fi
    return 0
}

main "$@"
exit $?
