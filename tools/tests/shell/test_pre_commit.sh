#!/usr/bin/env bash
# Tests the git hook .githooks/pre-commit in throwaway git projects. Real git
# runs the hook; Python, the project validator, gdformat and gdlint are
# stand-ins (fake_python.sh) that answer what a test tells them to answer.
# shellcheck source=/dev/null
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

make_sandbox dash
fake_python_reset

# new_project <folder>: an empty git project with the hook switched on.
new_project() {
    mkdir -p "$1/.githooks" "$1/tools" "$1/src/core" "$1/tests" "$1/assets/sprites" "$1/data" \
        "$1/docs" "$1/raw_assets" "$1/addons/some_plugin"
    cp "$REPO_ROOT/.githooks/pre-commit" "$1/.githooks/pre-commit"
    chmod +x "$1/.githooks/pre-commit"
    # The hook only looks whether this file is there; the stand-in "runs" it.
    echo "# stand-in" >"$1/tools/validate_project.py"
    echo ".venv/" >"$1/.gitignore"
    (
        cd "$1" && git init -q . && git config user.email "tester@example.invalid" \
            && git config user.name "Tester" && git config commit.gpgsign false \
            && git config core.hooksPath .githooks
    ) >/dev/null 2>&1
}

# script <file>...: writes a small GDScript file (the stand-ins never read it).
script() {
    local file
    for file in "$@"; do
        mkdir -p "$(dirname "$R/$file")"
        printf 'extends Node\n' >"$R/$file"
    done
}

# stage <file>...   and   commit [<git commit option>...]
stage() {
    (cd "$R" && git add -- "$@") >/dev/null 2>&1
}
commit() {
    : >"$PYTHON_CALLS"
    run_in "$R" env PATH="$SANDBOX_PATH" git commit -q -m "test commit" ${1+"$@"}
}

# commits: how many commits the project has.
commits() {
    (cd "$R" && git rev-list --count HEAD 2>/dev/null) || echo 0
}

R="$WORK/my project"
new_project "$R"
install_fake fake_python.sh python3

# --- a clean commit ----------------------------------------------------------------
script "src/core/my script.gd" src/world/caves/deep.gd tests/test_thing.gd
stage .
commit
expect "the very first commit of a healthy project goes through" 0 \
    '^\[pre-commit\] OK - project check passed\.$' '!NOTE' '!NOTICE' '!WARNING' '!STOPPED'
check "... and is really made" [ "$(commits)" -eq 1 ]
expect_file "the validator checks the whole project, quietly" "$PYTHON_CALLS" \
    '^python3 validator: \[tools/validate_project\.py\] \[--quiet\]$'
expect_file "gdformat and gdlint get exactly the staged scripts (a name with a space stays one name)" \
    "$PYTHON_CALLS" \
    '^python3 gdformat: \[-m\] \[gdtoolkit\.formatter\] \[--check\] \[src/core/my script\.gd\] \[src/world/caves/deep\.gd\] \[tests/test_thing\.gd\]$' \
    '^python3 gdlint: \[-m\] \[gdtoolkit\.linter\] \[src/core/my script\.gd\] \[src/world/caves/deep\.gd\] \[tests/test_thing\.gd\]$'

# --- which scripts are looked at ----------------------------------------------------
script raw_assets/sketch.gd docs/example.gd tools/helper.gd addons/some_plugin/plugin.gd
stage .
commit
expect "scripts outside src/ and tests/ are committed without a style check" 0 'OK - project check passed\.$'
expect_file "... gdformat and gdlint are not even started for them" "$PYTHON_CALLS" '!gdformat' '!gdlint' '!gdtoolkit'

script src/core/staged.gd src/core/not_staged.gd
stage src/core/staged.gd
(cd "$R" && git rm -q --cached "src/core/my script.gd" && rm "src/core/my script.gd")
commit
expect_file "only scripts that are added or changed in this commit are looked at" "$PYTHON_CALLS" \
    '^python3 gdformat: \[-m\] \[gdtoolkit\.formatter\] \[--check\] \[src/core/staged\.gd\]$'
stage .
commit

# --- the project validator decides -------------------------------------------------
BEFORE="$(commits)"
fake_python python3 validator 1
fake_python_prints python3 validator <<'EOF'
ERROR [NAME001] assets/sprites/Bad Name.png
  fix: rename it to bad_name.png
RESULT: FAIL - 1 error
EOF
script src/core/another.gd
stage .
commit
expect "a problem found by the validator stops the commit and says what to do" 1 \
    '^ERROR \[NAME001\] assets/sprites/Bad Name\.png$' 'The project check found problems' \
    'COMMIT STOPPED - nothing was committed and none of your work is lost' \
    'python3 tools/validate_project\.py   or   tools/check_all\.sh' 'git commit --no-verify' '!OK - '
check "... no commit was made" [ "$(commits)" -eq "$BEFORE" ]

fake_python python3 validator 2
fake_python_prints python3 validator <<'EOF'
CANNOT RUN: tools/project_layout.json is not valid JSON
EOF
commit
expect "a validator that cannot run stops the commit too, with its own wording" 1 \
    'CANNOT RUN: tools/project_layout\.json' 'The project check itself could not run' 'COMMIT STOPPED'
fake_python_reset

# --- style never stops a commit (formatting cannot break the game) -------------------
fake_python python3 gdformat 1
fake_python_prints python3 gdformat <<'EOF'
would reformat src/core/another.gd
1 file would be reformatted, 0 files would be left unchanged.
EOF
fake_python python3 gdlint 1
fake_python_prints python3 gdlint <<'EOF'
src/core/another.gd:4: Error: Function name "BadName" is not valid (function-name)
Failure: 1 problem found
EOF
commit
expect "untidy scripts are a note, the commit goes ahead" 0 \
    '^would reformat src/core/another\.gd$' 'NOTE: some scripts are not formatted the standard way' \
    'This does NOT stop the commit: formatting cannot break the game' \
    'run   python3 -m gdtoolkit\.formatter <file>' \
    'function-name' 'NOTE: gdlint has style remarks' \
    '^\[pre-commit\] OK - project check passed \(with tidiness notes, see above\)\.$' '!STOPPED' '!WARNING'
check "... and is really made" [ "$(commits)" -eq $((BEFORE + 1)) ]
fake_python_reset

# A script that gdformat cannot read at all is not a matter of tidiness.
script src/core/broken.gd
stage .
fake_python python3 gdformat 1
fake_python_prints python3 gdformat <<'EOF'
src/core/broken.gd:

func broken(:
            ^

Unexpected token Token('COLON', ':') at line 4, column 13.
EOF
commit
expect "a script with a syntax error gets a warning instead of a tidiness note" 0 \
    '^Unexpected token' 'WARNING: gdformat could not read a script' 'syntax error' \
    'Godot editor' 'This does NOT stop the commit' \
    '^\[pre-commit\] OK - project check passed, BUT a script could not be read \(see the WARNING above\)\.$' \
    '!not formatted the standard way' '!rewrites the file' '!cannot break the game'
expect_file "... and gdlint, which would print the same error again, is left out" "$PYTHON_CALLS" \
    'python3 gdformat:' '!gdlint'

script src/core/broken_two.gd
stage .
fake_python_prints python3 gdformat <<'EOF'
src/core/broken_two.gd:

No terminal matches '"' in the current parser context, at line 5 col 18
EOF
commit
expect "the other wording gdformat uses for a syntax error is recognised as well" 0 \
    'WARNING: gdformat could not read a script' '!not formatted the standard way'
fake_python_reset

# --- files on disk that differ from the commit ---------------------------------------
script src/core/changed_later.gd
stage .
echo "# changed after git add" >>"$R/src/core/changed_later.gd"
commit
expect "a file changed again after 'git add' is named: the commit holds the older version" 0 \
    'NOTE: these files were changed again after they were added to the commit' \
    '^\[pre-commit\] +src/core/changed_later\.gd$' "'git add' them and commit again" 'OK - project check passed'
commit -a
expect "'git commit -a' takes the newest version, so there is nothing to note" 0 '!NOTE' 'OK - project check passed\.$'

for number in 1 2 3 4 5 6 7; do
    echo "x" >"$R/assets/sprites/new_$number.png"
done
echo "x" >"$R/data/new_item.tres"
echo "x" >"$R/addons/some_plugin/new_file.gd"
echo "x" >"$R/docs/notes.md"
echo "x" >"$R/raw_assets/sketch.psd"
echo "more" >>"$R/docs/example.gd"
stage docs/example.gd
commit
expect "new files in the game folders that are not in the commit are named, five at most" 0 \
    'NOTE: these new files in the game folders are NOT part of this commit' \
    '^\[pre-commit\] +addons/some_plugin/new_file\.gd$' '^\[pre-commit\] +assets/sprites/new_4\.png$' \
    '^\[pre-commit\] +\.\.\. and 4 more$' 'otherwise the game works on your computer only' \
    '!new_5\.png' '!docs/notes\.md' '!raw_assets/sketch\.psd' 'OK - project check passed'

# --- the same result in every shell ---------------------------------------------------
echo "more" >>"$R/src/core/staged.gd"
stage src/core/staged.gd
echo "again" >>"$R/src/core/staged.gd"
run_in "$R" env PATH="$SANDBOX_PATH" bash --posix .githooks/pre-commit
cp "$OUT" "$WORK/hook_bash_posix.txt"
expect "the hook runs under 'bash --posix'" 0 'changed again' 'NOT part of this commit' 'OK - project check passed'
if [ -e "$BIN/dash" ]; then
    run_in "$R" env PATH="$SANDBOX_PATH" dash .githooks/pre-commit
    check "... and prints exactly the same under dash" cmp "$WORK/hook_bash_posix.txt" "$OUT"
else
    skip "... and prints exactly the same under dash" "dash is not installed here"
fi
stage .
commit

# --- started from a sub-folder ---------------------------------------------------------
echo "more" >>"$R/docs/notes.md"
stage docs/notes.md
: >"$PYTHON_CALLS"
run_in "$R/src/core" env PATH="$SANDBOX_PATH" git commit -q -m "from a sub-folder"
expect "a commit made inside a sub-folder is checked from the project folder" 0 \
    'OK - project check passed\.$' '!NOTICE'

# --- which Python, which gdtoolkit ------------------------------------------------------
commit_a_script() {
    echo "# more" >>"$R/src/core/staged.gd"
    stage src/core/staged.gd
    commit
}

install_fake fake_python.sh python "$R/.venv/bin"
commit_a_script
expect_file "the project's private environment .venv/ is used first" "$PYTHON_CALLS" \
    '^venv validator: ' '^venv gdformat: ' '!^python3 '
rm -rf "$R/.venv"

# "python3" is only a placeholder that cannot start (as on a fresh Windows).
install_fake fake_python.sh python
fake_python python3 version 1
commit_a_script
expect "a python3 that does not start is passed over" 0 'OK - project check passed\.$'
expect_file "... and 'python' is used instead" "$PYTHON_CALLS" '^python validator: ' '^python gdformat: '
fake_python_reset
rm "$FAKE_BIN/python"

# gdtoolkit was installed into another Python than the first one found.
install_fake fake_python.sh py
fake_python python3 gdtoolkit 1
fake_python py gdformat 1
commit_a_script
expect "gdtoolkit is looked for in every Python on this computer" 0 \
    'run   py -3 -m gdtoolkit\.formatter <file>' '!NOTICE'
expect_file "... the validator keeps the first Python, gdformat uses the one that has gdtoolkit" "$PYTHON_CALLS" \
    '^python3 validator: ' '^py gdformat: \[-3\] \[-m\] \[gdtoolkit\.formatter\] \[--check\] \[src/core/staged\.gd\]$' \
    '^py gdlint: \[-3\] \[-m\] \[gdtoolkit\.linter\] \[src/core/staged\.gd\]$'
fake_python_reset
rm "$FAKE_BIN/py"

# No Python has gdtoolkit, but the commands gdformat and gdlint exist.
install_fake fake_python.sh gdformat
install_fake fake_python.sh gdlint
fake_python python3 gdtoolkit 1
commit_a_script
expect_file "the commands gdformat and gdlint are used when no Python has gdtoolkit" "$PYTHON_CALLS" \
    '^gdformat gdformat: \[--check\] \[src/core/staged\.gd\]$' '^gdlint gdlint: \[src/core/staged\.gd\]$'
rm "$FAKE_BIN/gdformat" "$FAKE_BIN/gdlint"

commit_a_script
expect "without gdtoolkit the scripts are committed with a notice" 0 \
    'NOTICE: gdtoolkit is not installed' 'tools/setup_dev\.sh   \(Windows: tools\\setup_dev\.bat\)' \
    'OK - project check passed\.$'
echo "more" >>"$R/docs/notes.md"
stage docs/notes.md
commit
expect "... and a commit without scripts does not mention gdtoolkit at all" 0 '!gdtoolkit' 'OK - project check passed\.$'
fake_python_reset

# --- nothing to check with ---------------------------------------------------------------
mv "$R/tools/validate_project.py" "$WORK/validate_project.py.saved"
commit_a_script
expect "without the validator file the commit goes ahead with a notice" 0 \
    'NOTICE: tools/validate_project\.py is missing' '!OK - '
mv "$WORK/validate_project.py.saved" "$R/tools/validate_project.py"

rm "$FAKE_BIN/python3"
BEFORE="$(commits)"
commit_a_script
expect "without Python the commit goes ahead with a notice" 0 \
    'NOTICE: Python 3 was not found, so the project check was skipped' 'GitHub will run the checks' \
    'python\.org/downloads' '!OK - '
check "... and is really made" [ "$(commits)" -eq $((BEFORE + 1)) ]

finish
