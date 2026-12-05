#!/usr/bin/env bash
# =============================================================================
# Godot engine check  -  tools/godot_check.sh
#
# Lets the real Godot engine prove that the project opens, that every script,
# scene and resource loads, and that the game starts. Run it from anywhere:
#
#     tools/godot_check.sh
#
# What it does (each Godot call is headless = no window, and has a time limit):
#   1. Import      godot --headless --path . --import
#                  Godot reads every asset, exactly as when the editor opens.
#   2. Load check  godot --headless --path . --script tools/godot_check_runner.gd
#                  Loads every .gd / .tscn / .tres outside addons/ once.
#   3. Smoke run   godot --headless --path . --quit-after <frames>
#                  Starts the main scene and lets it run for a moment.
# After each step the log is searched for script / parse / resource errors.
#
# Exit code:  0 = everything passed
#             1 = at least one step failed (the error lines are printed)
#             2 = could not run at all (no usable Godot program, bad option)
#
# Settings (environment variables, all optional):
#   GODOT                 Godot program to use. Default: "godot", then "godot4",
#                         looked up on PATH.
#   GODOT_CHECK_LOG_DIR   Folder for the log files. Default: a new temp folder.
#   GODOT_CHECK_TIMEOUT   Seconds one Godot call may take. Default: 600.
#   GODOT_CHECK_FRAMES    Frames the smoke run lasts. Default: 120.
#   GODOT_CHECK_STRICT    Set to 1 to make steps 2 and 3 fail on ANY engine
#                         "ERROR:" line, not only on the known script / resource
#                         errors listed below.
#
# -----------------------------------------------------------------------------
# Engine facts this script relies on. All were read from the Godot 4.7.2-stable
# source code; none of them is guessed.
#
# Command line (main/main.cpp):
#   --headless        = "--display-driver headless --audio-driver Dummy".
#   --path <dir>      only changes the working directory to <dir> before the
#                     project is looked up. This script does "cd <project>"
#                     itself and passes "--path ." so that no absolute path is
#                     ever handed to Godot (safe with spaces and in Git Bash).
#   --import          starts the editor, waits for the first file scan + import
#                     to finish, then quits (it sets quit-after to 1 itself).
#                     It builds .godot/ including the global class_name list.
#   --quit-after <n>  quits when the number of processed frames reaches <n>.
#                     Headless frames take about 7 ms, so 120 frames = ~1 second.
#   --script <file>   Main::start() gives <file> straight to ResourceLoader::load.
#                     A relative path is turned into "res://<path>"
#                     (ResourceLoader::_validate_local_path), so
#                     "tools/godot_check_runner.gd" is loaded from the project's
#                     tools/ folder. The ".gdignore" file in tools/ does not get
#                     in the way: only the editor's file scanner, the language
#                     server and find-in-files look at .gdignore, the resource
#                     loader never does.
#   --check-only      NOT used. With "--check-only --script x.gd" Godot compiles
#                     x.gd and returns BEFORE the autoload singletons are
#                     registered as script globals. The compiler then cannot find
#                     the autoload's name and reports "Identifier not found" for
#                     every script that uses an autoload: a false alarm. It also
#                     needs one engine start per file. tools/godot_check_runner.gd
#                     runs after the autoloads are registered and checks all
#                     files in one start, so step 2 uses that instead.
#
# Exit codes of Godot itself:
#   A script with a parse error does NOT make Godot exit with an error: the
#   script is still returned (just not valid) and the run continues, and errors
#   while the game runs do not change the exit code either. That is why the logs
#   are searched. Godot exits with 1 when it cannot start at all (bad --path, no
#   main scene set, main scene cannot be loaded, --script file cannot be loaded).
#   The runner script ends with exit code 1 itself when a file failed.
#
# Log lines (core/io/logger.h): every engine error is printed as
#       <TYPE>: <message>
#          at: <function> (<file>:<line>)
#   with <TYPE> one of  ERROR, WARNING, SCRIPT ERROR, SHADER ERROR.
#   Colour codes are only added when the output is a terminal; they are removed
#   here anyway before searching.
#
# Lines treated as failures in steps 2 and 3 (FATAL_GAME below):
#   SCRIPT ERROR: Parse Error: <msg>          GDScript does not parse
#           at: GDScript::reload (res://x.gd:12)   (modules/gdscript/gdscript.cpp)
#   SCRIPT ERROR: Parse Error: <msg> (Warning treated as error.)
#                                             a GDScript warning that project.godot
#                                             raises to an error, for example
#                                             untyped_declaration
#   SCRIPT ERROR: Compile Error: <msg>        GDScript does not compile
#   SCRIPT ERROR: <anything else>             error while a script was running
#   ERROR: Failed to load script "res://x.gd" with error "Parse error".
#                                             (gdscript_resource_format.cpp)
#   ERROR: Attempt to open script 'res://x.gd' resulted in error '...'.
#   ERROR: Failed loading resource: res://x.tscn.     (core/io/resource_loader.cpp)
#   ERROR: Resource file not found: res://x (expected type: ...)
#   ERROR: No loader found for resource: res://x (expected type: ...)
#   ERROR: res://x.tscn:5 - Parse Error: [ext_resource] referenced non-existent
#          resource at: res://y.png.          a missing dependency of a scene or
#                                             resource (resource_format_text.cpp)
#   ERROR: Parse Error: <msg>. [Resource file res://x.tres:7]
#   ERROR: Cannot open file 'res://x'.        (text / binary resource loaders)
#   ERROR: Unable to open file: res://.godot/imported/x.ctex.
#                                             an asset that was never imported
#   ERROR: Failed loading scene: res://x.tscn.        main scene (main/main.cpp)
#   ERROR: Failed to instantiate an autoload, ...     (main/main.cpp)
#   ERROR: Can't load script: <file>          the --script file itself
#   SHADER ERROR: <msg>
#   GODOT_CHECK_FAIL: <file> - <reason>       printed by godot_check_runner.gd
#
# Lines treated as failures in step 1 (FATAL_IMPORT below):
#   ERROR: Error importing 'res://x.png'.     (editor_file_system.cpp)
#   Script and resource errors in the IMPORT log are deliberately not counted:
#   during the very first import the editor may load scripts before the global
#   class_name list exists and print errors that disappear afterwards. Real
#   script errors are caught reliably by step 2, which runs after the import.
#
# Never counted (harmless noise):
#   WARNING: ...                              all warnings
#   ERROR: <n> resources still in use at exit shutdown bookkeeping (resource.cpp)
#   Any other "ERROR:" line is shown as a note but does not fail the check,
#   unless GODOT_CHECK_STRICT=1 is set (then it fails steps 2 and 3).
# =============================================================================

# No "set -e" on purpose: this script must run all three steps and add up the
# results even when one of them fails. Every command that may fail is checked.
set -uo pipefail

ORIGINAL_DIR="$(pwd)"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

RUNNER_FILE="tools/godot_check_runner.gd"
VERSION_FILE=".godot-version"
DONE_MARKER="GODOT_CHECK_DONE:"

FATAL_GAME='^(SCRIPT ERROR: |SHADER ERROR: |GODOT_CHECK_FAIL: |ERROR: (Failed to load script .|Attempt to open script .|Failed loading resource: |Resource file not found: |No loader found for resource: |Failed loading scene: |Failed to instantiate an autoload|Can.t load script: |Cannot open file .|Unable to open file: |Parse Error: |.+:[0-9]+ - Parse Error: ))'
FATAL_IMPORT='^ERROR: Error importing '
ANY_ERROR='^(ERROR|SCRIPT ERROR|SHADER ERROR|UNKNOWN ERROR): '
HARMLESS='^ERROR: [0-9]+ resources still in use at exit'

MAX_BLOCKS_SHOWN=40
MAX_NOTES_SHOWN=10
MAX_ANNOTATIONS=10

TIMEOUT_SECS="${GODOT_CHECK_TIMEOUT:-600}"
SMOKE_FRAMES="${GODOT_CHECK_FRAMES:-120}"
STRICT="${GODOT_CHECK_STRICT:-0}"
VERSION_TIMEOUT_SECS=60

GODOT_BIN=""
LOG_DIR=""
CLEAN_LOG=""
TIMEOUT_TOOL=""
TIMEOUT_HAS_KILL_OPTION=0
RUN_STATUS=0
RUN_TIMED_OUT=0
RUN_COUNT=0
STEPS_FAILED=0
STEPS_TOTAL=3

usage() {
    cat <<'EOF'
Usage: tools/godot_check.sh

Lets the Godot engine check the project: import all assets, load every
script / scene / resource, and start the main scene for a moment.

Exit code: 0 = passed, 1 = problems found, 2 = Godot not found / cannot run.

Optional environment variables:
  GODOT                 Godot program to use (default: "godot", then "godot4")
  GODOT_CHECK_LOG_DIR   folder for the log files (default: a new temp folder)
  GODOT_CHECK_TIMEOUT   seconds one Godot call may take (default: 600)
  GODOT_CHECK_FRAMES    frames the smoke run lasts (default: 120)
  GODOT_CHECK_STRICT    1 = steps 2 and 3 fail on any engine "ERROR:" line

Example:
  GODOT="/path/to/Godot_v4.7.2-stable_linux.x86_64" tools/godot_check.sh
EOF
}

is_positive_integer() {
    case "$1" in
        '' | *[!0-9]* | 0*) return 1 ;;
        *) return 0 ;;
    esac
}

in_github_actions() {
    [ "${GITHUB_ACTIONS:-}" = "true" ]
}

wanted_version() {
    # Prints the content of .godot-version (for example "4.7.2-stable"), or
    # nothing when the file is missing.
    if [ -f "$VERSION_FILE" ]; then
        tr -d '[:space:]' <"$VERSION_FILE"
    fi
}

# ---------------------------------------------------------------------------
# Finding Godot
# ---------------------------------------------------------------------------

print_godot_not_found() {
    local want
    want="$(wanted_version)"
    {
        echo "godot_check: CANNOT RUN - $1"
        echo ""
        echo "  The engine checks need the Godot program (version ${want:-from .godot-version})."
        echo "  How to fix (pick one):"
        echo "    - Put Godot on your PATH under the name \"godot\" (or \"godot4\"), or"
        echo "    - tell this script where Godot is, for example:"
        echo "        GODOT=\"/path/to/Godot_v${want:-X.Y.Z-stable}_linux.x86_64\" tools/godot_check.sh"
        if [ -n "$want" ]; then
            echo "  Download: https://github.com/godotengine/godot/releases/tag/${want}"
        fi
        echo "  (On GitHub this check runs automatically, so it is fine to skip it here.)"
    } >&2
}

find_godot() {
    local candidate
    if [ -n "${GODOT:-}" ]; then
        candidate="$GODOT"
        # A relative path was typed relative to the folder the user was in.
        case "$candidate" in
            /* | [A-Za-z]:*) ;;
            */*) candidate="$ORIGINAL_DIR/$candidate" ;;
        esac
        if command -v "$candidate" >/dev/null 2>&1; then
            GODOT_BIN="$candidate"
            return 0
        fi
        if [ -f "$candidate" ]; then
            print_godot_not_found "GODOT is set to \"$GODOT\", but that file is not allowed to run as a program. Fix: chmod +x \"$GODOT\""
        else
            print_godot_not_found "GODOT is set to \"$GODOT\", but there is no such program."
        fi
        return 1
    fi
    for candidate in godot godot4; do
        if command -v "$candidate" >/dev/null 2>&1; then
            GODOT_BIN="$candidate"
            return 0
        fi
    done
    print_godot_not_found "Godot was not found on this computer."
    return 1
}

# ---------------------------------------------------------------------------
# Running Godot with a time limit
# ---------------------------------------------------------------------------

detect_timeout_tool() {
    # GNU "timeout" (Linux, Git Bash) or "gtimeout" (macOS with coreutils).
    # The functional test also rejects Windows' unrelated timeout.exe.
    local candidate
    for candidate in timeout gtimeout; do
        if command -v "$candidate" >/dev/null 2>&1 && "$candidate" 5 true >/dev/null 2>&1 </dev/null; then
            TIMEOUT_TOOL="$candidate"
            if "$candidate" -k 1 5 true >/dev/null 2>&1 </dev/null; then
                TIMEOUT_HAS_KILL_OPTION=1
            fi
            return 0
        fi
    done
    # Neither exists (plain macOS): run_godot falls back to its own watchdog.
    return 0
}

# run_godot <seconds> <log file> <godot arguments...>
# Runs Godot with all output in the log file. Sets RUN_STATUS (exit code) and
# RUN_TIMED_OUT (1 when Godot had to be stopped because it took too long).
run_godot() {
    local limit="$1" log="$2"
    shift 2
    local status=0 started=$SECONDS
    RUN_TIMED_OUT=0

    if [ -n "$TIMEOUT_TOOL" ]; then
        if [ "$TIMEOUT_HAS_KILL_OPTION" -eq 1 ]; then
            "$TIMEOUT_TOOL" -k 10 "$limit" "$GODOT_BIN" "$@" >"$log" 2>&1 </dev/null || status=$?
        else
            "$TIMEOUT_TOOL" "$limit" "$GODOT_BIN" "$@" >"$log" 2>&1 </dev/null || status=$?
        fi
        # 124 = stopped by timeout. 137 = had to be killed the hard way.
        if [ "$status" -eq 124 ]; then
            RUN_TIMED_OUT=1
        elif [ "$status" -eq 137 ] && [ $((SECONDS - started)) -ge "$limit" ]; then
            RUN_TIMED_OUT=1
        fi
    else
        # Fallback watchdog for systems without a timeout command.
        # (It stops the Godot process itself; GNU timeout also stops its children.)
        local flag godot_pid watchdog_pid
        RUN_COUNT=$((RUN_COUNT + 1))
        flag="$LOG_DIR/.timed_out_${RUN_COUNT}"
        "$GODOT_BIN" "$@" >"$log" 2>&1 </dev/null &
        godot_pid=$!
        (
            sleeper=""
            trap 'if [ -n "$sleeper" ]; then kill "$sleeper" 2>/dev/null; fi; exit 0' TERM
            sleep "$limit" &
            sleeper=$!
            wait "$sleeper"
            : >"$flag"
            kill "$godot_pid" 2>/dev/null
            sleep 10 &
            sleeper=$!
            wait "$sleeper"
            kill -9 "$godot_pid" 2>/dev/null
        ) >/dev/null 2>&1 &
        watchdog_pid=$!
        wait "$godot_pid" || status=$?
        kill "$watchdog_pid" 2>/dev/null
        wait "$watchdog_pid" 2>/dev/null
        if [ -e "$flag" ]; then
            RUN_TIMED_OUT=1
            rm -f "$flag"
        fi
    fi
    RUN_STATUS=$status
}

# ---------------------------------------------------------------------------
# Reading the logs
# ---------------------------------------------------------------------------

# clean_log <log file>: writes a copy without colour codes and Windows line
# endings to $CLEAN_LOG, so that the patterns can be anchored at line start.
clean_log() {
    local escape
    escape="$(printf '\033')"
    tr -d '\r' <"$1" | sed "s/${escape}\\[[0-9;]*[A-Za-z]//g" >"$CLEAN_LOG"
}

# NOTE for whoever edits the awk programs below: never name an awk variable
# after an awk keyword or built-in. GNU awk (the "awk" on GitHub's Linux
# machines) refuses e.g. "include", "func", "namespace", "load"; mawk and BSD
# awk accept them, so the mistake only shows up on some machines.

# scan_failed: the log could not be searched. Nothing can be trusted then, so
# the whole check stops as "could not run" instead of reporting a false PASS.
scan_failed() {
    echo "" >&2
    echo "godot_check.sh: INTERNAL ERROR - the Godot log could not be searched for errors" >&2
    echo "  (the \"awk\" text tool failed). No result can be trusted, so this counts as" >&2
    echo "  \"could not run\". This is a problem in tools/godot_check.sh, not in the game." >&2
    exit 2
}

# count_lines <wanted pattern> [<exclude pattern> [<exclude pattern>]]
# Prints the number of matching log lines. Returns 1 (and prints nothing) when
# the search itself failed; callers must then call scan_failed.
count_lines() {
    local counted
    counted="$(awk -v wanted="$1" -v exclude_a="${2:-}" -v exclude_b="${3:-}" '
        $0 ~ wanted && (exclude_a == "" || $0 !~ exclude_a) && (exclude_b == "" || $0 !~ exclude_b) { n++ }
        END { print n + 0 }
    ' "$CLEAN_LOG")" || return 1
    case "$counted" in
        "" | *[!0-9]*) return 1 ;;
    esac
    printf '%s\n' "$counted"
}

# print_blocks <max blocks> <wanted pattern> [<exclude pattern> [<exclude pattern>]]
# Prints each matching line together with the indented lines that follow it
# (the "at: ..." location and, for script errors, the call stack).
print_blocks() {
    awk -v max="$1" -v wanted="$2" -v exclude_a="${3:-}" -v exclude_b="${4:-}" '
        $0 ~ wanted && (exclude_a == "" || $0 !~ exclude_a) && (exclude_b == "" || $0 !~ exclude_b) {
            blocks++
            follow = 0
            if (blocks <= max) {
                print "      " $0
                follow = 6
            }
            next
        }
        follow > 0 && /^[ \t]+[^ \t]/ {
            print "      " $0
            follow--
            next
        }
        { follow = 0 }
        END {
            if (blocks > max) {
                printf("      ... and %d more of the same kind (see the log file)\n", blocks - max)
            }
        }
    ' "$CLEAN_LOG"
}

# print_annotations <title> <wanted pattern>
# On GitHub only: turns the first error lines into annotations, so they are
# shown on the run summary page and, when the line "at: ... (res://file:LINE)"
# follows, right next to that line of the file.
print_annotations() {
    in_github_actions || return 0
    awk -v max="$MAX_ANNOTATIONS" -v title="$1" -v wanted="$2" '
        function esc_data(text) {
            gsub(/%/, "%25", text)
            return text
        }
        function esc_property(text) {
            text = esc_data(text)
            gsub(/:/, "%3A", text)
            gsub(/,/, "%2C", text)
            return text
        }
        function emit() {
            if (message == "") {
                return
            }
            if (file != "") {
                printf("::error file=%s,line=%s,title=%s::%s\n", esc_property(file), line, esc_property(title), esc_data(message))
            } else {
                printf("::error title=%s::%s\n", esc_property(title), esc_data(message))
            }
            message = ""
            file = ""
            line = ""
        }
        $0 ~ wanted {
            emit()
            waiting = 0
            if (emitted < max) {
                emitted++
                message = $0
                waiting = 1
            }
            next
        }
        waiting && /^[ \t]+at: / {
            waiting = 0
            if (match($0, /\(res:\/\/[^()]*:[0-9]+\)[ \t]*$/)) {
                location = substr($0, RSTART + 7, RLENGTH - 7)
                sub(/\)[ \t]*$/, "", location)
                colon = 0
                for (i = length(location); i > 0; i--) {
                    if (substr(location, i, 1) == ":") {
                        colon = i
                        break
                    }
                }
                if (colon > 1) {
                    file = substr(location, 1, colon - 1)
                    line = substr(location, colon + 1)
                }
            }
            next
        }
        { waiting = 0 }
        END { emit() }
    ' "$CLEAN_LOG"
}

print_log_tail() {
    echo "      Last lines of the log:"
    tail -n 15 "$CLEAN_LOG" | sed 's/^/        | /'
}

print_timeout_help() {
    echo "      Godot did not finish within ${1} seconds and was stopped."
    echo "      How to fix: run it again (the first import of a big project is slow). If it"
    echo "      keeps happening, allow more time:  GODOT_CHECK_TIMEOUT=1200 tools/godot_check.sh"
    echo "      If the game itself never stops (an endless loop in a script), fix that script."
}

# print_notes <fatal pattern> <import|game>: other engine "ERROR:" lines.
# They are only shown, except in strict mode, where they fail steps 2 and 3
# (never step 1: see "Lines treated as failures in step 1" at the top).
# Returns 1 when strict mode counted some as failures.
print_notes() {
    local others
    others="$(count_lines "$ANY_ERROR" "$1" "$HARMLESS")" || scan_failed
    if [ "$others" -eq 0 ]; then
        return 0
    fi
    if [ "$2" = "game" ] && [ "$STRICT" = "1" ]; then
        echo "      ${others} other engine error line(s), counted as failures because GODOT_CHECK_STRICT=1:"
        print_blocks "$MAX_NOTES_SHOWN" "$ANY_ERROR" "$1" "$HARMLESS"
        return 1
    fi
    if [ "$2" = "import" ]; then
        echo "      Note: ${others} other engine error line(s) were printed during the import. They are"
        echo "      NOT counted: the first import often prints errors that mean nothing, and real"
        echo "      script or resource problems are caught by steps 2 and 3."
    else
        echo "      Note: ${others} other engine error line(s) were printed. They are NOT counted as a"
        echo "      failure (set GODOT_CHECK_STRICT=1 to count them), but have a look:"
    fi
    print_blocks "$MAX_NOTES_SHOWN" "$ANY_ERROR" "$1" "$HARMLESS"
    return 0
}

step_header() {
    printf '\n[%s/%s] %s\n' "$1" "$STEPS_TOTAL" "$2"
}

step_passed() {
    echo "      PASS${1:+ - $1}"
}

step_failed() {
    STEPS_FAILED=$((STEPS_FAILED + 1))
    echo "      FAIL - $1"
}

# ---------------------------------------------------------------------------
# The three steps
# ---------------------------------------------------------------------------

step_import() {
    local log="$LOG_DIR/1_import.log" problems failed=0
    step_header 1 "Import: Godot reads every asset, as it does when the editor opens"
    run_godot "$TIMEOUT_SECS" "$log" --headless --path . --import
    clean_log "$log"
    problems="$(count_lines "$FATAL_IMPORT")" || scan_failed

    if [ "$RUN_TIMED_OUT" -eq 1 ]; then
        failed=1
        print_timeout_help "$TIMEOUT_SECS"
        in_github_actions && echo "::error title=Godot import::Godot did not finish importing within ${TIMEOUT_SECS} seconds."
    fi
    if [ "$problems" -gt 0 ]; then
        failed=1
        echo "      Godot could not import ${problems} file(s):"
        print_blocks "$MAX_BLOCKS_SHOWN" "$FATAL_IMPORT"
        print_annotations "Godot import" "$FATAL_IMPORT"
        echo "      How to fix: each line above names a file that is damaged or is not really the"
        echo "      type its ending says. Export it again from your art / audio program, replace"
        echo "      the file, then run this check again."
    fi
    if [ "$RUN_TIMED_OUT" -eq 0 ] && [ "$RUN_STATUS" -ne 0 ]; then
        failed=1
        echo "      Godot stopped with exit code ${RUN_STATUS} while importing the project."
        print_log_tail
        in_github_actions && echo "::error title=Godot import::Godot stopped with exit code ${RUN_STATUS} while importing the project. See the log of this step."
    fi
    print_notes "$FATAL_IMPORT" import

    if [ "$failed" -eq 1 ]; then
        step_failed "import (log: $log)"
    else
        step_passed
    fi
}

step_load_check() {
    local log="$LOG_DIR/2_load_check.log" problems failed=0 summary=""
    step_header 2 "Load check: every script, scene and resource is loaded once"
    run_godot "$TIMEOUT_SECS" "$log" --headless --path . --script "$RUNNER_FILE"
    clean_log "$log"
    problems="$(count_lines "$FATAL_GAME")" || scan_failed
    summary="$(grep -E "^${DONE_MARKER} " "$CLEAN_LOG" | tail -n 1)"

    if [ "$RUN_TIMED_OUT" -eq 1 ]; then
        failed=1
        print_timeout_help "$TIMEOUT_SECS"
        in_github_actions && echo "::error title=Godot load check::Godot did not finish loading the project files within ${TIMEOUT_SECS} seconds."
    fi
    if [ "$problems" -gt 0 ]; then
        failed=1
        echo "      Godot reported ${problems} error line(s) while loading the project files:"
        print_blocks "$MAX_BLOCKS_SHOWN" "$FATAL_GAME"
        print_annotations "Godot load check" "$FATAL_GAME"
        echo "      How to fix: every error names a file, and \"at: ... (res://folder/file.gd:12)\""
        echo "      means line 12 of that file. Open the file in the Godot editor (it marks the"
        echo "      same line in red) and correct it. \"referenced non-existent resource\" or"
        echo "      \"Failed loading resource\" means a file was moved, renamed or deleted: put it"
        echo "      back, or open the scene in Godot and pick the file again."
    fi
    if [ "$RUN_TIMED_OUT" -eq 0 ] && [ "$problems" -eq 0 ]; then
        if [ -z "$summary" ]; then
            failed=1
            echo "      The load check did not run to the end (Godot stopped early, exit code ${RUN_STATUS})."
            print_log_tail
            in_github_actions && echo "::error title=Godot load check::The load check did not run to the end (exit code ${RUN_STATUS}). See the log of this step."
        elif [ "$RUN_STATUS" -ne 0 ]; then
            failed=1
            echo "      Godot stopped with exit code ${RUN_STATUS}."
            print_log_tail
            in_github_actions && echo "::error title=Godot load check::Godot stopped with exit code ${RUN_STATUS}. See the log of this step."
        fi
    fi
    if ! print_notes "$FATAL_GAME" game; then
        failed=1
    fi

    if [ "$failed" -eq 1 ]; then
        step_failed "load check (log: $log)"
    else
        # "GODOT_CHECK_DONE: scripts=3 scenes=2 resources=1 failed=0" -> readable text
        step_passed "$(printf '%s' "$summary" | sed -E 's/^.*scripts=([0-9]+) scenes=([0-9]+) resources=([0-9]+).*$/loaded \1 script(s), \2 scene(s), \3 resource(s)/')"
    fi
}

step_smoke_run() {
    local log="$LOG_DIR/3_smoke_run.log" problems failed=0
    step_header 3 "Smoke run: the game starts and runs its main scene for ${SMOKE_FRAMES} frames"
    run_godot "$TIMEOUT_SECS" "$log" --headless --path . --quit-after "$SMOKE_FRAMES"
    clean_log "$log"
    problems="$(count_lines "$FATAL_GAME")" || scan_failed

    if [ "$RUN_TIMED_OUT" -eq 1 ]; then
        failed=1
        print_timeout_help "$TIMEOUT_SECS"
        in_github_actions && echo "::error title=Godot smoke run::The game did not stop within ${TIMEOUT_SECS} seconds."
    fi
    if [ "$problems" -gt 0 ]; then
        failed=1
        echo "      The game printed ${problems} error line(s) while starting:"
        print_blocks "$MAX_BLOCKS_SHOWN" "$FATAL_GAME"
        print_annotations "Godot smoke run" "$FATAL_GAME"
        echo "      How to fix: \"at: ... (res://folder/file.gd:12)\" means line 12 of that file is"
        echo "      where it went wrong. Press F5 in the Godot editor to see the same error with"
        echo "      more detail in the Debugger panel."
    fi
    if [ "$RUN_TIMED_OUT" -eq 0 ] && [ "$RUN_STATUS" -ne 0 ] && [ "$problems" -eq 0 ]; then
        failed=1
        echo "      The game stopped with exit code ${RUN_STATUS}."
        print_log_tail
        echo "      How to fix: if the log says \"no main scene defined\", set one in Godot under"
        echo "      Project > Project Settings > Application > Run > Main Scene."
        in_github_actions && echo "::error title=Godot smoke run::The game stopped with exit code ${RUN_STATUS}. See the log of this step."
    fi
    if ! print_notes "$FATAL_GAME" game; then
        failed=1
    fi

    if [ "$failed" -eq 1 ]; then
        step_failed "smoke run (log: $log)"
    else
        step_passed
    fi
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

main() {
    local arg want got want_prefix

    for arg in "$@"; do
        case "$arg" in
            -h | --help)
                usage
                return 0
                ;;
            *)
                echo "godot_check: unknown option \"$arg\"" >&2
                echo "" >&2
                usage >&2
                return 2
                ;;
        esac
    done

    if ! is_positive_integer "$TIMEOUT_SECS"; then
        echo "godot_check: GODOT_CHECK_TIMEOUT must be a whole number of seconds, not \"$TIMEOUT_SECS\"." >&2
        return 2
    fi
    if ! is_positive_integer "$SMOKE_FRAMES"; then
        echo "godot_check: GODOT_CHECK_FRAMES must be a whole number, not \"$SMOKE_FRAMES\"." >&2
        return 2
    fi

    if ! cd "$ROOT"; then
        echo "godot_check: cannot open the project folder \"$ROOT\"." >&2
        return 2
    fi
    if [ ! -f project.godot ] || [ ! -f "$RUNNER_FILE" ]; then
        echo "godot_check: CANNOT RUN - project.godot or $RUNNER_FILE is missing in \"$ROOT\"." >&2
        echo "  How to fix: restore the missing file from git (git checkout -- <file>)." >&2
        return 2
    fi

    find_godot || return 2
    detect_timeout_tool

    if [ -n "${GODOT_CHECK_LOG_DIR:-}" ]; then
        LOG_DIR="$GODOT_CHECK_LOG_DIR"
        case "$LOG_DIR" in
            /* | [A-Za-z]:*) ;;
            *) LOG_DIR="$ORIGINAL_DIR/$LOG_DIR" ;;
        esac
        if ! mkdir -p "$LOG_DIR"; then
            echo "godot_check: cannot create the log folder \"$LOG_DIR\"." >&2
            return 2
        fi
    else
        if ! LOG_DIR="$(mktemp -d "${TMPDIR:-/tmp}/godot-check.XXXXXX")"; then
            echo "godot_check: cannot create a temporary folder for the logs." >&2
            return 2
        fi
    fi
    CLEAN_LOG="$LOG_DIR/.cleaned.tmp"

    # --- which Godot is this? ---
    run_godot "$VERSION_TIMEOUT_SECS" "$LOG_DIR/0_version.log" --version
    clean_log "$LOG_DIR/0_version.log"
    got="$(grep -E '^[0-9]+\.[0-9]+' "$CLEAN_LOG" | head -n 1)"
    if [ "$RUN_STATUS" -ne 0 ] || [ -z "$got" ]; then
        print_godot_not_found "\"$GODOT_BIN\" was found but could not be started (\"$GODOT_BIN --version\" failed with exit code ${RUN_STATUS})."
        if [ -s "$CLEAN_LOG" ]; then
            echo "  What it printed:" >&2
            head -n 10 "$CLEAN_LOG" | sed 's/^/    | /' >&2
        fi
        return 2
    fi

    echo "Godot engine check (tools/godot_check.sh)"
    echo "  Godot program : $GODOT_BIN"
    echo "  Godot version : $got"
    echo "  Log files     : $LOG_DIR"

    # .godot-version says "4.7.2-stable"; Godot itself prints
    # "4.7.2.stable.official.<commit>" (main/main.cpp, get_full_version_string).
    want="$(wanted_version)"
    if [ -z "$want" ]; then
        echo "  Note: $VERSION_FILE is missing or empty, so the Godot version was not compared."
    else
        want_prefix="$(printf '%s' "$want" | tr '-' '.')"
        case "$got" in
            "$want_prefix" | "$want_prefix".*) ;;
            *)
                echo ""
                echo "  WARNING: this is Godot ${got}, but the project expects ${want} (file $VERSION_FILE)."
                echo "           The results below may differ from what GitHub and your teammates see."
                echo "           Get the right version: https://github.com/godotengine/godot/releases/tag/${want}"
                in_github_actions && echo "::warning title=Godot version::This is Godot ${got}, but the project expects ${want} (file ${VERSION_FILE})."
                ;;
        esac
    fi
    if [ -z "$TIMEOUT_TOOL" ]; then
        echo "  Note: no \"timeout\" command on this computer; using a built-in time limit instead."
    fi

    step_import
    step_load_check
    step_smoke_run
    rm -f "$CLEAN_LOG"

    echo ""
    if [ "$STEPS_FAILED" -gt 0 ]; then
        echo "RESULT: FAIL - ${STEPS_FAILED} of ${STEPS_TOTAL} Godot checks failed. Read the lines above; full logs: $LOG_DIR"
        return 1
    fi
    echo "RESULT: PASS - Godot imported the project, loaded every file and started the game."
    return 0
}

main "$@"
exit $?
