#!/usr/bin/env bash
# =============================================================================
# Self-test of the Godot engine check  -  tools/godot_check_selftest.sh
#
# A check that can never fail protects nothing. This script proves that
# tools/godot_check.sh really notices a broken project:
#
#   1. It builds a tiny throwaway Godot project in a temp folder (one scene,
#      one script, the same script rules as the real project.godot).
#   2. It breaks a fresh copy of that tiny project in ONE known way per case
#      (a script that does not parse, a scene that points at a missing file,
#      a file that is missing from the exported game, ...).
#   3. It runs tools/godot_check.sh on every copy and requires that the check
#      FAILS and names the problem. The untouched tiny project must PASS.
#
# The real game is never touched and never copied, so this test takes the same
# short time however big the game grows. GitHub runs it after the normal engine
# check (.github/workflows/ci.yml). Run it yourself with:
#
#     GODOT="/path/to/godot" tools/godot_check_selftest.sh
#
# Exit code:  0 = every broken copy was caught and the healthy one passed
#             1 = the engine check missed a problem (or failed the healthy
#                 project): tools/godot_check.sh itself needs fixing
#             2 = could not run at all (no usable Godot program)
#
# Settings: GODOT, GODOT_CHECK_TIMEOUT and GODOT_CHECK_FRAMES as for
# tools/godot_check.sh. When GODOT_CHECK_LOG_DIR is set, the logs of every case
# are kept in "<that folder>/selftest/<case>".
# =============================================================================

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_BASE="${GODOT_CHECK_LOG_DIR:-}"

WORK=""
CASES_RUN=0
CASES_WRONG=0
CASES_BROKEN=0
SUMMARY=""

cleanup() {
    if [ -n "$WORK" ] && [ -d "$WORK" ]; then
        rm -rf "$WORK"
    fi
}
trap cleanup EXIT

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    sed -n '2,30p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
    exit 0
fi
if [ "$#" -gt 0 ]; then
    echo "godot_check_selftest.sh: unknown option \"$1\" (this script takes no options)" >&2
    exit 2
fi

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

# write_file <path>: writes standard input to the file, creating its folder.
write_file() {
    mkdir -p "$(dirname "$1")" || return 1
    cat >"$1"
}

# project_setting_lines <section>: the lines of one section of the real
# project.godot, including its "[section]" line.
project_setting_lines() {
    tr -d '\r' <"$ROOT/project.godot" | awk -v section="[$1]" '
        /^\[/ { inside = ($0 == section) }
        inside { print }
    '
}

# host_export_platform: Godot's name of the export platform of this computer.
host_export_platform() {
    case "$(uname -s 2>/dev/null)" in
        Darwin*) echo "macOS" ;;
        MINGW* | MSYS* | CYGWIN*) echo "Windows Desktop" ;;
        *) echo "Linux" ;;
    esac
}

# make_fixture <destination>: the tiny healthy project. It has the engine check
# itself (tools/), a main scene with a script, and the [debug] section of the
# real project.godot, so that scripts are judged by the real project's rules.
make_fixture() {
    local dest="$1"
    mkdir -p "$dest/tools" || return 1
    cp "$ROOT/tools/godot_check.sh" "$ROOT/tools/godot_check_runner.gd" "$dest/tools/" || return 1
    : >"$dest/tools/.gdignore" || return 1
    if [ -f "$ROOT/.godot-version" ]; then
        cp "$ROOT/.godot-version" "$dest/" || return 1
    fi

    {
        echo "config_version=5"
        echo ""
        echo "[application]"
        echo ""
        echo 'config/name="Engine check self-test"'
        echo 'run/main_scene="res://src/main/main.tscn"'
        grep -E '^config/features=' "$ROOT/project.godot" | tr -d '\r' | head -n 1
        echo ""
        project_setting_lines debug
    } >"$dest/project.godot" || return 1

    write_file "$dest/src/main/main.tscn" <<'EOF' || return 1
[gd_scene format=3]

[ext_resource type="Script" path="res://src/main/main.gd" id="1_main"]

[node name="Main" type="Node"]
script = ExtResource("1_main")
EOF
    write_file "$dest/src/main/main.gd" <<'EOF' || return 1
extends Node


func _ready() -> void:
	print("self-test project: main scene started")
EOF
}

# add_export_preset <project folder>: one export preset for this computer's
# system, so that step 4 of the engine check (export) runs for that project.
add_export_preset() {
    write_file "$1/export_presets.cfg" <<EOF
[preset.0]

name="Self-test"
platform="$(host_export_platform)"
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="selftest_game.pck"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

binary_format/embed_pck=false
EOF
}

record() {
    # record <OK|WRONG|SKIP> <case name> <text>
    SUMMARY="${SUMMARY}  $(printf '%-6s %-24s %s' "$1" "$2" "$3")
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

# new_case <name>: a fresh copy of the tiny project in "$WORK/<name>".
new_case() {
    if ! make_fixture "$WORK/$1"; then
        echo "godot_check_selftest.sh: could not write the test project into \"$WORK/$1\"" >&2
        exit 2
    fi
}

# run_case <name> <pass|fail> <strict: 0|1> <what was broken> [<pattern>...]
# The project for the case must already exist in "$WORK/<name>".
#   strict     value of GODOT_CHECK_STRICT for this run. Cases that prove a
#              listed error line use 0, so that the line itself must be known.
#   pattern    for "fail" cases: every pattern must appear in the output of the
#              check. A pattern that starts with "!" must NOT appear.
run_case() {
    local name="$1" expect="$2" strict="$3" what="$4"
    shift 4
    local project="$WORK/$name" out="$WORK/$name.out" status=0 log_dir pattern missing=""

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
    GITHUB_ACTIONS="" GODOT_CHECK_STRICT="$strict" GODOT_CHECK_EXPORT_PRESET="" GODOT_CHECK_LOG_DIR="$log_dir" \
        bash "$project/tools/godot_check.sh" >"$out" 2>&1 || status=$?

    if [ "$status" -eq 2 ]; then
        echo "      tools/godot_check.sh could not run at all (exit code 2):"
        show_output "$out"
        echo ""
        echo "RESULT: COULD NOT RUN - see the message above (usually: no Godot program was found)."
        exit 2
    fi

    if [ "$expect" = "pass" ]; then
        if [ "$status" -eq 0 ]; then
            echo "      OK - the healthy project passed"
            record OK "$name" "healthy project passed"
        elif grep -q 'did not finish within\|did not stop within' "$out"; then
            echo "      WRONG - Godot ran into the time limit on the healthy project (exit code ${status})"
            show_output "$out"
            record WRONG "$name" "healthy project: time limit reached (slow machine? raise GODOT_CHECK_TIMEOUT)"
        else
            echo "      WRONG - the healthy project was reported as broken (exit code ${status})"
            show_output "$out"
            record WRONG "$name" "healthy project FAILED the check (false alarm)"
        fi
        return 0
    fi

    CASES_BROKEN=$((CASES_BROKEN + 1))
    if [ "$status" -eq 0 ]; then
        echo "      WRONG - the check PASSED a project that is broken on purpose"
        show_output "$out"
        record WRONG "$name" "NOT caught: the check passed a broken project"
        return 0
    fi
    for pattern in "$@"; do
        case "$pattern" in
            '!'*)
                if grep -Eq -- "${pattern#!}" "$out"; then
                    missing="${missing} [must not appear: ${pattern#!}]"
                fi
                ;;
            *)
                if ! grep -Eq -- "$pattern" "$out"; then
                    missing="${missing} [missing: ${pattern}]"
                fi
                ;;
        esac
    done
    if [ -n "$missing" ]; then
        echo "      WRONG - the check failed, but not in the expected way:${missing}"
        show_output "$out"
        record WRONG "$name" "failed, but not in the expected way"
    else
        echo "      OK - caught (exit code ${status}):"
        grep -E -- "$1" "$out" | head -n 3 | sed 's/^/        | /'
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
    if [ ! -f "$ROOT/project.godot" ] || [ ! -f "$ROOT/tools/godot_check.sh" ] || [ ! -f "$ROOT/tools/godot_check_runner.gd" ]; then
        echo "godot_check_selftest.sh: project.godot or the engine check scripts are missing in \"$ROOT\"" >&2
        exit 2
    fi

    echo "Self-test of the Godot engine check (tools/godot_check_selftest.sh)"
    echo "  Project folder : $ROOT (not touched)"
    echo "  Test projects  : $WORK (deleted afterwards)"

    local name

    # --- 1. the untouched tiny project must pass, export included ------------
    # Strict mode on purpose: the healthy project must not print a single
    # engine error line, neither in the editor nor as an exported game.
    name="healthy_project"
    new_case "$name"
    add_export_preset "$WORK/$name" || exit 2
    run_case "$name" pass 1 "the untouched test project, exported too (must PASS, strict mode)"

    # --- 2. script with a syntax error ---------------------------------------
    name="script_syntax_error"
    new_case "$name"
    write_file "$WORK/$name/src/core/canary_syntax_error.gd" <<'EOF'
extends Node


func broken(:
	pass
EOF
    run_case "$name" fail 0 "a script that Godot cannot parse" 'canary_syntax_error\.gd'

    # --- 3. script without static types --------------------------------------
    # project.godot makes "untyped_declaration" an error, so this must fail.
    name="script_untyped"
    if project_setting_lines debug | grep -Eq '^gdscript/warnings/untyped_declaration=2[[:space:]]*$'; then
        new_case "$name"
        write_file "$WORK/$name/src/core/canary_untyped.gd" <<'EOF'
extends Node

var speed = 5
EOF
        run_case "$name" fail 0 "a script with an untyped variable (an error in this project)" 'canary_untyped\.gd'
    else
        echo ""
        echo "[skipped] ${name}: project.godot no longer makes untyped declarations an error"
        record SKIP "$name" "not tested: project.godot does not set untyped_declaration=2"
    fi

    # --- 4. scene that points at a missing file ------------------------------
    name="scene_missing_file"
    new_case "$name"
    write_file "$WORK/$name/src/core/canary_missing_link.tscn" <<'EOF'
[gd_scene format=3]

[ext_resource type="Script" path="res://src/core/canary_does_not_exist.gd" id="1_gone"]

[node name="Canary" type="Node"]
script = ExtResource("1_gone")
EOF
    run_case "$name" fail 0 "a scene that uses a file which does not exist" \
        'canary_missing_link\.tscn|canary_does_not_exist\.gd'

    # --- 5. scene with a node type that does not exist -----------------------
    # A typing mistake, or a node type of a plugin that is not installed. Godot
    # only prints a WARNING and puts a placeholder node there. (Old Godot 3
    # names such as "Sprite" would not do as a test: Godot 4 still accepts them
    # and quietly uses the new type.)
    name="scene_unknown_node_type"
    new_case "$name"
    write_file "$WORK/$name/src/core/canary_unknown_node.tscn" <<'EOF'
[gd_scene format=3]

[node name="Canary" type="Node2D"]

[node name="CanaryStrangeNode" type="CanaryNoSuchNodeType" parent="."]
EOF
    run_case "$name" fail 0 "a scene with a node type that does not exist" \
        'CanaryStrangeNode'

    # --- 6. main scene that crashes when the game starts ----------------------
    name="runtime_error"
    new_case "$name"
    write_file "$WORK/$name/src/main/main.gd" <<'EOF'
extends Node


func _ready() -> void:
	var missing: Node = get_node_or_null("CanaryNoSuchNode")
	missing.queue_free()
EOF
    run_case "$name" fail 0 "a main scene whose script errors as soon as the game starts" 'main\.gd'

    # --- 7. script that asks for a node which is not in the scene --------------
    # Godot prints "ERROR: Node not found" for this and carries on, without any
    # SCRIPT ERROR, so the check must know that line by itself.
    name="node_not_found"
    new_case "$name"
    write_file "$WORK/$name/src/main/main.gd" <<'EOF'
extends Node

@onready var gone: Node = $CanaryNoSuchNode


func _ready() -> void:
	print("self-test project: main scene started")
EOF
    run_case "$name" fail 0 "a script that uses a node which is not in the scene" 'CanaryNoSuchNode'

    # --- 8. script that asks for an input action nobody defined ----------------
    name="missing_input_action"
    new_case "$name"
    write_file "$WORK/$name/src/main/main.gd" <<'EOF'
extends Node


func _process(_delta: float) -> void:
	if Input.is_action_pressed("canary_no_such_action"):
		print("never printed")
EOF
    run_case "$name" fail 0 "a script that reads an input action project.godot does not define" \
        'canary_no_such_action'

    # --- 9. any other engine error line (strict mode, as on GitHub) ------------
    name="other_engine_error"
    new_case "$name"
    write_file "$WORK/$name/src/main/main.gd" <<'EOF'
extends Node


func _ready() -> void:
	push_error("canary plain engine error")
EOF
    run_case "$name" fail 1 "an engine error line the check has no rule for (caught by strict mode)" \
        'canary plain engine error'

    # --- 10. image file that is not an image ----------------------------------
    name="broken_image"
    new_case "$name"
    write_file "$WORK/$name/assets/sprites/player/canary_broken.png" <<'EOF'
this is plain text, not a PNG image
EOF
    run_case "$name" fail 0 "a .png file that is not really an image" 'canary_broken\.png'

    # --- 11. file that exists in the project but not in the exported game ------
    # Godot does not pack .txt files. In the editor the game finds the file on
    # disk (steps 1 to 3 pass); the exported game does not (step 4 must fail).
    name="missing_in_export"
    new_case "$name"
    add_export_preset "$WORK/$name" || exit 2
    write_file "$WORK/$name/data/canary_notes.txt" <<'EOF'
a text file that the game reads, but that Godot leaves out of the export
EOF
    write_file "$WORK/$name/src/main/main.gd" <<'EOF'
extends Node


func _ready() -> void:
	var notes: FileAccess = FileAccess.open("res://data/canary_notes.txt", FileAccess.READ)
	print("canary notes: ", notes.get_as_text().strip_edges())
EOF
    run_case "$name" fail 0 "a file the game reads that is left out of the exported game" \
        'exported game printed' 'main\.gd' '!FAIL - smoke run' '!FAIL - load check' '!FAIL - import'

    # --- verdict ------------------------------------------------------------------
    echo ""
    echo "----------------------------------------------------------------------"
    echo "Summary"
    printf '%s' "$SUMMARY"
    echo ""
    if [ "$CASES_WRONG" -eq 0 ]; then
        echo "RESULT: PASS - the engine check passed the healthy project and caught all ${CASES_BROKEN} deliberately broken ones."
        exit 0
    fi
    echo "RESULT: FAIL - ${CASES_WRONG} of ${CASES_RUN} cases went wrong. The engine check (tools/godot_check.sh)"
    echo "cannot be trusted until this is fixed; the game project itself may be fine."
    exit 1
}

main
