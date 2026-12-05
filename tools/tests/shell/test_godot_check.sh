#!/usr/bin/env bash
# Tests tools/godot_check.sh with a stand-in for Godot (fake_godot.sh) in a
# throwaway project. The log lines the stand-in prints are worded like the
# lines of Godot 4.7.2.
# shellcheck source=/dev/null
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

make_sandbox
# The system is "Linux" unless a test says otherwise (FAKE_UNAME=...).
install_fake_uname

# Spaces in every path on purpose.
PROJ="$WORK/my game"
ENGINE="$WORK/fake engine/godot"
LOGS="$WORK/log files"
SAY="$WORK/engine_says"
install_fake fake_godot.sh godot "$WORK/fake engine"
mkdir -p "$PROJ/tools"
cp "$REPO_ROOT/tools/godot_check.sh" "$REPO_ROOT/tools/godot_check_runner.gd" "$PROJ/tools/"
printf 'config_version=5\n' >"$PROJ/project.godot"
printf '4.7.2-stable\n' >"$PROJ/.godot-version"

write_presets() {
    cat >"$PROJ/export_presets.cfg" <<'EOF'
[preset.0]

name="Windows Desktop"
platform="Windows Desktop"
export_path="builds/windows/game.exe"

[preset.0.options]

binary_format/embed_pck=false

[preset.1]

name="Linux"
platform="Linux"
export_path="builds/linux/game.x86_64"

[preset.1.options]

binary_format/embed_pck=false
EOF
}
write_presets

# engine_reset: the stand-in is a healthy Godot again.
engine_reset() {
    rm -rf "$SAY"
    mkdir -p "$SAY"
}

# engine_prints <step> <<'EOF' ... EOF: what the stand-in prints in that step.
engine_prints() {
    cat >"$SAY/$1.log"
}

# engine_exits <step> <exit code>
engine_exits() {
    printf '%s\n' "$2" >"$SAY/$1.rc"
}

# run_check [NAME=value ...]: runs the engine check of the test project.
run_check() {
    rm -rf "$LOGS"
    run_in "$PROJ" env PATH="$SANDBOX_PATH" GODOT="$ENGINE" FAKE_GODOT_DIR="$SAY" \
        GODOT_CHECK_LOG_DIR="$LOGS" ${1+"$@"} bash tools/godot_check.sh
}

all_exist() {
    local file
    for file in "$@"; do
        [ -e "$file" ] || return 1
    done
}

# --- a healthy project ---------------------------------------------------------
engine_reset
mkdir -p "$WORK/else where/sub"
cp "$ENGINE" "$WORK/else where/my godot"
run_in "$WORK/else where/sub" env PATH="$SANDBOX_PATH" GODOT="../my godot" FAKE_GODOT_DIR="$SAY" \
    GODOT_CHECK_LOG_DIR="rel logs" GODOT_CHECK_FRAMES=7 bash "$PROJ/tools/godot_check.sh"
expect "healthy project: all four steps pass" 0 \
    '^\[1/4\] Import' '^\[2/4\] Load check' '^\[3/4\] Smoke run.* 7 frames' '^\[4/4\] Export check' \
    'PASS - loaded 1 script\(s\), 1 scene\(s\), 0 resource\(s\)' \
    'Export preset: "Linux"' 'PASS - exported with the preset "Linux" and started from the pack' \
    '^RESULT: PASS - Godot imported the project, loaded every file, started the game,$' \
    'exported it and started the exported game' \
    'Godot version : 4\.7\.2\.stable\.official' '!FAIL' '!Note: [0-9]' '!WARNING' '!^::'
RELATIVE_LOGS="$WORK/else where/sub/rel logs"
cat >"$WORK/calls_expected.txt" <<EOF
cwd=$PROJ args=--version
cwd=$PROJ args=--headless --path . --import
cwd=$PROJ args=--headless --path . --script tools/godot_check_runner.gd
cwd=$PROJ args=--headless --path . --quit-after 7
cwd=$PROJ args=--headless --path . --export-pack Linux $RELATIVE_LOGS/exported_game/game.pck
cwd=$RELATIVE_LOGS/exported_game args=--headless --main-pack game.pck --quit-after 7
EOF
check "started from another folder with a relative GODOT: exact Godot calls and folders" \
    cmp "$WORK/calls_expected.txt" "$SAY/calls.log"
check "the logs of every step are kept in the (relative) log folder" all_exist \
    "$RELATIVE_LOGS/1_import.log" "$RELATIVE_LOGS/2_load_check.log" "$RELATIVE_LOGS/3_smoke_run.log" \
    "$RELATIVE_LOGS/4_export.log" "$RELATIVE_LOGS/4_exported_game.log"
check "the exported pack and the scratch file are removed again" \
    not all_exist "$RELATIVE_LOGS/exported_game" "$RELATIVE_LOGS/.cleaned.tmp"

# --- the default log folder ------------------------------------------------------
engine_reset
run_in "$PROJ" env PATH="$SANDBOX_PATH" GODOT="$ENGINE" FAKE_GODOT_DIR="$SAY" bash tools/godot_check.sh
expect "without GODOT_CHECK_LOG_DIR a temp folder is used" 0 \
    "Log files     : $TMPDIR/godot-check\\..* \\(deleted again when every check passes\\)"
check "that temp folder is gone after a pass" is_empty_dir "$TMPDIR"
engine_prints smoke <<'EOF'
SCRIPT ERROR: Invalid call. Nonexistent function 'explode' in base 'Node'.
          at: _ready (res://src/main/main.gd:9)
EOF
run_in "$PROJ" env PATH="$SANDBOX_PATH" GODOT="$ENGINE" FAKE_GODOT_DIR="$SAY" bash tools/godot_check.sh
expect "after a failure the temp folder is named in the verdict" 1 "^RESULT: FAIL .* full logs: $TMPDIR/godot-check\\."
check "... and kept, with the logs in it" all_exist "$TMPDIR"/godot-check.*/3_smoke_run.log
rm -rf "$TMPDIR"/godot-check.*

# --- engine lines that must NOT fail the check ---------------------------------------
engine_reset
for step in import load smoke export packrun; do
    engine_prints "$step" <<'EOF'
WARNING: 3 ObjectDB instances were leaked at exit (run with `--verbose` for details).
     at: cleanup (core/object/object.cpp:2536)
ERROR: 2 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
GODOT_CHECK_DONE: scripts=1 scenes=1 resources=0 failed=0
EOF
done
run_check GODOT_CHECK_STRICT=1
expect "shutdown noise is ignored in every step, also in strict mode" 0 'RESULT: PASS' '!Note: [0-9]' '!FAIL'

engine_reset
engine_prints import <<'EOF'
SCRIPT ERROR: Parse Error: Could not find type "ItemData" in the current scope.
          at: GDScript::reload (res://src/autoload/game_state.gd:4)
ERROR: Failed to load script "res://src/autoload/game_state.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:46)
ERROR: Error importing CSV translation: 'fr' is not a recognized locale.
   at: import (editor/import/resource_importer_csv_translation.cpp:120)
EOF
run_check GODOT_CHECK_STRICT=1
expect "script errors and the CSV note during the import are only a note, also in strict mode" 0 \
    'Note: 3 other engine error line\(s\) were printed during the import' 'NOT counted' \
    'Error importing CSV translation' 'RESULT: PASS' '!FAIL'

engine_reset
engine_prints smoke <<'EOF'
Loaded 3 items. Last message was: no ERROR: Failed loading resource: here
  SCRIPT ERROR: this line is indented text printed by the game
EOF
run_check GODOT_CHECK_STRICT=1
expect "text of the game that only mentions errors is not counted" 0 'RESULT: PASS' '!FAIL' '!Note: [0-9]'

# --- strict mode ---------------------------------------------------------------------
engine_reset
engine_prints smoke <<'EOF'
ERROR: Condition "!is_inside_tree()" is true. Returning: Transform2D()
   at: get_global_transform (scene/main/canvas_item.cpp:1012)
EOF
run_check
expect "an unknown engine error is a note by default, and says that GitHub counts it" 0 \
    'Note: 1 other engine error line\(s\) were printed' 'GitHub counts them \(it runs with GODOT_CHECK_STRICT=1\)' \
    'is_inside_tree' 'at: get_global_transform' 'RESULT: PASS'
run_check GODOT_CHECK_STRICT=1
expect "... and a failure in strict mode" 1 \
    '1 other engine error line\(s\), counted as failures because GODOT_CHECK_STRICT=1' 'is_inside_tree' \
    'FAIL - smoke run' '^RESULT: FAIL - 1 of 4 Godot checks failed'

engine_reset
engine_prints packrun <<'EOF'
ERROR: Condition "!is_inside_tree()" is true. Returning: Transform2D()
   at: get_global_transform (scene/main/canvas_item.cpp:1012)
EOF
run_check GODOT_CHECK_STRICT=1
expect "strict mode also judges the exported game" 1 'FAIL - export check' '!FAIL - smoke run'

# --- step 1: import --------------------------------------------------------------------
engine_reset
engine_prints import <<'EOF'
ERROR: Error loading image: 'res://assets/sprites/player/bad.png'.
   at: load_image (core/io/image_loader.cpp:102)
ERROR: Error importing 'res://assets/sprites/player/bad.png'.
   at: _reimport_file (editor/file_system/editor_file_system.cpp:3093)
EOF
run_check
expect "a file that cannot be imported fails step 1" 1 \
    'Godot could not import 1 file\(s\)' "Error importing 'res://assets/sprites/player/bad.png'" \
    'How to fix' 'FAIL - import' '^RESULT: FAIL - 1 of 4'

engine_reset
engine_prints import <<'EOF'
Invalid project path specified: "nowhere", aborting.
EOF
engine_exits import 1
run_check
expect "Godot stopping with an error code while importing fails step 1" 1 \
    'exit code 1 while importing' 'Last lines of the log' 'Invalid project path' 'FAIL - import'

# --- step 2: load check ------------------------------------------------------------------
engine_reset
engine_prints load <<'EOF'
SCRIPT ERROR: Parse Error: Function "pritn()" not found in base self.
          at: GDScript::reload (res://src/main/main.gd:9)
ERROR: Failed to load script "res://src/main/main.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:46)
GODOT_CHECK_FAIL: res://src/main/main.gd - this script has an error (the reason is printed above)
GODOT_CHECK_DONE: scripts=1 scenes=1 resources=0 failed=1
EOF
engine_exits load 1
run_check
expect "a script that does not parse fails step 2, with file and line" 1 \
    'Godot reported 3 error line\(s\) while loading' 'SCRIPT ERROR: Parse Error: Function "pritn\(\)" not found' \
    'at: GDScript::reload \(res://src/main/main.gd:9\)' 'GODOT_CHECK_FAIL: res://src/main/main.gd' \
    'How to fix' 'FAIL - load check' '!^::'
run_check GITHUB_ACTIONS=true
expect "on GitHub the error lines become annotations with file and line" 1 \
    '^::error file=src/main/main.gd,line=9,title=Godot load check::SCRIPT ERROR: Parse Error: Function "pritn\(\)" not found in base self\.$' \
    '^::error title=Godot load check::ERROR: Failed to load script "res://src/main/main.gd" with error "Parse error"\.$'

engine_reset
engine_prints load <<'EOF'
SCRIPT ERROR: Parse Error: Variable "speed" has no static type. (Warning treated as error.)
          at: GDScript::reload (res://src/entities/player/player.gd:5)
GODOT_CHECK_DONE: scripts=2 scenes=1 resources=0 failed=0
EOF
run_check
expect "an error line fails step 2 even when Godot's exit code is 0" 1 \
    'Warning treated as error' 'player.gd:5' 'FAIL - load check'

engine_reset
engine_prints load <<'EOF'
ERROR: Resource file not found: res://src/entities/player/player_old.gd (expected type: Script)
   at: _load (core/io/resource_loader.cpp:325)
ERROR: res://src/entities/player/player.tscn:3 - Parse Error: [ext_resource] referenced non-existent resource at: res://src/entities/player/player_old.gd.
   at: _printerr (scene/resources/resource_format_text.cpp:41)
ERROR: Failed loading resource: res://src/entities/player/player.tscn.
   at: _load (core/io/resource_loader.cpp:317)
ERROR: Unable to open file: res://.godot/imported/player_walk.png-0123456789abcdef.ctex.
   at: _load_data (scene/resources/compressed_texture.cpp:45)
ERROR: Attempt to open script 'res://src/core/gone.gd' resulted in error 'File not found'.
ERROR: No loader found for resource: res://data/items/sword.tres (expected type: Resource)
ERROR: Cannot open file 'res://data/items/shield.tres'.
ERROR: Parse Error: Expected '='. [Resource file res://data/items/bow.tres:7]
SCRIPT ERROR: Compile Error: Identifier not found: GameState
          at: GDScript::reload (res://src/ui/hud.gd:12)
WARNING: Node Enemy of type Slimee cannot be created. A placeholder will be created instead.
     at: instantiate (scene/resources/packed_scene.cpp:284)
GODOT_CHECK_DONE: scripts=1 scenes=2 resources=0 failed=0
EOF
run_check
expect "missing files, broken resources and unknown node types fail step 2" 1 \
    'Godot reported 10 error line\(s\)' 'Resource file not found' 'referenced non-existent resource' \
    'Failed loading resource: res://src/entities/player/player.tscn' 'Unable to open file' \
    'Attempt to open script' 'No loader found for resource' "Cannot open file 'res://data/items/shield.tres'" \
    'Resource file res://data/items/bow\.tres:7' 'Compile Error: Identifier not found: GameState' \
    'Node Enemy of type Slimee cannot be created'

engine_reset
engine_prints load <<'EOF'
GODOT_CHECK: loading every script, scene and resource of the project ...
EOF
run_check
expect "a load check that never reports its end fails step 2" 1 \
    'did not run to the end' 'Last lines of the log' 'FAIL - load check'

engine_reset
printf '\033[1;35mSCRIPT ERROR:\033[0;95m Parse Error: Unexpected "Indent" in class body.\033[0m\r\n\033[0;90m          at: GDScript::reload (res://src/main/main.gd:3)\033[0m\r\nGODOT_CHECK_DONE: scripts=1 scenes=1 resources=0 failed=0\r\n' | engine_prints load
run_check
expect "colour codes and Windows line endings in the log do not hide an error" 1 \
    '^      SCRIPT ERROR: Parse Error: Unexpected "Indent" in class body\.$' 'main\.gd:3\)$'

engine_reset
number=1
while [ "$number" -le 55 ]; do
    printf 'SCRIPT ERROR: Parse Error: Problem number %s.\n          at: GDScript::reload (res://src/core/file_%s.gd:%s)\n' "$number" "$number" "$number"
    number=$((number + 1))
done | engine_prints load
run_check GITHUB_ACTIONS=true
expect "a flood of errors is cut after 40 blocks" 1 \
    'Problem number 40\.' 'and 15 more of the same kind' '!Problem number 41\.'
check "... and after 10 annotations on GitHub" [ "$(grep -c '^::error' "$OUT")" -eq 10 ]

# --- step 3: smoke run -------------------------------------------------------------------
engine_reset
engine_prints smoke <<'EOF'
SCRIPT ERROR: Invalid call. Nonexistent function 'explode' in base 'Node'.
          at: _ready (res://src/main/main.gd:9)
          GDScript backtrace (most recent call first):
              [0] _ready (res://src/main/main.gd:9)
ERROR: Node not found: "HealthBar" (relative to "/root/Main").
   at: get_node (scene/main/node.cpp:1976)
ERROR: Error calling from signal 'pressed' to callable: 'Node(main.gd)::_on_start': Method not found.
   at: emit_signalp (core/object/object.cpp:1310)
ERROR: The InputMap action "jump" doesn't exist.
   at: is_action_pressed (core/input/input.cpp:386)
ERROR: Failed to instantiate an autoload, can't load from path: res://src/autoload/game_state.gd.
   at: start (main/main.cpp:4530)
ERROR: Failed loading scene: res://src/main/main.tscn.
   at: start (main/main.cpp:4860)
SHADER ERROR: 'COLOUR' : undeclared identifier
EOF
run_check
expect "errors of the running game fail step 3, each with its location lines" 1 \
    'The game printed 7 error line\(s\) while starting' "Nonexistent function 'explode'" \
    'GDScript backtrace' '\[0\] _ready \(res://src/main/main.gd:9\)' 'Node not found: "HealthBar"' \
    "Error calling from signal 'pressed'" 'The InputMap action "jump"' 'Failed to instantiate an autoload' \
    'Failed loading scene: res://src/main/main\.tscn' \
    'SHADER ERROR' 'FAIL - smoke run' '!FAIL - load check' '!FAIL - export check'

engine_reset
engine_prints smoke <<'EOF'
Error: Can't run project: no main scene defined in the project.
EOF
engine_exits smoke 1
run_check
expect "a game that stops with an error code fails step 3" 1 \
    'The game stopped with exit code 1' 'no main scene defined' 'Main Scene' 'FAIL - smoke run'

# --- step 4: export ----------------------------------------------------------------------
engine_reset
engine_prints export <<'EOF'
ERROR: Cannot export project with preset "Linux" due to configuration errors:
   at: _fs_changed (editor/editor_node.cpp:1189)
ERROR: Project export for preset "Linux" failed.
   at: _fs_changed (editor/editor_node.cpp:1211)
EOF
engine_exits export 1
: >"$SAY/export.nopack"
run_check
expect "an export that fails fails step 4" 1 \
    'could not export the project with the preset "Linux" \(exit code 1\)' 'Error lines of the export' \
    'Project export for preset "Linux" failed' 'Export PCK/ZIP' \
    'FAIL - export check' '^RESULT: FAIL - 1 of 4'
check "... and the game is not started from a pack that was never written" not has "$SAY/calls.log" 'main-pack'

engine_reset
: >"$SAY/export.nopack"
run_check
expect "an export that writes no pack fails step 4, whatever the exit code says" 1 \
    'could not export the project' 'FAIL - export check'

engine_reset
engine_prints packrun <<'EOF'
SCRIPT ERROR: Attempt to call function 'get_as_text' in base 'null instance' on a null instance.
          at: _ready (res://src/main/main.gd:6)
EOF
run_check
expect "a game that works in the editor but not from the pack fails step 4 only" 1 \
    'The exported game printed 1 error line\(s\) while starting' 'main\.gd:6' \
    'Godot does not pack \.txt or \.cfg files' 'FAIL - export check' \
    '!FAIL - smoke run' '!FAIL - load check' '!FAIL - import' '^RESULT: FAIL - 1 of 4'

engine_reset
run_check FAKE_UNAME=Darwin
expect "no preset for this system: the first preset is used" 0 'Export preset: "Windows Desktop"' 'RESULT: PASS'
run_check FAKE_UNAME=MINGW64_NT-10.0-19045
expect "on Windows the Windows preset is used" 0 'Export preset: "Windows Desktop"'
run_check FAKE_UNAME=Darwin GODOT_CHECK_EXPORT_PRESET=Linux
expect "GODOT_CHECK_EXPORT_PRESET picks the preset" 0 'Export preset: "Linux"'
run_check "GODOT_CHECK_EXPORT_PRESET=No Such Preset"
expect "an unknown preset name fails step 4 and lists the presets" 1 \
    'has no preset' '^ +"Windows Desktop"$' '^ +"Linux"$' 'FAIL - export check'

awk '{ printf "%s\r\n", $0 }' "$PROJ/export_presets.cfg" >"$WORK/presets_crlf.cfg"
cp "$WORK/presets_crlf.cfg" "$PROJ/export_presets.cfg"
run_check
expect "a preset file with Windows line endings is read the same way" 0 'Export preset: "Linux"'

printf '; no presets in here\n' >"$PROJ/export_presets.cfg"
run_check
expect "a preset file without any preset fails step 4" 1 'holds no export preset' 'FAIL - export check'

rm "$PROJ/export_presets.cfg"
engine_reset
run_check
expect "without export_presets.cfg step 4 is skipped and says how to switch it on" 0 \
    'SKIPPED - this project has no export presets yet' 'Project > Export' \
    '^RESULT: PASS - Godot imported the project, loaded every file and started the game\.$' \
    'The export check was skipped'
check "... and Godot is not asked to export" not has "$SAY/calls.log" 'export-pack'
write_presets

# --- time limit ----------------------------------------------------------------------------
engine_reset
printf '30\n' >"$SAY/import.hang"
run_check GODOT_CHECK_TIMEOUT=2
expect "a Godot that hangs is stopped after the time limit" 1 \
    'did not finish within 2 seconds' 'GODOT_CHECK_TIMEOUT=1200' 'FAIL - import' '^RESULT: FAIL - 1 of 4'

# A "timeout" program that does not work like GNU timeout (Windows has one).
NO_TIMEOUT="$WORK/no_timeout_bin"
mkdir -p "$NO_TIMEOUT"
printf '#!/bin/sh\nexit 1\n' >"$NO_TIMEOUT/timeout"
cp "$NO_TIMEOUT/timeout" "$NO_TIMEOUT/gtimeout"
chmod +x "$NO_TIMEOUT/timeout" "$NO_TIMEOUT/gtimeout"
engine_reset
printf '30\n' >"$SAY/load.hang"
STARTED=$SECONDS
run_check PATH="$NO_TIMEOUT:$SANDBOX_PATH" GODOT_CHECK_TIMEOUT=2
expect "without a usable timeout program the built-in time limit stops Godot" 1 \
    'no "timeout" command on this computer' 'did not finish within 2 seconds' 'FAIL - load check' \
    '^RESULT: FAIL - 1 of 4'
check "... without waiting for the hanging Godot" [ $((SECONDS - STARTED)) -lt 15 ]

# --- which Godot ---------------------------------------------------------------------------
engine_reset
run_check FAKE_GODOT_VERSION=4.6.1.stable.official.1234abcde GITHUB_ACTIONS=true
expect "another Godot version than .godot-version is a warning, not a failure" 0 \
    'WARNING: this is Godot 4\.6\.1\.stable\.official\.1234abcde, but the project expects 4\.7\.2-stable' \
    '^::warning title=Godot version::' 'RESULT: PASS'
run_check FAKE_GODOT_VERSION=4.7.2.stable.custom_build
expect "a self-built Godot of the right version gives no warning" 0 'RESULT: PASS' '!WARNING'

engine_prints version <<'EOF'
error while loading shared libraries: libfontconfig.so.1: cannot open shared object file
EOF
engine_exits version 127
run_check
expect "a Godot that cannot start is 'cannot run' (exit code 2), with what it printed" 2 \
    'CANNOT RUN' 'could not be started' 'libfontconfig'

engine_reset
run_in "$PROJ" env PATH="$SANDBOX_PATH" bash tools/godot_check.sh
expect "no Godot on this computer: exit code 2 and how to get it" 2 \
    'CANNOT RUN - Godot was not found on this computer' 'GODOT="/path/to/Godot_v4\.7\.2-stable' \
    'releases/tag/4\.7\.2-stable'

run_check GODOT=/nonexistent/godot
expect "GODOT naming a missing file: exit code 2" 2 'GODOT is set to "/nonexistent/godot", but there is no such program'

cp "$ENGINE" "$WORK/not_runnable_godot"
chmod -x "$WORK/not_runnable_godot"
run_check GODOT="$WORK/not_runnable_godot"
expect "GODOT naming a file that may not run: exit code 2 and the chmod hint" 2 'chmod \+x'

install_fake fake_godot.sh godot4
run_in "$PROJ" env PATH="$SANDBOX_PATH" FAKE_GODOT_DIR="$SAY" GODOT_CHECK_LOG_DIR="$LOGS" bash tools/godot_check.sh
expect "a program called godot4 on the PATH is found" 0 'Godot program : godot4' 'RESULT: PASS'
rm "$FAKE_BIN/godot4"

# --- settings, options, missing files --------------------------------------------------------
run_check GODOT_CHECK_TIMEOUT=abc
expect "a GODOT_CHECK_TIMEOUT that is no number: exit code 2" 2 'GODOT_CHECK_TIMEOUT must be a whole number'
run_check GODOT_CHECK_FRAMES=0
expect "GODOT_CHECK_FRAMES=0: exit code 2" 2 'GODOT_CHECK_FRAMES must be a whole number'

run env PATH="$SANDBOX_PATH" bash "$PROJ/tools/godot_check.sh" --help
expect "--help" 0 '^Usage: tools/godot_check.sh' 'GODOT_CHECK_STRICT' 'GODOT_CHECK_EXPORT_PRESET'
run env PATH="$SANDBOX_PATH" bash "$PROJ/tools/godot_check.sh" --bogus
expect "an unknown option: exit code 2" 2 'unknown option "--bogus"'

# The search of the logs itself failing must never look like a pass.
BROKEN_AWK="$WORK/broken_awk_bin"
mkdir -p "$BROKEN_AWK"
printf '#!/bin/sh\necho "awk: syntax error" >&2\nexit 2\n' >"$BROKEN_AWK/awk"
chmod +x "$BROKEN_AWK/awk"
engine_reset
run_check PATH="$BROKEN_AWK:$SANDBOX_PATH"
expect "when the log search itself breaks, the check stops as 'could not run'" 2 \
    'INTERNAL ERROR' '!RESULT: PASS'

mv "$PROJ/.godot-version" "$WORK/godot-version.saved"
run_check
expect "a missing .godot-version is only a note" 0 '\.godot-version is missing or empty' 'RESULT: PASS'
mv "$WORK/godot-version.saved" "$PROJ/.godot-version"

rm "$PROJ/tools/godot_check_runner.gd"
run_check
expect "a missing runner file: exit code 2" 2 'CANNOT RUN - project.godot or tools/godot_check_runner.gd is missing'

finish
