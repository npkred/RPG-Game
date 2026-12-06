#!/usr/bin/env bash
# =============================================================================
# Shared helpers for the shell test suites in this folder.
# Every test_*.sh starts with:   . "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
# This file is not a test itself. Run all suites with:
#
#     bash tools/tests/shell/run_all.sh
#
# What the suites test: the project's helper scripts (.githooks/pre-commit,
# tools/check_all.sh, tools/setup_dev.sh, tools/godot_check.sh,
# tools/godot_check_selftest.sh, tools/godot_tests.sh and the scripts inside
# .github/workflows/ci.yml).
#
# How: every script under test runs in a throwaway folder below $WORK with a
# PATH that holds only
#   - stand-ins ("fakes") for Python, gdformat, gdlint and Godot, which print
#     what a test tells them to print, and
#   - links to the basic programs of this computer (git, awk, sed, ...).
# So the tests need no Python, no gdtoolkit, no Godot and no internet, never
# touch the real project, and give the same result on every computer.
#
# Written for bash 3.2 (the bash of macOS): no associative arrays, no mapfile,
# no expansion of empty arrays.
# =============================================================================
# The variables set here are used by the suites that read this file.
# shellcheck disable=SC2034

set -u

SUITE="$(basename "$0")"
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$TESTS_DIR/../../.." && pwd)"

# Nothing from the caller's surroundings may steer the scripts under test:
# no GitHub mode, no Godot settings, and no git variables (they are set while
# git runs a hook or a rebase and would point git at the real project).
unset GITHUB_ACTIONS GITHUB_OUTPUT CI GODOT GODOT_CHECK_LOG_DIR GODOT_CHECK_TIMEOUT GODOT_CHECK_FRAMES
unset GODOT_CHECK_STRICT GODOT_CHECK_EXPORT_PRESET GODOT_VERSION XDG_CONFIG_HOME
unset GODOT_TESTS_LOG_DIR GODOT_TESTS_TIMEOUT
for name in $(env | sed -n 's/^\(GIT_[A-Za-z0-9_]*\)=.*/\1/p'); do
    unset "$name"
done
unset name
# The user's own git settings (signing, hook folders, ...) must not matter.
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_NOSYSTEM=1
# Plain English messages and plain byte order from every program.
export LC_ALL=C

if ! WORK="$(mktemp -d "${TMPDIR:-/tmp}/shell_tests.XXXXXX")"; then
    echo "$SUITE: cannot create a temporary folder" >&2
    exit 2
fi
# The real path (on macOS /tmp is a link), so that folder names can be compared.
WORK="$(cd "$WORK" && pwd -P)"
trap 'rm -rf "$WORK"' EXIT

# Temporary files of the scripts under test and git's "home" stay inside $WORK.
export TMPDIR="$WORK/tmp"
export HOME="$WORK/home"
mkdir -p "$TMPDIR" "$HOME"

PASSED=0
FAILED=0
RC=0
OUT="$WORK/output.txt"
: >"$OUT"

# ---------------------------------------------------------------------------
# Results
# ---------------------------------------------------------------------------

pass() {
    PASSED=$((PASSED + 1))
    echo "ok    $1"
}

# fail <name> [<reason>]: also shows the output of the last command under test.
fail() {
    FAILED=$((FAILED + 1))
    echo "FAIL  $1"
    if [ -n "${2:-}" ]; then
        echo "      $2"
    fi
    if [ -s "$OUT" ]; then
        echo "      ---- output of the command under test (first 60 lines) ----"
        head -n 60 "$OUT" | sed 's/^/      | /'
        echo "      ---- end of output ----"
    fi
}

# run <command...>: runs the command under test; its output (both streams)
# goes to $OUT and its exit code to $RC.
run() {
    RC=0
    "$@" >"$OUT" 2>&1 || RC=$?
}

# run_in <folder> <command...>: the same, started inside that folder.
run_in() {
    local folder="$1"
    shift
    RC=0
    (cd "$folder" && "$@") >"$OUT" 2>&1 || RC=$?
}

# has <file> <pattern>: true when a line of the file matches the pattern
# (extended regular expression).
has() {
    grep -Eq -- "$2" "$1"
}

# pattern_problems <file> [<pattern> | !<pattern>]...
# Prints what is wrong: every pattern must match a line of the file, every
# pattern after a "!" must match no line. Prints nothing when all is well.
pattern_problems() {
    local file="$1" pattern
    shift
    for pattern in "$@"; do
        case "$pattern" in
            '!'*)
                if has "$file" "${pattern#!}"; then
                    printf ' must not appear: %s;' "${pattern#!}"
                fi
                ;;
            *)
                if ! has "$file" "$pattern"; then
                    printf ' missing: %s;' "$pattern"
                fi
                ;;
        esac
    done
}

# expect <name> <exit code> [<pattern> | !<pattern>]...
# Judges the last run: $RC must be the exit code, the patterns must hold for
# $OUT (see pattern_problems), and the output must be plain ASCII (the tools
# promise that).
expect() {
    local name="$1" want="$2" problems=""
    shift 2
    if [ "$RC" -ne "$want" ]; then
        problems=" exit code $RC instead of $want;"
    fi
    problems="$problems$(pattern_problems "$OUT" "$@")"
    if grep -q '[^[:print:][:space:]]' "$OUT"; then
        problems="$problems the output is not plain ASCII;"
    fi
    if [ -z "$problems" ]; then
        pass "$name"
    else
        fail "$name" "${problems# }"
    fi
}

# expect_file <name> <file> [<pattern> | !<pattern>]...
# The same for any other file, for example the list of calls a stand-in got.
expect_file() {
    local name="$1" file="$2" problems
    shift 2
    if [ ! -f "$file" ]; then
        : >"$file"
    fi
    problems="$(pattern_problems "$file" "$@")"
    if [ -z "$problems" ]; then
        pass "$name"
    else
        fail "$name" "in $(basename "$file"):$problems"
    fi
}

# check <name> <command...>: passes when the command succeeds.
check() {
    local name="$1"
    shift
    if "$@" >/dev/null 2>&1; then
        pass "$name"
    else
        fail "$name" "not true: $*"
    fi
}

# not <command...>: turns the result of the command around (for "check").
not() {
    ! "$@"
}

# skip <name> <reason>: a check that cannot be made on this computer. It is
# shown, but counts neither as passed nor as failed.
skip() {
    echo "skip  $1 ($2)"
}

# is_empty_dir <folder>: true when the folder exists and holds nothing.
is_empty_dir() {
    [ -d "$1" ] && [ -z "$(ls -A "$1")" ]
}

# finish: prints the totals; its result is the result of the suite.
finish() {
    echo ""
    echo "$SUITE: $PASSED passed, $FAILED failed"
    [ "$FAILED" -eq 0 ]
}

# ---------------------------------------------------------------------------
# The sandbox PATH
# ---------------------------------------------------------------------------

BASIC_TOOLS="sh bash env true false cat cp mv rm mkdir rmdir ln ls chmod touch dirname basename mktemp sed awk grep head tail tr sort uniq wc cut find xargs sleep uname date tee diff cmp git timeout"

# make_sandbox [<extra tool>...]
# Builds the folders for the sandbox PATH and sets SANDBOX_PATH:
#   $FAKE_BIN   empty; a suite puts its stand-ins here (first on the PATH)
#   $BIN        links to the basic tools, each the first one on this PATH
#   $BIN_NEXT   links to the last one on this PATH where that is another file.
#               Some computers put a wrapper first on PATH that hands on to the
#               next program of the same name (a safety wrapper around "rm",
#               for example); this keeps such a wrapper working.
# Python, gdformat, gdlint and Godot are deliberately not linked: a suite that
# wants one puts a stand-in into $FAKE_BIN. "awk" follows the caller's PATH, so
# the suites can be run with another awk by putting it first on the PATH.
make_sandbox() {
    local tool first last
    FAKE_BIN="$WORK/fake_bin"
    BIN="$WORK/bin"
    BIN_NEXT="$WORK/bin_next"
    mkdir -p "$FAKE_BIN" "$BIN" "$BIN_NEXT"
    for tool in $BASIC_TOOLS ${1+"$@"}; do
        first="$(type -P "$tool" 2>/dev/null)"
        if [ -z "$first" ]; then
            continue
        fi
        last="$(type -a -P "$tool" 2>/dev/null | tail -n 1)"
        case "$first" in
            /*) ;;
            *) first="$PWD/$first" ;;
        esac
        case "$last" in
            /*) ;;
            *) last="$PWD/$last" ;;
        esac
        ln -s "$first" "$BIN/$tool"
        if [ "$last" != "$first" ]; then
            ln -s "$last" "$BIN_NEXT/$tool"
        fi
    done
    SANDBOX_PATH="$FAKE_BIN:$BIN:$BIN_NEXT"
}

# install_fake <fake file in this folder> <name> [<folder>]
# Copies a stand-in program into a folder (default: $FAKE_BIN) under the name
# the script under test looks for, for example:  install_fake fake_python.sh python3
install_fake() {
    local target="${3:-$FAKE_BIN}/$2"
    mkdir -p "$(dirname "$target")"
    cp "$TESTS_DIR/$1" "$target"
    chmod +x "$target"
}

# install_fake_uname: "uname" answers "Linux" on every computer, or whatever a
# test puts into FAKE_UNAME (for example MINGW64_NT-10.0 = Git Bash on Windows).
install_fake_uname() {
    cat >"$FAKE_BIN/uname" <<'EOF'
#!/bin/sh
echo "${FAKE_UNAME:-Linux}"
EOF
    chmod +x "$FAKE_BIN/uname"
}

# ---------------------------------------------------------------------------
# Telling fake_python.sh what to do (see the top of that file)
# ---------------------------------------------------------------------------

# fake_python_reset: forget everything. Every stand-in then works, has
# gdtoolkit and finds nothing wrong. Also empties the list of calls,
# $PYTHON_CALLS, which has one line per call of a stand-in, like
#     python3 validator: [tools/validate_project.py] [--quiet]
fake_python_reset() {
    FAKE_PYTHON_DIR="$WORK/fake_python"
    export FAKE_PYTHON_DIR
    rm -rf "$FAKE_PYTHON_DIR"
    mkdir -p "$FAKE_PYTHON_DIR"
    PYTHON_CALLS="$FAKE_PYTHON_DIR/calls.log"
    : >"$PYTHON_CALLS"
}

# fake_python <name> <action> <exit code>
# The stand-in called <name> ends <action> with that exit code, for example:
#     fake_python python3 validator 1
fake_python() {
    printf '%s\n' "$3" >"$FAKE_PYTHON_DIR/$1.$2.rc"
}

# fake_python_prints <name> <action> <<'EOF' ... EOF
# The stand-in prints the text of the here-document (it must be given) for
# that action instead of its usual text.
fake_python_prints() {
    cat >"$FAKE_PYTHON_DIR/$1.$2.out"
}

# fake_python_complains <name> <action> <<'EOF' ... EOF
# The same for an error message (printed on the error stream).
fake_python_complains() {
    cat >"$FAKE_PYTHON_DIR/$1.$2.err"
}
