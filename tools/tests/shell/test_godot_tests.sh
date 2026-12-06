#!/usr/bin/env bash
# Tests tools/godot_tests.sh (the game tests runner) with a stand-in for Godot
# (fake_godot.sh) in a throwaway project. The stand-in prints what a test of
# this suite tells it to print instead of really playing the game.
# shellcheck source=/dev/null
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

make_sandbox

# Spaces in every path on purpose.
PROJ="$WORK/my game"
ENGINE="$WORK/fake engine/godot"
LOGS="$WORK/log files"
SAY="$WORK/engine_says"
install_fake fake_godot.sh godot "$WORK/fake engine"
mkdir -p "$PROJ/tools" "$PROJ/tests"
cp "$REPO_ROOT/tools/godot_tests.sh" "$PROJ/tools/"
printf 'config_version=5\n' >"$PROJ/project.godot"
printf '[gd_scene format=3]\n' >"$PROJ/tests/run_tests.tscn"

# engine_reset: the stand-in is a healthy Godot again.
engine_reset() {
    rm -rf "$SAY"
    mkdir -p "$SAY"
}

# engine_prints_tests <<'TEXT' ... TEXT: what the stand-in prints for the tests.
engine_prints_tests() {
    cat >"$SAY/tests.log"
}

# engine_exits_tests <exit code>: how the stand-in ends the test run.
engine_exits_tests() {
    printf '%s\n' "$1" >"$SAY/tests.rc"
}

# run_tests [NAME=value ...]: runs the game tests of the test project.
run_tests() {
    rm -rf "$LOGS"
    run_in "$PROJ" env PATH="$SANDBOX_PATH" GODOT="$ENGINE" FAKE_GODOT_DIR="$SAY" \
        GODOT_TESTS_LOG_DIR="$LOGS" ${1+"$@"} bash tools/godot_tests.sh
}

# --- healthy ---------------------------------------------------------------------------
engine_reset
run_tests
expect "every test passes: PASS lines and a PASS verdict" 0 \
    '^  PASS  test_example$' '^RESULT: PASS - 1 passed, 0 failed\.$' '!FAIL'
printf 'cwd=%s args=%s\n' \
    "$PROJ" "--headless --path . --import" \
    "$PROJ" "--headless --path . --fixed-fps 60 res://tests/run_tests.tscn" \
    >"$WORK/calls_expected.txt"
check "it imports first, then runs the test scene headless at a fixed 60 frames per second" \
    cmp "$WORK/calls_expected.txt" "$SAY/calls.log"

engine_reset
run_in "$PROJ" env PATH="$SANDBOX_PATH" GODOT="$ENGINE" FAKE_GODOT_DIR="$SAY" bash tools/godot_tests.sh
expect "without a log folder setting it uses a temporary one" 0 '^RESULT: PASS'
check "... and removes it again after passing" [ -z "$(ls "$TMPDIR")" ]

# --- failures ----------------------------------------------------------------------------
engine_reset
engine_prints_tests <<'TEXT'
Game tests (tests/run_tests.tscn)
  PASS  test_walks
  FAIL  test_chest_gives_the_sword
        - walking into the chest opens it
GAME TESTS: 1 passed, 1 failed
TEXT
engine_exits_tests 1
run_tests
expect "a failing test fails the run and shows what did not work" 1 \
    '^  FAIL  test_chest_gives_the_sword$' '^        - walking into the chest opens it$' \
    '^RESULT: FAIL - 1 passed, 1 failed\.' "Logs: $LOGS"
check "... and keeps the log files" [ -f "$LOGS/tests_run.log" ]

engine_reset
engine_prints_tests <<'TEXT'
  PASS  test_walks
SCRIPT ERROR: Invalid call. Nonexistent function 'explode' in base 'Node2D'.
   at: _ready (res://src/entities/enemies/wisp.gd:12)
GAME TESTS: 1 passed, 0 failed
TEXT
run_tests
expect "a script error fails the run even when every test passed" 1 \
    'printed engine errors' "SCRIPT ERROR: Invalid call\. Nonexistent function 'explode'" \
    'at: _ready \(res://src/entities/enemies/wisp\.gd:12\)' '^RESULT: FAIL - every test passed, but'

engine_reset
engine_prints_tests <<'TEXT'
  PASS  test_walks
USER ERROR: Game: cannot load the room res://src/world/missing_top.tscn
GAME TESTS: 1 passed, 0 failed
TEXT
run_tests
expect "an error printed by the game's own scripts (push_error) fails the run" 1 \
    'USER ERROR: Game: cannot load the room' '^RESULT: FAIL'

engine_reset
engine_prints_tests <<'TEXT'
  PASS  test_walks
GAME TESTS: 1 passed, 0 failed
ERROR: 2 resources still in use at exit (run with --verbose for details).
TEXT
run_tests
expect "the harmless shutdown note about resources in use does not fail the run" 0 '^RESULT: PASS'

engine_reset
engine_prints_tests <<'TEXT'
  PASS  test_walks
TEXT
engine_exits_tests 139
run_tests
expect "a crash before the end fails the run and shows the last lines" 1 \
    'stopped before its end \(exit code 139\)' '    \|   PASS  test_walks' '^RESULT: FAIL'

engine_reset
engine_exits_tests 3
run_tests
expect "every test passed but Godot ended with an error code: the run fails" 1 \
    'ended with exit code 3'

engine_reset
printf '30\n' >"$SAY/tests.hang"
run_tests GODOT_TESTS_TIMEOUT=2
expect "tests that never finish are stopped after the time limit" 1 \
    'did not finish within 2 seconds' '^RESULT: FAIL'

engine_reset
esc="$(printf '\033')"
printf '  PASS  test_walks\r\n%s[1;32mGAME TESTS: 1 passed, 0 failed%s[0m\r\n' "$esc" "$esc" \
    >"$SAY/tests.log"
run_tests
expect "Windows line endings and colour codes in Godot's output are understood" 0 \
    '^RESULT: PASS - 1 passed, 0 failed\.$'

# --- cannot run ------------------------------------------------------------------------
engine_reset
run_in "$PROJ" env PATH="$SANDBOX_PATH" FAKE_GODOT_DIR="$SAY" bash tools/godot_tests.sh
expect "no Godot on this computer: exit code 2 and how to fix it" 2 \
    'CANNOT RUN - Godot was not found' 'GODOT="/path/to/'

run_tests GODOT="$WORK/nowhere/godot"
expect "GODOT names a program that does not exist: exit code 2" 2 'there is no such program'

run_tests GODOT_TESTS_TIMEOUT=soon
expect "a time limit that is not a number is refused" 2 'must be a whole number'

run_in "$PROJ" env PATH="$SANDBOX_PATH" GODOT="$ENGINE" FAKE_GODOT_DIR="$SAY" \
    bash tools/godot_tests.sh --verbose
expect "an unknown option is refused" 2 'unknown option "--verbose"'

rm "$PROJ/tests/run_tests.tscn"
run_tests
expect "a missing test scene: exit code 2" 2 'tests/run_tests\.tscn is missing'

finish
