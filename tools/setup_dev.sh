#!/usr/bin/env bash
# =============================================================================
# One-time setup for working on this project  -  tools/setup_dev.sh
# (Linux, macOS, and Git Bash on Windows. Plain Windows: tools\setup_dev.bat)
#
# Run it once after you clone the project. It is safe to run again.
#
#   1. Switches on the project's git hook (git config core.hooksPath .githooks),
#      so a quick project check runs before every commit.
#   2. Installs the Python helper tools from tools/requirements.txt
#      (gdtoolkit = gdformat + gdlint).
#
#   --hooks-only   do step 1 only (no Python packages are installed)
#
# Nothing outside this project folder is changed, except that step 2 lets pip
# install gdtoolkit for your user. If pip is not allowed to do that (common on
# macOS and newer Linux), a private environment is created in .venv/ inside the
# project instead; git ignores that folder and the check tools find it.
# =============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOKS_ONLY=0
PYTHON=()

usage() {
    cat <<'EOF'
Usage: tools/setup_dev.sh [--hooks-only]

One-time setup: switches on the git pre-commit check and installs the
Python helper tools (gdformat + gdlint). Safe to run again.

  --hooks-only   only switch on the git hook, install nothing
  -h, --help     show this help
EOF
}

python_works() {
    "$@" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)' >/dev/null 2>&1
}

find_python() {
    if python_works python3; then
        PYTHON=(python3)
    elif python_works python; then
        PYTHON=(python)
    elif python_works py -3; then
        PYTHON=(py -3)
    fi
}

has_gdtoolkit() {
    "$@" -c 'import gdtoolkit.formatter, gdtoolkit.linter' >/dev/null 2>&1
}

for arg in "$@"; do
    case "$arg" in
        --hooks-only) HOOKS_ONLY=1 ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            echo "setup_dev: unknown option \"$arg\"" >&2
            echo "" >&2
            usage >&2
            exit 2
            ;;
    esac
done

cd "$ROOT"
echo "Project setup (tools/setup_dev.sh)"
echo "Project folder: $ROOT"
echo ""

# --- 1. git hook -------------------------------------------------------------
echo "[1/2] Git pre-commit check"
if ! command -v git >/dev/null 2>&1; then
    echo "      FAILED: git is not installed. Install it from https://git-scm.com/downloads"
    echo "      and run this script again."
    exit 1
fi
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "      FAILED: this folder is not a git repository (it was probably downloaded as a"
    echo "      ZIP file). Get the project with \"git clone\" instead, then run this again."
    exit 1
fi
git config core.hooksPath .githooks
# On Linux / macOS the hook file must be allowed to run. (Git for Windows does
# not need this, and chmod does nothing harmful there.)
chmod +x .githooks/pre-commit tools/*.sh 2>/dev/null || true
echo "      OK: git now runs .githooks/pre-commit before every commit."
echo "      (Emergency exit for a single commit: git commit --no-verify)"
echo ""

# --- 2. Python helper tools --------------------------------------------------
echo "[2/2] Python helper tools (gdformat + gdlint)"
if [ "$HOOKS_ONLY" -eq 1 ]; then
    echo "      SKIPPED because of --hooks-only."
    echo ""
    echo "Setup finished."
    exit 0
fi

find_python
if [ "${#PYTHON[@]}" -eq 0 ]; then
    echo "      SKIPPED: Python 3 was not found."
    echo "      The git check still works without it, but it can only tell you so. To get the"
    echo "      real checks: install Python 3 from https://www.python.org/downloads/ (on Windows"
    echo "      tick \"Add python.exe to PATH\"), then run this script again."
    echo ""
    echo "Setup finished (without the Python tools)."
    exit 0
fi

venv_python_path() {
    # Prints the Python of the private environment .venv/, if there is one.
    if [ -x .venv/bin/python ]; then
        echo ".venv/bin/python"
    elif [ -x .venv/Scripts/python.exe ]; then
        echo ".venv/Scripts/python.exe"
    fi
}

VENV_PYTHON="$(venv_python_path)"
if [ -n "$VENV_PYTHON" ] && ! "$VENV_PYTHON" -m pip --version >/dev/null 2>&1; then
    # Left behind by an earlier run that could not finish (typical on Debian,
    # Ubuntu and WSL before the package python3-venv is installed). Nothing
    # can ever be installed into it and the check tools would still pick its
    # Python, so it is thrown away; it is made again below when it is needed.
    echo "      The private environment .venv/ from an earlier run is incomplete (it has no"
    echo "      pip), so it is removed. The tools are installed afresh now."
    rm -rf .venv
    VENV_PYTHON=""
fi

installed=0
venv_failed=0
pip_error=""
if [ -n "$VENV_PYTHON" ]; then
    # A working private environment from an earlier run exists: keep using it.
    if "$VENV_PYTHON" -m pip install --quiet --disable-pip-version-check -r tools/requirements.txt; then
        installed=1
        echo "      OK: installed into the project's private environment (.venv/)."
    fi
elif pip_error="$("${PYTHON[@]}" -m pip install --quiet --disable-pip-version-check -r tools/requirements.txt 2>&1 >/dev/null)"; then
    installed=1
    echo "      OK: installed with pip."
else
    echo "      pip could not install the tools for this Python directly (normal on macOS and"
    echo "      newer Linux); creating a private environment in .venv/ instead (inside the"
    echo "      project, ignored by git) ..."
    if "${PYTHON[@]}" -m venv --clear .venv; then
        VENV_PYTHON="$(venv_python_path)"
        if [ -n "$VENV_PYTHON" ] && "$VENV_PYTHON" -m pip install --quiet --disable-pip-version-check -r tools/requirements.txt; then
            installed=1
            echo "      OK: installed into .venv/."
        fi
    else
        # Do not leave a half-made environment behind: the check tools would
        # pick it up and fail in confusing ways.
        venv_failed=1
        VENV_PYTHON=""
        rm -rf .venv
    fi
fi

if [ "$installed" -ne 1 ]; then
    echo "      FAILED: the Python tools could not be installed (see the messages above)."
    if [ "$venv_failed" -eq 1 ]; then
        echo "      This Python can neither install packages directly nor create a private"
        echo "      environment. On Debian, Ubuntu and WSL the missing parts are installed with:"
        echo "          sudo apt install python3-venv python3-pip"
        echo "      Then run this script again."
        if [ -n "$pip_error" ]; then
            echo "      What pip said at the first try:"
            printf '%s\n' "$pip_error" | head -n 8 | sed 's/^/        | /'
        fi
    else
        echo "      Check your internet connection and run this script again."
    fi
    echo "      The git check and the project validator work without these tools; only"
    echo "      gdformat / gdlint are missing."
    exit 1
fi

# Final proof that the tools can really be started.
if [ -n "$VENV_PYTHON" ] && has_gdtoolkit "$VENV_PYTHON"; then
    echo "      Verified: gdformat and gdlint start ($VENV_PYTHON -m gdtoolkit.formatter)."
elif has_gdtoolkit "${PYTHON[@]}"; then
    echo "      Verified: gdformat and gdlint start (${PYTHON[*]} -m gdtoolkit.formatter)."
else
    echo "      FAILED: gdtoolkit was installed but cannot be started. Run this script again;"
    echo "      if it keeps failing, show this output to Claude."
    exit 1
fi

echo ""
echo "Setup finished. Check the whole project any time with:  tools/check_all.sh"
