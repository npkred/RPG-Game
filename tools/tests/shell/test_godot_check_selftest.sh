#!/usr/bin/env bash
# Tests tools/godot_check_selftest.sh: with a stand-in for Godot that prints
# what the real Godot printed for each deliberately broken test project
# (fake_godot_reads_project.sh), every case must come out as expected.
# shellcheck source=/dev/null
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

make_sandbox
ENGINE_DIR="$WORK/fake engine"
install_fake fake_godot.sh fake_godot.sh "$ENGINE_DIR"
install_fake fake_godot_reads_project.sh godot "$ENGINE_DIR"
SELFTEST="$REPO_ROOT/tools/godot_check_selftest.sh"

# run_selftest [NAME=value ...]
run_selftest() {
    run_in "$WORK" env PATH="$SANDBOX_PATH" GODOT="$ENGINE_DIR/godot" ${1+"$@"} bash "$SELFTEST"
}

run_selftest GODOT_CHECK_LOG_DIR="$WORK/kept logs"
expect "with a Godot that reports the broken projects, every case is caught" 0 \
    'healthy_project +healthy project passed' \
    'OK +script_syntax_error +caught' 'OK +scene_missing_file +caught' 'OK +scene_unknown_node_type +caught' \
    'OK +runtime_error +caught' 'OK +node_not_found +caught' 'OK +missing_input_action +caught' \
    'OK +other_engine_error +caught' 'OK +broken_image +caught' 'OK +missing_in_export +caught' \
    '^RESULT: PASS - the engine check passed the healthy project and caught all [0-9]+ deliberately broken ones\.$' \
    '!WRONG'
check "its test projects are deleted afterwards" is_empty_dir "$TMPDIR"
check "the logs of every case are kept below GODOT_CHECK_LOG_DIR" \
    [ -f "$WORK/kept logs/selftest/broken_image/1_import.log" ]

run_selftest FAKE_GODOT_BLIND=1
expect "with a Godot that reports nothing, the self-test fails and says why" 1 \
    'WRONG - the check PASSED a project that is broken on purpose' \
    'WRONG +script_syntax_error +NOT caught' 'WRONG +missing_in_export +NOT caught' \
    '^RESULT: FAIL - [0-9]+ of [0-9]+ cases went wrong' 'the game project itself may be fine'
check "... and still deletes its test projects" is_empty_dir "$TMPDIR"

run_in "$WORK" env PATH="$SANDBOX_PATH" bash "$SELFTEST"
expect "without Godot it cannot run: exit code 2" 2 'COULD NOT RUN' 'Godot was not found'

run env PATH="$SANDBOX_PATH" bash "$SELFTEST" --bogus
expect "an unknown option: exit code 2" 2 'unknown option "--bogus"'

finish
