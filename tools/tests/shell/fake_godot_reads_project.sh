#!/usr/bin/env bash
# =============================================================================
# Stand-in for the Godot program for the test of tools/godot_check_selftest.sh.
#
# That self-test builds tiny projects which are broken in known ways and
# requires tools/godot_check.sh to catch each one. This stand-in looks at the
# project it is started in, the way Godot would, and prints the lines the real
# Godot 4.7.2 printed for the same broken projects on GitHub (copied from the
# log of that run). It is NOT a game engine and knows these few cases only.
#
# It works out the text and then lets fake_godot.sh, which must lie next to it,
# do the rest. With FAKE_GODOT_BLIND=1 it notices nothing at all: a "Godot"
# with which every broken project looks healthy.
# =============================================================================
set -u

here="$(cd "$(dirname "$0")" && pwd)"
say="$(mktemp -d "${TMPDIR:-/tmp}/fake_godot_says.XXXXXX")" || exit 2
trap 'rm -rf "$say"' EXIT

# The main script as this call sees it: the file of the project, or, for the
# exported game, the copy that the export step below put into the pack.
main_script="src/main/main.gd"
exported=0
pack=""
previous=""
for argument in "$@"; do
    if [ "$previous" = "--main-pack" ]; then
        main_script="$argument"
        exported=1
    fi
    pack="$argument"
    previous="$argument"
done
main_text=""
if [ -f "$main_script" ]; then
    main_text="$(cat "$main_script")"
fi

if [ "${FAKE_GODOT_BLIND:-0}" != "1" ]; then
    # --- import ---
    if [ -f assets/sprites/player/canary_broken.png ]; then
        cat >"$say/import.log" <<'LOG'
ERROR: Error loading image: 'res://assets/sprites/player/canary_broken.png'.
   at: load_image (core/io/image_loader.cpp:102)
ERROR: Error importing 'res://assets/sprites/player/canary_broken.png'.
   at: _reimport_file (editor/file_system/editor_file_system.cpp:3093)
LOG
    fi

    # --- load check ---
    failed=0
    {
        echo "GODOT_CHECK: loading every script, scene and resource of the project ..."
        for script in canary_syntax_error canary_untyped; do
            if [ -f "src/core/$script.gd" ]; then
                failed=$((failed + 1))
                echo "SCRIPT ERROR: Parse Error: this script cannot be used."
                echo "          at: GDScript::reload (res://src/core/$script.gd:4)"
                echo "ERROR: Failed to load script \"res://src/core/$script.gd\" with error \"Parse error\"."
                echo "   at: load (modules/gdscript/gdscript_resource_format.cpp:46)"
                echo "GODOT_CHECK_FAIL: res://src/core/$script.gd - this script has an error (the reason is printed above)"
            fi
        done
        if [ -f src/core/canary_missing_link.tscn ]; then
            failed=$((failed + 1))
            echo "ERROR: Attempt to open script 'res://src/core/canary_does_not_exist.gd' resulted in error 'File not found'."
            echo "ERROR: Failed loading resource: res://src/core/canary_does_not_exist.gd."
            echo "ERROR: res://src/core/canary_missing_link.tscn:6 - Parse Error: [ext_resource] referenced non-existent resource at: res://src/core/canary_does_not_exist.gd."
            echo "GODOT_CHECK_FAIL: res://src/core/canary_missing_link.tscn - Godot could not load this scene (the reason is printed above)"
        fi
        if [ -f src/core/canary_unknown_node.tscn ]; then
            echo "WARNING: Node CanaryStrangeNode of type CanaryNoSuchNodeType cannot be created. A placeholder will be created instead."
            echo "     at: instantiate (scene/resources/packed_scene.cpp:284)"
        fi
        echo "GODOT_CHECK_DONE: scripts=1 scenes=1 resources=0 failed=$failed"
    } >"$say/load.log"
    if [ "$failed" -gt 0 ]; then
        echo 1 >"$say/load.rc"
    fi

    # --- the running game: from the project, and from the exported pack ---
    {
        case "$main_text" in
            *"missing.queue_free()"*)
                echo "SCRIPT ERROR: Cannot call method 'queue_free' on a null value."
                echo "          at: _ready (res://src/main/main.gd:6)"
                echo "          GDScript backtrace (most recent call first):"
                echo "              [0] _ready (res://src/main/main.gd:6)"
                ;;
            *"\$CanaryNoSuchNode"*)
                echo 'ERROR: Node not found: "CanaryNoSuchNode" (relative to "/root/Main").'
                echo "   at: get_node (scene/main/node.cpp:1976)"
                ;;
            *canary_no_such_action*)
                echo "ERROR: The InputMap action \"canary_no_such_action\" doesn't exist."
                echo "   at: is_action_pressed (core/input/input.cpp:386)"
                ;;
            *"canary plain engine error"*)
                echo "ERROR: canary plain engine error"
                echo "   at: push_error (core/variant/variant_utility.cpp:1024)"
                ;;
            *canary_notes.txt*)
                # The text file is on disk in the project, but not in the pack.
                if [ "$exported" -eq 1 ]; then
                    echo "SCRIPT ERROR: Cannot call method 'get_as_text' on a null value."
                    echo "          at: _ready (res://src/main/main.gd:6)"
                else
                    echo "canary notes: a text file that the game reads"
                fi
                ;;
            *) echo "self-test project: main scene started" ;;
        esac
    } >"$say/smoke.log"
    cp "$say/smoke.log" "$say/packrun.log"
fi

status=0
FAKE_GODOT_DIR="$say" "$here/fake_godot.sh" "$@" || status=$?

# The "pack" of this stand-in is the main script, so that the exported game
# above can be judged by what was packed.
case " $* " in
    *" --export-pack "*)
        if [ -f "$pack" ] && [ -f src/main/main.gd ]; then
            cat src/main/main.gd >"$pack"
        fi
        ;;
esac
exit "$status"
