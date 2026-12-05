#!/bin/sh
# =============================================================================
# Stand-in for Python (and for the commands gdformat / gdlint) in the shell
# tests. It runs no Python at all: it recognises the handful of calls that the
# project's scripts make, writes each call into a log and answers with the
# exit code and the text a test asked for.
#
# A test copies this file into its sandbox under the name the script under
# test looks for: python3, python, py, gdformat or gdlint (lib.sh:
# install_fake). The copy inside a private environment (.venv/bin/python,
# made by the "venv" action below) goes by the name "venv".
#
# The folder $FAKE_PYTHON_DIR steers it (lib.sh: fake_python, fake_python_prints):
#     <name>.<action>.rc    exit code of that action (default: 0)
#     <name>.<action>.out   text to print instead of the usual text
#     <name>.<action>.err   text to print as an error message (on stderr)
#     calls.log             one line per call: <name> <action>: [arg] [arg] ...
#
# Actions, told apart by the arguments:
#     version      -c "import sys; ... sys.version_info ..."   is this Python 3.8+?
#     gdtoolkit    -c "import gdtoolkit..."                     is gdtoolkit installed?
#     unittest     -m unittest ...
#     scaffold     tools/scaffold.py ...
#     validator    tools/validate_project.py ...
#     gdformat     -m gdtoolkit.formatter ...    (or started as "gdformat")
#     gdlint       -m gdtoolkit.linter ...       (or started as "gdlint")
#     pip_version  -m pip --version
#     pip_install  -m pip install ...
#     venv         -m venv [--clear] <folder>    creates <folder>/bin/python as
#                  another copy of this file, also when the exit code is not 0
#                  (a real Python leaves such a half-made folder behind, too)
#     other        anything else
# =============================================================================

dir="${FAKE_PYTHON_DIR:?fake_python.sh needs FAKE_PYTHON_DIR}"

name="$(basename "$0")"
case "$0" in
    */.venv/* | .venv/*) name="venv" ;;
esac

action="other"
case "$name" in
    gdformat) action="gdformat" ;;
    gdlint) action="gdlint" ;;
    *)
        case " $* " in
            *"sys.version_info"*) action="version" ;;
            *"import gdtoolkit"*) action="gdtoolkit" ;;
            *" -m unittest "*) action="unittest" ;;
            *" tools/scaffold.py "*) action="scaffold" ;;
            *" tools/validate_project.py "*) action="validator" ;;
            *" -m gdtoolkit.formatter "*) action="gdformat" ;;
            *" -m gdtoolkit.linter "*) action="gdlint" ;;
            *" -m pip --version "*) action="pip_version" ;;
            *" -m pip install "*) action="pip_install" ;;
            *" -m venv "*) action="venv" ;;
        esac
        ;;
esac

{
    printf '%s %s:' "$name" "$action"
    for argument in "$@"; do
        printf ' [%s]' "$argument"
    done
    printf '\n'
} >>"$dir/calls.log"

if [ "$action" = "venv" ]; then
    # The folder is the last argument.
    for argument in "$@"; do
        target="$argument"
    done
    case " $* " in
        *" --clear "*) rm -rf "$target" ;;
    esac
    mkdir -p "$target/bin"
    cp "$0" "$target/bin/python"
    chmod +x "$target/bin/python"
fi

if [ -f "$dir/$name.$action.out" ]; then
    cat "$dir/$name.$action.out"
else
    case "$action" in
        unittest)
            echo "Ran 12 tests in 0.010s"
            echo ""
            echo "OK"
            ;;
        scaffold) echo "OK - the folder layout is complete." ;;
        validator)
            echo "Summary: 0 errors, 0 warnings, 0 info - checked 10 files in 5 folders."
            echo "RESULT: PASS - no problems found."
            ;;
        gdformat) echo "1 file would be left unchanged" ;;
        gdlint) echo "Success: no problems found" ;;
    esac
fi

if [ -f "$dir/$name.$action.err" ]; then
    cat "$dir/$name.$action.err" >&2
fi

status=0
if [ -f "$dir/$name.$action.rc" ]; then
    status="$(cat "$dir/$name.$action.rc")"
fi
exit "$status"
