#!/usr/bin/env bash
# =============================================================================
# Stand-in for the Godot program in the shell tests. It is NOT a game engine:
# it only prints what a test tells it to print, so that tools/godot_check.sh
# can be tested without Godot.
#
# The folder $FAKE_GODOT_DIR steers it, with optional files per kind of call
# ("step"):
#     <step>.log      text to print instead of the healthy text
#     <step>.rc       exit code (default: 0)
#     <step>.hang     seconds to do nothing (a Godot that never finishes)
#     export.nopack   when it exists, the export step writes no pack file
#     calls.log       one line per call:  cwd=<folder> args=<arguments>
#
# Steps, told apart by the arguments tools/godot_check.sh uses:
#     version   --version
#     import    --import
#     load      --script <file>
#     smoke     --quit-after <frames>                (the main scene)
#     export    --export-pack <preset> <pack file>
#     packrun   --main-pack <pack file>              (the exported game)
#     tests     res://tests/run_tests.tscn           (tools/godot_tests.sh)
# =============================================================================
set -u

dir="${FAKE_GODOT_DIR:-}"
version="${FAKE_GODOT_VERSION:-4.7.2.stable.official.abcdef012}"

step="smoke"
script=""
pack=""
previous=""
before_previous=""
for argument in "$@"; do
    case "$argument" in
        --version) step="version" ;;
        --import) step="import" ;;
        --script) step="load" ;;
        --export-pack) step="export" ;;
        --main-pack) step="packrun" ;;
        res://tests/run_tests.tscn) step="tests" ;;
    esac
    if [ "$previous" = "--script" ]; then
        script="$argument"
    fi
    if [ "$previous" = "--main-pack" ] || [ "$before_previous" = "--export-pack" ]; then
        pack="$argument"
    fi
    before_previous="$previous"
    previous="$argument"
done

status=0
if [ -n "$dir" ]; then
    printf 'cwd=%s args=%s\n' "$(pwd)" "$*" >>"$dir/calls.log"
    if [ -f "$dir/$step.hang" ]; then
        # exec: the real Godot is one process, so stopping it stops everything.
        exec sleep "$(cat "$dir/$step.hang")"
    fi
    if [ -f "$dir/$step.rc" ]; then
        status="$(cat "$dir/$step.rc")"
    fi
fi

# What the real program does besides printing.
case "$step" in
    load)
        if [ ! -f "$script" ]; then
            echo "ERROR: Can't load script: $script"
            echo "   at: start (main/main.cpp:4370)"
            exit 1
        fi
        ;;
    export)
        if [ -z "$dir" ] || [ ! -e "$dir/export.nopack" ]; then
            echo "fake pack" >"$pack"
        fi
        ;;
    packrun)
        if [ ! -f "$pack" ]; then
            echo "Error: Couldn't load project data at path \".\". Is the .pck file missing?"
            exit 1
        fi
        ;;
esac

if [ -n "$dir" ] && [ -f "$dir/$step.log" ]; then
    cat "$dir/$step.log"
else
    case "$step" in
        version) echo "$version" ;;
        load)
            echo "GODOT_CHECK: loading every script, scene and resource of the project ..."
            echo "GODOT_CHECK_DONE: scripts=1 scenes=1 resources=0 failed=0"
            ;;
        tests)
            echo "Godot Engine v${version} - https://godotengine.org"
            echo "Game tests (tests/run_tests.tscn)"
            echo "  PASS  test_example"
            echo "GAME TESTS: 1 passed, 0 failed"
            ;;
        *)
            echo "Godot Engine v${version} - https://godotengine.org"
            echo ""
            ;;
    esac
fi
exit "$status"
