#!/usr/bin/env bash
# Tests tools/setup_dev.sh in throwaway git projects. Python, pip and "venv"
# are stand-ins (fake_python.sh): nothing is downloaded or installed.
# shellcheck source=/dev/null
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

make_sandbox
fake_python_reset

# new_project <folder>: a git project with the setup script and a hook file.
new_project() {
    mkdir -p "$1/tools" "$1/.githooks"
    cp "$REPO_ROOT/tools/setup_dev.sh" "$REPO_ROOT/tools/requirements.txt" "$1/tools/"
    cp "$REPO_ROOT/.githooks/pre-commit" "$1/.githooks/"
    chmod -x "$1/.githooks/pre-commit"
    (cd "$1" && git init -q .) >/dev/null 2>&1
}

# run_setup: the full setup, started in the project folder $R.
run_setup() {
    : >"$PYTHON_CALLS"
    run_in "$R" env PATH="$SANDBOX_PATH" bash tools/setup_dev.sh
}

hooks_path() {
    (cd "$R" && git config --local core.hooksPath)
}

PIP_INSTALL='\[-m\] \[pip\] \[install\] \[--quiet\] \[--disable-pip-version-check\] \[-r\] \[tools/requirements\.txt\]$'

# --- the git hook only --------------------------------------------------------------
R="$WORK/my project"
new_project "$R"
install_fake fake_python.sh python3
: >"$PYTHON_CALLS"
run_in "$WORK" env PATH="$SANDBOX_PATH" bash "$R/tools/setup_dev.sh" --hooks-only
expect "--hooks-only, started from another folder: switches the hook on and installs nothing" 0 \
    'OK: git now runs \.githooks/pre-commit before every commit' 'SKIPPED because of --hooks-only' \
    '^Setup finished\.$'
check "... git is told to use .githooks" [ "$(hooks_path)" = ".githooks" ]
check "... the hook file may now be started as a program" [ -x "$R/.githooks/pre-commit" ]
check "... Python is not even looked for" [ ! -s "$PYTHON_CALLS" ]
echo "# stand-in" >"$R/tools/validate_project.py"
(cd "$R" && git add . && git config user.email "tester@example.invalid" && git config user.name "Tester") \
    >/dev/null 2>&1
run_in "$R" env PATH="$SANDBOX_PATH" git commit -q -m "first commit"
expect "... and git really runs the hook at the next commit" 0 '^\[pre-commit\] OK - project check passed'

# --- pip can install directly ---------------------------------------------------------
run_setup
expect "pip works: the tools are installed and proven to start" 0 \
    'OK: installed with pip\.' 'Verified: gdformat and gdlint start \(python3 -m gdtoolkit\.formatter\)' \
    '^Setup finished\. Check the whole project any time with:  tools/check_all\.sh$' '!FAILED'
expect_file "... with the pinned list tools/requirements.txt" "$PYTHON_CALLS" "^python3 pip_install: $PIP_INSTALL"
check "... no private environment is made" [ ! -e "$R/.venv" ]
run_setup
expect "running it a second time is harmless" 0 'Verified: gdformat and gdlint start'

# --- pip is not allowed to install: private environment .venv/ ------------------------
fake_python python3 pip_install 1
fake_python_complains python3 pip_install <<'EOF'
error: externally-managed-environment
EOF
run_setup
expect "pip refuses (macOS, newer Linux): a private environment is made instead" 0 \
    'creating a private environment in \.venv/ instead' 'OK: installed into \.venv/\.' \
    'Verified: gdformat and gdlint start \(\.venv/bin/python -m gdtoolkit\.formatter\)' '^Setup finished\.' \
    '!FAILED' '!externally-managed'
expect_file "... made by this Python, and the tools go into it" "$PYTHON_CALLS" \
    '^python3 venv: \[-m\] \[venv\] \[--clear\] \[\.venv\]$' "^venv pip_install: $PIP_INSTALL"

run_setup
expect "an existing, complete .venv/ is used again" 0 \
    "OK: installed into the project's private environment \\(\\.venv/\\)" 'Verified: .*\.venv/bin/python'
expect_file "... without asking the other Python to install or to make a new one" "$PYTHON_CALLS" \
    "^venv pip_install: $PIP_INSTALL" '!^python3 pip_install' '!^python3 venv'

# --- a half-made .venv/ (Python is there, pip is not) ---------------------------------
fake_python venv pip_version 1
run_setup
expect "a half-made .venv/ is thrown away and made again" 0 \
    'The private environment \.venv/ from an earlier run is incomplete' 'so it is removed' \
    'OK: installed into \.venv/\.' 'Verified: .*\.venv/bin/python' '!FAILED'
expect_file "... from scratch" "$PYTHON_CALLS" '^python3 venv: \[-m\] \[venv\] \[--clear\] \[\.venv\]$'

fake_python_reset
fake_python venv pip_version 1
run_setup
expect "a half-made .venv/ is removed when pip can now install directly" 0 \
    'The private environment \.venv/ from an earlier run is incomplete' 'OK: installed with pip\.' \
    'Verified: gdformat and gdlint start \(python3 -m gdtoolkit\.formatter\)'
check "... so that the check tools do not pick up its Python" [ ! -e "$R/.venv" ]

# --- this Python can make no private environment either (Debian, Ubuntu, WSL) -----------
fake_python_reset
fake_python python3 pip_install 1
fake_python_complains python3 pip_install <<'EOF'
/usr/bin/python3: No module named pip
EOF
fake_python python3 venv 1
fake_python_complains python3 venv <<'EOF'
The virtual environment was not created successfully because ensurepip is not available.
EOF
run_setup
expect "neither pip nor venv works: the real fix is named, not the internet" 1 \
    'FAILED: the Python tools could not be installed' 'sudo apt install python3-venv python3-pip' \
    'What pip said at the first try' '\| /usr/bin/python3: No module named pip' \
    'The git check and the project validator work without these tools' '!internet' '!Verified' '!Setup finished'
check "... and no half-made .venv/ is left behind" [ ! -e "$R/.venv" ]
check "... the git hook is switched on all the same" [ "$(hooks_path)" = ".githooks" ]

# --- the download fails ------------------------------------------------------------------
fake_python_reset
fake_python python3 pip_install 1
fake_python venv pip_install 1
run_setup
expect "pip fails inside the private environment too: check the internet connection" 1 \
    'FAILED: the Python tools could not be installed' 'Check your internet connection' '!apt install'

fake_python_reset
rm -rf "$R/.venv"
fake_python python3 gdtoolkit 1
run_setup
expect "tools that were installed but do not start are a failure" 1 \
    'OK: installed with pip' 'FAILED: gdtoolkit was installed but cannot be started' '!Setup finished'
fake_python_reset

# --- nothing to work with ------------------------------------------------------------------
rm "$FAKE_BIN/python3"
R="$WORK/second project"
new_project "$R"
run_setup
expect "without Python the hook is switched on and the tools are skipped" 0 \
    'OK: git now runs' 'SKIPPED: Python 3 was not found' 'python\.org/downloads' \
    '^Setup finished \(without the Python tools\)\.$'
check "... git is told to use .githooks" [ "$(hooks_path)" = ".githooks" ]

mkdir -p "$WORK/from a zip file/tools"
cp "$REPO_ROOT/tools/setup_dev.sh" "$WORK/from a zip file/tools/"
run_in "$WORK/from a zip file" env PATH="$SANDBOX_PATH" GIT_CEILING_DIRECTORIES="$WORK" bash tools/setup_dev.sh
expect "a folder that is no git project: explained, nothing changed" 1 \
    'FAILED: this folder is not a git repository' 'git clone'

run env PATH="$SANDBOX_PATH" bash "$R/tools/setup_dev.sh" --help
expect "--help" 0 '^Usage: tools/setup_dev\.sh \[--hooks-only\]'
run env PATH="$SANDBOX_PATH" bash "$R/tools/setup_dev.sh" --bogus
expect "an unknown option: exit code 2" 2 'unknown option "--bogus"'

finish
