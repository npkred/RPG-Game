#!/usr/bin/env bash
# =============================================================================
# Self-test of the Godot engine check  -  tools/godot_check_selftest.sh
#
# A check that can never fail protects nothing. This script proves that
# tools/godot_check.sh really notices a broken project:
#
#   1. It makes throwaway copies of the project in a temp folder.
#   2. It breaks each copy in ONE known way (a script that does not parse, a
#      scene that points at a missing file, ...).
#   3. It runs tools/godot_check.sh on every copy and requires that the check
#      FAILS and names the broken file. An untouched copy must PASS.
#
# The real project is never modified. GitHub runs this after the normal engine
# check (.github/workflows/ci.yml). Run it yourself with:
#
#     GODOT="/path/to/godot" tools/godot_check_selftest.sh
#
# Exit code:  0 = every broken copy was caught and the healthy copy passed
#             1 = the engine check missed a problem (or failed a healthy copy):
#                 tools/godot_check.sh itself needs fixing
#             2 = could not run at all (no usable Godot program)
#
# Settings: the same environment variables as tools/godot_check.sh (GODOT,
# GODOT_CHECK_TIMEOUT, ...). When GODOT_CHECK_LOG_DIR is set, the logs of every
# case are kept in "<that folder>/selftest/<case>".
# =============================================================================

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_BASE="${GODOT_CHECK_LOG_DIR:-}"

WORK=""
CASES_RUN=0
CASES_WRONG=0
SUMMARY=""

cleanup() {
    if [ -n "$WORK" ] && [ -d "$WORK" ]; then
        rm -rf "$WORK"
    fi
}
trap cleanup EXIT

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    sed -n '2,27p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
    exit 0
fi
if [ "$#" -gt 0 ]; then
    echo "godot_check_selftest.sh: unknown option \"$1\" (this script takes no options)" >&2
    exit 2
fi

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

# make_copy <destination>: a copy of the project without git history, without
# Godot's cache and without exported builds.
make_copy() {
    mkdir -p "$1" || return 1
    (cd "$ROOT" && tar -cf - --exclude=.git --exclude=.godot --exclude=builds .) | (cd "$1" && tar -xf -)
}

# write_file <path>: writes standard input to the file, creating its folder.
write_file() {
    mkdir -p "$(dirname "$1")" || return 1
    cat >"$1"
}

record() {
    # record <OK|WRONG> <case name> <text>
    SUMMARY="${SUMMARY}  $(printf '%-6s %-22s %s' "$1" "$2" "$3")
"
    if [ "$1" = "WRONG" ]; then
        CASES_WRONG=$((CASES_WRONG + 1))
    fi
}

show_output() {
    echo "      ---- output of tools/godot_check.sh for this case ----"
    sed 's/^/      | /' "$1"
    echo "      ---- end of output ----"
}

# run_case <name> <pass|fail> <pattern that must appear when it fails> <what was broken>
# The copy for the case must already exist in "$WORK/<name>".
run_case() {
    local name="$1" expect="$2" mention="$3" what="$4"
    local copy="$WORK/$name" out="$WORK/$name.out" status=0 log_dir

    CASES_RUN=$((CASES_RUN + 1))
    echo ""
    echo "[case ${CASES_RUN}] ${name}: ${what}"

    if [ -n "$LOG_BASE" ]; then
        log_dir="$LOG_BASE/selftest/$name"
    else
        log_dir="$WORK/logs_$name"
    fi

    # GITHUB_ACTIONS is cleared so that the deliberate failures do not show up
    # as error annotations on the GitHub run page.
    GITHUB_ACTIONS="" GODOT_CHECK_LOG_DIR="$log_dir" bash "$copy/tools/godot_check.sh" >"$out" 2>&1 || status=$?

    if [ "$status" -eq 2 ]; then
        echo "      tools/godot_check.sh could not run at all (exit code 2):"
        show_output "$out"
        echo ""
        echo "RESULT: COULD NOT RUN - see the message above (usually: no Godot program was found)."
        exit 2
    fi

    if [ "$expect" = "pass" ]; then
        if [ "$status" -eq 0 ]; then
            echo "      OK - the healthy copy passed"
            record OK "$name" "healthy copy passed"
        else
            echo "      WRONG - the healthy copy was reported as broken (exit code ${status})"
            show_output "$out"
            record WRONG "$name" "healthy copy FAILED the check (false alarm)"
        fi
        return 0
    fi

    if [ "$status" -eq 0 ]; then
        echo "      WRONG - the check PASSED a project that is broken on purpose"
        show_output "$out"
        record WRONG "$name" "NOT caught: the check passed a broken project"
    elif ! grep -Eq -- "$mention" "$out"; then
        echo "      WRONG - the check failed, but never named the broken file (wanted: ${mention})"
        show_output "$out"
        record WRONG "$name" "failed without naming the broken file"
    else
        echo "      OK - caught (exit code ${status}):"
        grep -E -- "$mention" "$out" | head -n 3 | sed 's/^/        | /'
        record OK "$name" "caught"
    fi
    return 0
}

# ---------------------------------------------------------------------------
# The cases
# ---------------------------------------------------------------------------

main() {
    WORK="$(mktemp -d "${TMPDIR:-/tmp}/godot_selftest.XXXXXX")" || {
        echo "godot_check_selftest.sh: could not create a temp folder" >&2
        exit 2
    }

    echo "Self-test of the Godot engine check (tools/godot_check_selftest.sh)"
    echo "  Project folder : $ROOT"
    echo "  Working copies : $WORK (deleted afterwards)"

    local name

    # --- 1. untouched copy must pass ---------------------------------------
    name="healthy_copy"
    make_copy "$WORK/$name" || { echo "could not copy the project" >&2; exit 2; }
    run_case "$name" pass "" "an untouched copy of the project (must PASS)"

    # --- 2. script with a syntax error ---------------------------------------
    name="script_syntax_error"
    make_copy "$WORK/$name" || exit 2
    write_file "$WORK/$name/src/core/canary_syntax_error.gd" <<'EOF'
extends Node


func broken(:
	pass
EOF
    run_case "$name" fail 'canary_syntax_error\.gd' "a script that Godot cannot parse"

    # --- 3. script without static types --------------------------------------
    # project.godot makes "untyped_declaration" an error, so this must fail.
    name="script_untyped"
    make_copy "$WORK/$name" || exit 2
    write_file "$WORK/$name/src/core/canary_untyped.gd" <<'EOF'
extends Node

var speed = 5
EOF
    run_case "$name" fail 'canary_untyped\.gd' "a script with an untyped variable (an error in this project)"

    # --- 4. scene that points at a missing file ------------------------------
    name="scene_missing_file"
    make_copy "$WORK/$name" || exit 2
    write_file "$WORK/$name/src/core/canary_missing_link.tscn" <<'EOF'
[gd_scene format=3]

[ext_resource type="Script" path="res://src/core/canary_does_not_exist.gd" id="1_gone"]

[node name="Canary" type="Node"]
script = ExtResource("1_gone")
EOF
    run_case "$name" fail 'canary_missing_link\.tscn|canary_does_not_exist\.gd' "a scene that uses a file which does not exist"

    # --- 5. main scene that crashes when the game starts ----------------------
    name="runtime_error"
    make_copy "$WORK/$name" || exit 2
    write_file "$WORK/$name/src/main/main.gd" <<'EOF'
extends Node


func _ready() -> void:
	var missing: Node = get_node_or_null("CanaryNoSuchNode")
	missing.queue_free()
EOF
    run_case "$name" fail 'main\.gd' "a main scene whose script errors as soon as the game starts"

    # --- 6. image file that is not an image ----------------------------------
    name="broken_image"
    make_copy "$WORK/$name" || exit 2
    write_file "$WORK/$name/assets/sprites/player/canary_broken.png" <<'EOF'
this is plain text, not a PNG image
EOF
    run_case "$name" fail 'canary_broken\.png' "a .png file that is not really an image"

    # --- verdict ------------------------------------------------------------------
    echo ""
    echo "----------------------------------------------------------------------"
    echo "Summary"
    printf '%s' "$SUMMARY"
    echo ""
    if [ "$CASES_WRONG" -eq 0 ]; then
        echo "RESULT: PASS - the engine check passed the healthy copy and caught all $((CASES_RUN - 1)) deliberately broken copies."
        exit 0
    fi
    echo "RESULT: FAIL - ${CASES_WRONG} of ${CASES_RUN} cases went wrong. The engine check (tools/godot_check.sh)"
    echo "cannot be trusted until this is fixed; the game project itself may be fine."
    exit 1
}

main
