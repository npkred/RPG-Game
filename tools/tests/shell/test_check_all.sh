#!/usr/bin/env bash
# Tests tools/check_all.sh in a throwaway project. Python (unit tests, scaffold,
# validator, gdformat, gdlint) and Godot are stand-ins, and so is the runner of
# these shell tests itself (tools/tests/shell/run_all.sh in the test project).
# shellcheck source=/dev/null
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

make_sandbox
install_fake_uname
fake_python_reset

# Spaces in every path on purpose.
PROJ="$WORK/my game"
ENGINE="$WORK/fake engine/godot"
SAY="$WORK/engine_says"
install_fake fake_godot.sh godot "$WORK/fake engine"
mkdir -p "$PROJ/tools/tests/shell" "$PROJ/src/main" "$PROJ/tests" "$SAY"
cp "$REPO_ROOT/tools/check_all.sh" "$REPO_ROOT/tools/godot_check.sh" "$REPO_ROOT/tools/godot_check_runner.gd" \
    "$REPO_ROOT/tools/godot_tests.sh" "$PROJ/tools/"
printf '[gd_scene format=3]\n' >"$PROJ/tests/run_tests.tscn"
printf 'config_version=5\n' >"$PROJ/project.godot"
printf '4.7.2-stable\n' >"$PROJ/.godot-version"
printf 'extends Node\n' >"$PROJ/src/main/main.gd"
printf '[preset.0]\n\nname="Linux"\nplatform="Linux"\n' >"$PROJ/export_presets.cfg"

# shell_tests_will <pass|fail>: what the stand-in for run_all.sh does. It also
# leaves a mark, so that a test can see whether it was started.
SHELL_TESTS_MARK="$WORK/shell_tests_were_started"
shell_tests_will() {
    {
        echo "#!/usr/bin/env bash"
        echo ": >\"$SHELL_TESTS_MARK\""
        if [ "$1" = "pass" ]; then
            echo "echo 'PASS  test_one.sh - 150 checks'"
            echo "echo 'RESULT: PASS - 6 suites, 150 checks.'"
        else
            echo "echo 'FAIL  test_one.sh - 1 of 150 checks failed'"
            echo "echo 'FAIL  a seeded failure of the shell tests'"
            echo "echo 'RESULT: FAIL - 1 of 6 suites failed.'"
            echo "exit 1"
        fi
    } >"$PROJ/tools/tests/shell/run_all.sh"
}
shell_tests_will pass

# run_all_checks [NAME=value ...] [-- <option of check_all.sh>...]
run_all_checks() {
    local settings=()
    while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do
        settings[${#settings[@]}]="$1"
        shift
    done
    if [ "$#" -gt 0 ]; then
        shift
    fi
    : >"$PYTHON_CALLS"
    rm -f "$SHELL_TESTS_MARK"
    run_in "$PROJ" env PATH="$SANDBOX_PATH" FAKE_GODOT_DIR="$SAY" GODOT_CHECK_LOG_DIR="$WORK/godot logs" \
        ${settings[@]+"${settings[@]}"} bash tools/check_all.sh ${1+"$@"}
}

# --- Python and gdtoolkit installed, no Godot (the usual case) ------------------------
install_fake fake_python.sh python3
: >"$PYTHON_CALLS"
run_in "$WORK" env PATH="$SANDBOX_PATH" bash "$PROJ/tools/check_all.sh"
expect "without Godot: four steps pass, the Godot step is skipped, the verdict is PASS" 0 \
    "^Project folder: $PROJ\$" \
    '^  => PASS +1\. Tool self-tests - Ran 12 tests; shell tests: 6 suites, 150 checks$' \
    '^  => PASS +2\. Folder layout \(scaffold --check\)$' \
    '^  => PASS +3\. Project validator - 0 errors, 0 warnings, 0 info$' \
    '^  => PASS +4\. GDScript style \(gdformat \+ gdlint\)$' \
    '^  => SKIPPED +5\. Godot engine \(import, load every file, run, export\) - Godot was not found$' \
    'GODOT="/path/to/godot" tools/check_all\.sh' \
    '^RESULT: PASS - 4 passed, 0 failed, 1 skipped \(skipped steps were NOT checked on this computer; GitHub runs them all\)\.$' \
    '!FAIL'
cat >"$WORK/calls_expected.txt" <<'EOF'
python3 version: [-c] [import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)]
python3 gdtoolkit: [-c] [import gdtoolkit.formatter, gdtoolkit.linter]
python3 unittest: [-m] [unittest] [discover] [-s] [tools/tests] [-p] [test_*.py]
python3 scaffold: [tools/scaffold.py] [--check]
python3 validator: [tools/validate_project.py]
python3 gdformat: [-m] [gdtoolkit.formatter] [--check] [src] [tests]
python3 gdlint: [-m] [gdtoolkit.linter] [src] [tests]
EOF
check "started from another folder: exactly these checks are run, in this order" \
    cmp "$WORK/calls_expected.txt" "$PYTHON_CALLS"
check "the shell tests were started too" [ -e "$SHELL_TESTS_MARK" ]
check "no temporary file is left behind" is_empty_dir "$TMPDIR"

run_all_checks -- --require-all
expect "--require-all: a step that could not run is a failure, and the verdict says so" 1 \
    '^  => SKIPPED +5\. Godot engine .* - Godot was not found \(counted as a failure because of --require-all\)$' \
    '^RESULT: FAIL - 4 passed, 0 failed, but 1 step\(s\) could not run and --require-all$' \
    'each skipped step says which program is missing'

# --- with Godot ------------------------------------------------------------------------
run_all_checks GODOT="$ENGINE" -- --require-all
expect "with Godot every step runs, and --require-all is satisfied" 0 \
    '^      \[4/4\] Export check' '^      RESULT: PASS - Godot imported the project' \
    '^  => PASS +5\. Godot engine' '^RESULT: PASS - all 5 steps passed\.$' '!SKIPPED'
expect "... and step 5 also runs the game tests" 0 \
    '^      Game tests \(tools/godot_tests\.sh\)$' '^      RESULT: PASS - 1 passed, 0 failed\.$'

printf '%s\n' '  FAIL  test_chest_gives_the_sword' '        - walking into the chest opens it' \
    'GAME TESTS: 0 passed, 1 failed' >"$SAY/tests.log"
run_all_checks GODOT="$ENGINE"
expect "a failing game test fails step 5 and says which test" 1 \
    'walking into the chest opens it' '^  => FAIL +5\. Godot engine .* - a game test failed$'
rm "$SAY/tests.log"

cat >"$SAY/smoke.log" <<'EOF'
SCRIPT ERROR: Invalid call. Nonexistent function 'explode' in base 'Node'.
          at: _ready (res://src/main/main.gd:9)
EOF
run_all_checks GODOT="$ENGINE"
expect "a failing Godot step fails the whole check and shows Godot's error" 1 \
    "Nonexistent function 'explode'" '^  => FAIL +5\. Godot engine \(import, load every file, run, export\)$' \
    '^RESULT: FAIL - 4 passed, 1 failed, 0 skipped\. Scroll up'
rm "$SAY/smoke.log"

run_all_checks GODOT=/nonexistent/godot
expect "a GODOT that does not exist is a failure, not a silent skip" 1 \
    'there is no such program' '^  => FAIL +5\. Godot engine .* - Godot could not be started$'

# --- every step fails: all of them still run and each says how to fix it ----------------
fake_python python3 unittest 1
fake_python_prints python3 unittest <<'EOF'
FAIL: test_seeded (test_validate_project.SeededTests)
AssertionError: a seeded failure of the unit tests
Ran 12 tests in 0.010s

FAILED (failures=1)
EOF
shell_tests_will fail
fake_python python3 scaffold 1
fake_python_prints python3 scaffold <<'EOF'
ERROR: docs/PROJECT_STRUCTURE.md is out of date.
  fix: run python3 tools/scaffold.py
EOF
fake_python python3 validator 1
fake_python_prints python3 validator <<'EOF'
ERROR [NAME001] assets/Loose File.png
  fix: rename it to loose_file.png
Summary: 1 error, 0 warnings, 0 info - checked 10 files in 5 folders.
RESULT: FAIL
EOF
fake_python python3 gdformat 1
fake_python_prints python3 gdformat <<'EOF'
would reformat src/main/main.gd
1 file would be reformatted, 0 files would be left unchanged.
EOF
fake_python python3 gdlint 1
fake_python_prints python3 gdlint <<'EOF'
src/main/main.gd:4: Error: Function name "BadName" is not valid (function-name)
Failure: 1 problem found
EOF
printf '30\n' >"$SAY/import.hang"
run_all_checks GODOT="$ENGINE" GODOT_CHECK_TIMEOUT=1
expect "five broken steps: every step runs and is reported" 1 \
    '^  => FAIL +1\. Tool self-tests$' '^  => FAIL +2\. Folder layout' '^  => FAIL +3\. Project validator$' \
    '^  => FAIL +4\. GDScript style' '^  => FAIL +5\. Godot engine' \
    '^RESULT: FAIL - 0 passed, 5 failed, 0 skipped\. Scroll up: each failed step says what is wrong'
expect "... with the output of each failed check and what to do about it" 1 \
    'a seeded failure of the unit tests' 'a seeded failure of the shell tests' \
    'the check tools themselves are broken, not your game' \
    'docs/PROJECT_STRUCTURE\.md is out of date' 'ERROR \[NAME001\] assets/Loose File\.png' \
    '^      would reformat src/main/main\.gd$' 'tidiness only and cannot break the game' \
    'How to fix: run   python3 -m gdtoolkit\.formatter src tests   \(it rewrites the files for you\)' \
    'function-name' 'How to fix: each line above names file:line and the rule' \
    'did not finish within 1 seconds'
rm "$SAY/import.hang"
fake_python_reset

# --- step 1: both halves must pass ---------------------------------------------------------
run_all_checks
expect "failing shell tests fail step 1 although the unit tests pass" 1 \
    'a seeded failure of the shell tests' 'RESULT: FAIL - 1 of 6 suites failed' '^  => FAIL +1\. Tool self-tests$' \
    '^RESULT: FAIL - 3 passed, 1 failed, 1 skipped'
shell_tests_will pass
fake_python python3 unittest 1
run_all_checks
expect "failing unit tests fail step 1 although the shell tests pass" 1 '^  => FAIL +1\. Tool self-tests$'
check "... and the shell tests are still run" [ -e "$SHELL_TESTS_MARK" ]
fake_python_reset

mv "$PROJ/tools/tests/shell/run_all.sh" "$WORK/run_all.sh.saved"
run_all_checks
expect "a missing tools/tests/shell/run_all.sh fails step 1 and says how to get it back" 1 \
    'The file tools/tests/shell/run_all\.sh is missing' 'git checkout -- tools/tests/shell' \
    '^  => FAIL +1\. Tool self-tests$'
mv "$WORK/run_all.sh.saved" "$PROJ/tools/tests/shell/run_all.sh"

run_all_checks FAKE_UNAME=MINGW64_NT-10.0-19045
expect "on Windows the shell tests are left out, with a remark, and step 1 still counts" 0 \
    'left out on this Windows computer\. GitHub runs them' '^  => PASS +1\. Tool self-tests - Ran 12 tests$'
check "... they are really not started there" [ ! -e "$SHELL_TESTS_MARK" ]

# --- step 3: warnings of a passing validator are shown ---------------------------------------
fake_python_prints python3 validator <<'EOF'
WARNING [CLASS002] src/core/warn_me.gd (line 1)
  class_name "bad_class_name" should be written in PascalCase.
Summary: 0 errors, 1 warning, 0 info - checked 10 files in 5 folders.
RESULT: PASS
EOF
run_all_checks
expect "warnings of the validator are shown although the step passes" 0 \
    '^      WARNING \[CLASS002\] src/core/warn_me\.gd' '^  => PASS +3\. Project validator - 0 errors, 1 warning, 0 info$'
fake_python_reset

# --- step 4: a syntax error is not untidiness -------------------------------------------------
fake_python python3 gdformat 1
fake_python_prints python3 gdformat <<'EOF'
src/main/main.gd:

func broken(:
            ^

Unexpected token Token('COLON', ':') at line 4, column 13.
EOF
run_all_checks
expect "a script that gdformat cannot read is reported as a syntax error" 1 \
    'gdformat could not read a script: it has a syntax error' '^      Unexpected token' \
    'Godot cannot load a script with a syntax error' 'open that script in the Godot editor' \
    'Formatting cannot repair a syntax error' 'gdlint was left out' '^  => FAIL +4\. GDScript style' \
    '!rewrites the files for you' '!tidiness only'
expect_file "... and gdlint, which would print the same error again, is not started" "$PYTHON_CALLS" \
    'python3 gdformat:' '!gdlint:'

fake_python_prints python3 gdformat <<'EOF'
src/main/main.gd:

Unexpected dedent to column 2. Expected dedent to 0
would reformat src/main/other.gd
1 file would be reformatted, 1 file would be left unchanged.
EOF
run_all_checks
expect "a syntax error next to untidy scripts: both are explained" 1 \
    'it has a syntax error' 'The scripts named in the lines "would reformat \.\.\." above are only untidy' \
    'How to fix those: run   python3 -m gdtoolkit\.formatter src tests'

fake_python_prints python3 gdformat <<'EOF'
src/main/main.gd:

No terminal matches '"' in the current parser context, at line 5 col 18
EOF
run_all_checks
expect "the other wording gdformat uses for a syntax error is recognised as well" 1 \
    'it has a syntax error' '!rewrites the files for you'
fake_python_reset

mv "$PROJ/src/main/main.gd" "$WORK/main.gd.saved"
run_all_checks GODOT="$ENGINE" -- --require-all
expect "no scripts yet: step 4 is skipped, and that never fails --require-all" 0 \
    '^  => SKIPPED +4\. GDScript style \(gdformat \+ gdlint\) - there are no \.gd files in src/ or tests/ yet$' \
    '^RESULT: PASS - 4 passed, 0 failed, 1 skipped'
mv "$WORK/main.gd.saved" "$PROJ/src/main/main.gd"

# --- which Python, which gdtoolkit ---------------------------------------------------------------
install_fake fake_python.sh python "$PROJ/.venv/bin"
run_all_checks
expect "the project's private environment .venv/ is used first" 0 '^RESULT: PASS - 4 passed'
expect_file "... for every Python step and for gdformat" "$PYTHON_CALLS" \
    '^venv unittest: ' '^venv validator: ' '^venv gdformat: ' '!^python3 (unittest|scaffold|validator|gdformat)'
rm -rf "$PROJ/.venv"

# gdtoolkit was installed into another Python than the first one found.
install_fake fake_python.sh py
fake_python python3 gdtoolkit 1
fake_python py gdformat 1
run_all_checks
expect "gdtoolkit is looked for in every Python on this computer" 1 \
    'How to fix: run   py -3 -m gdtoolkit\.formatter src tests' '^  => FAIL +4\. GDScript style'
expect_file "... the validator keeps the first Python" "$PYTHON_CALLS" \
    '^python3 validator: ' '^py gdformat: \[-3\] \[-m\] \[gdtoolkit\.formatter\] \[--check\] \[src\] \[tests\]$'
rm "$FAKE_BIN/py"
fake_python_reset

install_fake fake_python.sh gdformat
install_fake fake_python.sh gdlint
fake_python python3 gdtoolkit 1
fake_python gdformat gdformat 1
run_all_checks
expect "the commands gdformat and gdlint are used when no Python has gdtoolkit" 1 \
    'How to fix: run   gdformat src tests ' '^  => FAIL +4\. GDScript style'
expect_file "... with the same folders" "$PYTHON_CALLS" \
    '^gdformat gdformat: \[--check\] \[src\] \[tests\]$' '^gdlint gdlint: \[src\] \[tests\]$'
rm "$FAKE_BIN/gdformat" "$FAKE_BIN/gdlint"

run_all_checks
expect "without gdtoolkit step 4 is skipped and says how to install it" 0 \
    'gdtoolkit \(gdformat \+ gdlint\) is not installed' 'tools/setup_dev\.sh   \(Windows: tools\\setup_dev\.bat\)' \
    '^  => SKIPPED +4\. GDScript style \(gdformat \+ gdlint\) - gdtoolkit is not installed$' \
    '^RESULT: PASS - 3 passed, 0 failed, 2 skipped'
fake_python_reset

# --- nothing installed ---------------------------------------------------------------------------
rm "$FAKE_BIN/python3"
run_all_checks
expect "nothing installed: no step can run, and that is never called PASS" 1 \
    'Python 3 was not found\. Install it from https://www\.python\.org/downloads/' \
    '^  => SKIPPED +1\. Tool self-tests - Python 3 is not installed$' \
    '^  => SKIPPED +3\. Project validator - Python 3 is not installed$' \
    '^  => SKIPPED +4\. .* - gdtoolkit is not installed$' '^  => SKIPPED +5\. .* - Godot was not found$' \
    '^RESULT: NOT CHECKED - not a single check could run on this computer' \
    'GitHub still runs every check after a push' '!RESULT: PASS' '!RESULT: FAIL'
check "... not even the shell tests are started" [ ! -e "$SHELL_TESTS_MARK" ]

# --- options ---------------------------------------------------------------------------------------
run env PATH="$SANDBOX_PATH" bash "$PROJ/tools/check_all.sh" --help
expect "--help" 0 '^Usage: tools/check_all\.sh \[--require-all\]' '--require-all'
run env PATH="$SANDBOX_PATH" bash "$PROJ/tools/check_all.sh" --bogus
expect "an unknown option: exit code 2" 2 'unknown option "--bogus"' '^Usage: '
run env PATH="$SANDBOX_PATH" TMPDIR="$WORK/no such folder" bash "$PROJ/tools/check_all.sh"
expect "a temporary folder that cannot be used: exit code 2" 2 'cannot create a temporary file'

finish
