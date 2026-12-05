@echo off
rem =============================================================================
rem One-time setup for working on this project  -  tools\setup_dev.bat  (Windows)
rem (Linux, macOS and Git Bash use tools/setup_dev.sh instead.)
rem
rem Double-click this file, or run it from a Command Prompt, once after you
rem cloned the project. It is safe to run again.
rem
rem   1. Switches on the project's git hook (git config core.hooksPath .githooks),
rem      so a quick project check runs before every commit.
rem   2. Installs the Python helper tools from tools\requirements.txt
rem      (gdtoolkit = gdformat + gdlint).
rem
rem   setup_dev.bat --hooks-only   do step 1 only, install nothing
rem   setup_dev.bat --no-pause     never wait for a key press at the end
rem
rem Nothing outside this project folder is changed, except that step 2 lets pip
rem install gdtoolkit for your Python. If pip cannot do that, a private
rem environment is created in .venv\ inside the project instead; git ignores
rem that folder and the check tools find it.
rem
rem This file must keep Windows (CRLF) line endings; .gitattributes takes care
rem of that. It deliberately uses "goto" instead of ( ) blocks so that brackets
rem in messages can never break it.
rem =============================================================================
setlocal EnableExtensions
set "HOOKS_ONLY=0"
set "NO_PAUSE=0"
set "EXIT_CODE=0"
set "PY="

:parse_args
if "%~1"=="" goto :args_done
if /i "%~1"=="--hooks-only" goto :arg_hooks_only
if /i "%~1"=="--no-pause" goto :arg_no_pause
if /i "%~1"=="--help" goto :usage
if /i "%~1"=="-h" goto :usage
if "%~1"=="/?" goto :usage
echo setup_dev: unknown option "%~1"
echo.
set "EXIT_CODE=2"
goto :usage

:arg_hooks_only
set "HOOKS_ONLY=1"
shift
goto :parse_args

:arg_no_pause
set "NO_PAUSE=1"
shift
goto :parse_args

:args_done
rem Work from the project folder (the folder above tools\), wherever this was started.
cd /d "%~dp0.."
if errorlevel 1 goto :cd_failed

echo Project setup (tools\setup_dev.bat)
echo Project folder: "%CD%"
echo.

rem --- 1. git hook -------------------------------------------------------------
echo [1/2] Git pre-commit check
where git >nul 2>nul
if errorlevel 1 goto :no_git
git rev-parse --is-inside-work-tree >nul 2>nul
if errorlevel 1 goto :not_a_repo
git config core.hooksPath .githooks
if errorlevel 1 goto :hook_failed
echo       OK: git now runs .githooks\pre-commit before every commit.
echo       Emergency exit for a single commit: git commit --no-verify
echo.

rem --- 2. Python helper tools --------------------------------------------------
echo [2/2] Python helper tools: gdformat + gdlint
if "%HOOKS_ONLY%"=="1" goto :hooks_only_done

rem Find a Python 3.8 or newer: the "py" launcher first, then python, then
rem python3. Each one is really started, because Windows ships a placeholder
rem python.exe that only opens the Microsoft Store.
py -3 -c "import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>nul
if not errorlevel 1 set "PY=py -3"
if defined PY goto :have_python
python -c "import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>nul
if not errorlevel 1 set "PY=python"
if defined PY goto :have_python
python3 -c "import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>nul
if not errorlevel 1 set "PY=python3"
if defined PY goto :have_python
goto :no_python

:have_python
rem A private environment from an earlier run exists: keep using it.
if exist ".venv\Scripts\python.exe" goto :install_into_venv
%PY% -m pip install --quiet --disable-pip-version-check -r tools\requirements.txt
if errorlevel 1 goto :make_venv
echo       OK: installed with pip.
goto :verify

:make_venv
echo       pip could not install the tools for this Python. Creating a private
echo       environment in .venv\ instead, inside the project and ignored by git ...
%PY% -m venv .venv
if errorlevel 1 goto :install_failed

:install_into_venv
".venv\Scripts\python.exe" -m pip install --quiet --disable-pip-version-check -r tools\requirements.txt
if errorlevel 1 goto :install_failed
set "PY=.venv\Scripts\python.exe"
echo       OK: installed into .venv\

:verify
rem Final proof that the tools can really be started.
%PY% -c "import gdtoolkit.formatter, gdtoolkit.linter" >nul 2>nul
if errorlevel 1 goto :verify_failed
echo       Verified: gdformat and gdlint start.
echo.
echo Setup finished. Check the project any time with:
echo     %PY% tools\validate_project.py
echo Full check, in Git Bash:  tools/check_all.sh
goto :end

:hooks_only_done
echo       SKIPPED because of --hooks-only.
echo.
echo Setup finished.
goto :end

:usage
echo Usage: tools\setup_dev.bat [--hooks-only] [--no-pause]
echo.
echo One-time setup: switches on the git pre-commit check and installs the
echo Python helper tools gdformat and gdlint. Safe to run again.
echo.
echo   --hooks-only   only switch on the git hook, install nothing
echo   --no-pause     never wait for a key press at the end
set "NO_PAUSE=1"
goto :end

:cd_failed
echo setup_dev: cannot open the project folder above "%~dp0".
set "EXIT_CODE=1"
goto :end

:no_git
echo       FAILED: git is not installed, or not on PATH.
echo       Install "Git for Windows" from https://git-scm.com/download/win
echo       and run this file again.
set "EXIT_CODE=1"
goto :end

:not_a_repo
echo       FAILED: this folder is not a git repository. It was probably
echo       downloaded as a ZIP file. Get the project with "git clone" instead,
echo       then run this file again.
set "EXIT_CODE=1"
goto :end

:hook_failed
echo       FAILED: git could not save the setting core.hooksPath.
echo       Show this output to Claude.
set "EXIT_CODE=1"
goto :end

:no_python
echo       SKIPPED: Python 3 was not found.
echo       The git check still works without it, but it can only tell you so.
echo       To get the real checks: install Python 3 from
echo       https://www.python.org/downloads/ and tick "Add python.exe to PATH"
echo       in the installer. Then run this file again.
echo.
echo Setup finished, without the Python tools.
goto :end

:install_failed
echo       FAILED: the Python tools could not be installed. See the messages above.
echo       Check your internet connection and run this file again. The git check
echo       and the project validator work without them; only gdformat and gdlint
echo       are missing.
set "EXIT_CODE=1"
goto :end

:verify_failed
echo       FAILED: gdtoolkit was installed but cannot be started. Run this file
echo       again; if it keeps failing, show this output to Claude.
set "EXIT_CODE=1"
goto :end

:end
rem Keep the window open so that the messages can be read: after a double-click
rem the window would close at once. The pause happens every time (also when
rem started from a command window) unless --no-pause was given. Guessing how
rem the file was started is not reliable for folder names with special signs.
if "%NO_PAUSE%"=="1" goto :finish
if defined CI goto :finish
echo.
pause

:finish
exit /b %EXIT_CODE%
