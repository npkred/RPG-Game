# Build safety

The guard rails that keep this project opening, running and exporting, and
what to do when something breaks anyway.

- [Guard rails at a glance](#guard-rails-at-a-glance)
- [Strict script typing](#strict-script-typing)
- [The health check (validator)](#the-health-check-validator)
- [The folder builder (scaffolder)](#the-folder-builder-scaffolder)
- [Script style: gdformat and gdlint](#script-style-gdformat-and-gdlint)
- [The pre-commit hook](#the-pre-commit-hook)
- [All checks at once: check_all.sh](#all-checks-at-once-check_allsh)
- [The real engine test: godot_check.sh](#the-real-engine-test-godot_checksh)
- [Automatic checks on GitHub (CI)](#automatic-checks-on-github-ci)
- [Troubleshooting](#troubleshooting)

Commands are typed in a terminal opened in the project folder (the folder that
holds `project.godot`). They are written with `python3`. On Windows type
`py -3` instead, for example `py -3 tools/validate_project.py`. Lines that
start with `bash` need Git Bash on Windows; it is installed together with Git
for Windows.

## Guard rails at a glance

| Guard rail | When it works | Protects against |
|---|---|---|
| Pinned Godot version (`.godot-version`) | Always | Project files rewritten by a different Godot version |
| Strict typing settings in `project.godot` | While you write scripts in Godot | Script mistakes that would only show up while playing |
| Pixel-art settings in `project.godot` | Always | Blurry or uneven pixels |
| `.gitignore` | Every commit | Committing Godot's cache, exported builds and junk files |
| `.gitattributes` | Every commit | Line-ending differences between Windows and other systems; git trying to merge pictures and sounds |
| `.gdignore` in `raw_assets/`, `docs/`, `tools/`, `builds/` | Always | Godot importing and exporting files that are not part of the game |
| Health check (`tools/validate_project.py`) | On demand, on commit, on GitHub | Wrong names, misplaced files, broken links, damaged files |
| Folder builder (`tools/scaffold.py`) | On demand, on GitHub | Missing folders, an out-of-date folder guide |
| gdformat and gdlint | On commit, on GitHub | Inconsistent or sloppy script code |
| Pre-commit hook (`.githooks/pre-commit`) | Every commit | Committing a project that has errors |
| `tools/check_all.sh` | On demand | Forgetting one of the checks |
| `tools/godot_check.sh` | On GitHub, or on your PC | Errors only the real engine finds |
| CI (`.github/workflows/ci.yml`) | Every push | Anything that slipped past the checks on your PC |

## Strict script typing

`project.godot` makes Godot strict about GDScript, in the `[debug]` section:

| Setting | Level | Effect |
|---|---|---|
| `gdscript/warnings/untyped_declaration=2` | Error | Every variable, function parameter and function result must say what type it is. A script that does not will not run. |
| `gdscript/warnings/unsafe_property_access=1` | Warning | Godot points out code where it cannot verify that a property exists. |
| `gdscript/warnings/unsafe_method_access=1` | Warning | The same for function calls. |
| `gdscript/warnings/unsafe_cast=1` | Warning | Points out risky type conversions. |
| `gdscript/warnings/unsafe_call_argument=1` | Warning | Points out arguments that may have the wrong type. |

Why: with types, Godot catches a misspelled name or a wrong kind of value while
the script is being written, not later in the middle of the game.

```gdscript
var speed = 60.0                          # error: no type
var speed: float = 60.0                   # good
var speed := 60.0                         # good: the type comes from the value

func take_damage(amount):                 # error: no types
func take_damage(amount: int) -> void:    # good
```

The error Godot shows looks like this:

```text
Variable "speed" has no static type. (Warning treated as error.)
```

Warnings do not stop the game. Plugins in `addons/` are not affected: Godot
leaves that folder out of these checks by default.

**The one-line way to relax it.** In `project.godot`, change

```text
gdscript/warnings/untyped_declaration=2
```

to `=1` (show a warning but run anyway) or `=0` (off). The same switch is in
Godot under **Project > Project Settings... > General**: turn on **Advanced
Settings**, then go to **Debug > GDScript** and set **Untyped Declaration** to
Warn. Think twice before relaxing it; the strictness prevents real bugs.

One more setting helps with file names: `editor/naming/script_name_casing=2`
makes Godot propose snake_case names for new scripts.

## The health check (validator)

`tools/validate_project.py` reads the whole project and reports the mistakes
that usually break a Godot project. It changes nothing.

```text
python3 tools/validate_project.py
```

| Option | Effect |
|---|---|
| (none) | Check the project and print every problem |
| `--strict` | Warnings count as failures too |
| `--quiet` | Print only the problems that fail the check, and the result |
| `--format github` | Print problems in the form GitHub shows next to a run (used by CI) |
| `--root PATH` | Check the project in another folder |

It needs Python 3.8 or newer and nothing else.

### Reading the output

This is what the check prints when one file has a bad name:

```text
Project check (tools/validate_project.py)

ERROR [NAME001] assets/sprites/player/Player Walk.png
    what: The file name "Player Walk.png" breaks the naming rule: lowercase snake_case: letters a-z, digits 0-9 and underscores only (no spaces, capitals, hyphens or extra dots).
    fix:  Rename it to "player_walk.png". Do it inside the Godot editor (FileSystem dock > right-click > Rename) so that everything using it is updated too.

INFO [SIDE002] 3 files, for example assets/sprites/player/Player Walk.png
    what: File has no Godot sidecar (.import / .uid helper file) yet. Nothing is broken.
    fix:  Open the project in the Godot editor once, then commit the new .import / .uid files it creates.

Summary: 1 error, 0 warnings, 3 info - checked 86 files in 79 folders.
RESULT: FAIL - fix the 1 error listed above, then run this check again.
```

- The first line of each block gives the level, the check ID in brackets and
  the file.
- `what:` says what is wrong. `fix:` says exactly what to do.
- The last line is the verdict: `RESULT: PASS` or `RESULT: FAIL`.
- "Sidecar" is the tool's word for the `.import` and `.uid` helper files.

| Level | Meaning |
|---|---|
| ERROR | Must be fixed. The check fails and a commit is stopped. |
| WARNING | Worth fixing soon. The check still passes (unless `--strict` is used). |
| INFO | A note. Nothing is broken. |

| Exit code | Meaning |
|---|---|
| 0 | No errors |
| 1 | At least one error (or a warning, with `--strict`) |
| 2 | The check could not run. The message starts with `CANNOT RUN:` |

When one check finds more than 30 problems, the first 30 are listed and the
rest are only counted. Fix those and run the check again.

### Every check

| ID | Level | What it means | How to fix |
|---|---|---|---|
| STRUCT001 | error | A folder at the top of the project is not in the folder plan. | Move its contents into the existing folders and delete it. If the project really needs it, add it to `tools/project_layout.json` and run the folder builder. |
| STRUCT002 | error | A loose file sits at the top of the project. | Move it into the folder the message names. Files the game does not use go in `raw_assets/` or `docs/`. |
| STRUCT003 | error | A folder from the folder plan is missing. | Run `python3 tools/scaffold.py`. |
| NAME001 | error | A file or folder name is not lowercase snake_case. | Rename it inside Godot. The message suggests the new name. |
| NAME002 | error | A file extension has capital letters (`.PNG`). | Rename it inside Godot to the lowercase extension. |
| NAME003 | error | Two names differ only by capital letters (`Hero.png`, `hero.png`). | Keep one; rename or delete the other. |
| NAME004 | error | A name Windows cannot use: a reserved word (`con`, `nul`, `aux`, `com1` ...), a forbidden character (such as `?`, `*`, `:` or `<`), or a dot or space at the end. | Rename it using only lowercase letters, digits and underscores. |
| NAME005 | warning | A path is longer than 180 characters. | Shorten the file name or the folder names above it. |
| PLACE001 | error | This kind of file is not allowed in this folder. | Move it to the folder the message names, by dragging it in Godot's FileSystem dock. |
| FILE001 | error | A file is empty (0 bytes). | Replace it with the real file (the save or copy probably failed), or delete it. |
| FILE002 | error | The content does not match the extension, for example a JPG renamed to `.png`, a web page saved as `.ogg`, or Ogg Opus audio in an `.ogg` file. | Export the file again in the right format. Renaming never converts a file. |
| FILE003 | error | The file is only a Git LFS placeholder, not the real file. | Install Git LFS, run `git lfs install` and `git lfs pull`, or copy the real file in again. |
| FILE004 | warning | A file is larger than 10 MB. | Make it smaller if you can (music as OGG instead of WAV). |
| FILE005 | error | A file is larger than 50 MB. | Make it smaller, or keep it outside the project. |
| FILE006 | error | A text file Godot reads is not clean UTF-8 text. | Save it again as "UTF-8" (without BOM) in your text editor. |
| MERGE001 | error | Git merge-conflict markers were left in a file. | See [Merge-conflict markers in a scene](#merge-conflict-markers-in-a-scene). |
| REF001 | error | A `res://` path points at a file that does not exist. | Correct the path on the reported line, or put the missing file back. |
| REF002 | error | A `res://` path matches a file except for capital letters. | Change the path to the exact name the message shows. |
| REF003 | error | A path that exists on one computer only (`C:\...`, `/home/...`, `/Users/...`, `file://`). | Use a path inside the project (`res://...`). Copy the file into the project first if needed. |
| UID001 | error | Two files have the same `uid://` ID, usually because a file was copied outside Godot. | Follow the message: it says which copy needs a fresh ID and how. Duplicate files inside Godot next time. |
| UID002 | warning | A line in a scene links to a file by ID and by path, and they disagree. | Open the scene in Godot and save it again. |
| SIDE001 | error | A leftover `.import` or `.uid` helper file whose own file is gone. | Delete the helper file, or put its file back. |
| SIDE002 | info | A file has no helper file yet. | Open the project in Godot once, then commit the new helper files. |
| CLASS001 | error | Two scripts declare the same `class_name`. | See [Duplicate class_name](#duplicate-class_name). |
| CLASS002 | warning | A `class_name` is not PascalCase (`StateMachine`). | Rename the class and update the places that use it. |
| PROJ001 | error | `project.godot` is missing, has no main scene, or its main scene, an autoload or the icon points at a missing file. | In Godot open Project > Project Settings... and pick an existing file. |
| PROJ002 | warning | The project was last saved by a Godot version other than the one in `.godot-version`. | See [Project opened with the wrong Godot version](#project-opened-with-the-wrong-godot-version). |
| GIT001 | error | The `.godot` folder, or a file inside `builds/`, is tracked by git. | Run the `git rm --cached` command the message shows, then commit. Nothing is deleted from your disk. |

Where the checks look: naming and placement are checked in the folders Godot
uses (`assets/`, `data/`, `src/`, `tests/`). Plugins in `addons/` are not
judged. File size, names that clash by letter case, Windows-illegal names and
merge-conflict markers are checked in the whole project, including
`raw_assets/`. Files inside `builds/` are not looked at.

### Telling the check to skip one line

If a script mentions a `res://` path that only exists while the game runs,
the check would report `REF001`. Put the words `validator:ignore` on that
line to skip it:

```gdscript
var pack_path: String = "res://data/optional_pack.json"  # validator:ignore
```

Use this rarely. A skipped line is a line nobody checks.

## The folder builder (scaffolder)

`tools/scaffold.py` creates the project's folders from the folder plan in
`tools/project_layout.json`, and writes the folder guide
[PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md). It never deletes or renames
anything. The only file it overwrites is `docs/PROJECT_STRUCTURE.md`.

| Command | What it does |
|---|---|
| `python3 tools/scaffold.py` | Creates whatever is missing: folders, their `.gitkeep` and `.gdignore` files, and the folder guide |
| `python3 tools/scaffold.py --check` | Changes nothing. Lists what is missing or out of date |
| `python3 tools/scaffold.py --root PATH` | Works on the project in another folder |

| Exit code | Meaning |
|---|---|
| 0 | Everything is in place |
| 1 | Something is missing or out of date, or something is in the way that you must fix by hand |
| 2 | `tools/project_layout.json` is missing or has a mistake. Nothing was changed |

Use it when:

- the health check reports `STRUCT003` (a folder is missing), or
- you want a new folder. Add it to `tools/project_layout.json` first, then run
  the command. The steps are in "How to add a new folder" in
  [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md).

What the output looks like when a folder was missing:

```text
  created folder  assets/sprites/bosses/
scaffold: done, created 1 folder, created 1 placeholder file (.gitkeep / .gdignore). All 77 layout folders are in place.
```

Never edit `docs/PROJECT_STRUCTURE.md` by hand: the next run overwrites it.

## Script style: gdformat and gdlint

Two small programs from the `gdtoolkit` package keep script code tidy.

| Tool | What it does | Command |
|---|---|---|
| gdformat | Rewrites scripts in one consistent layout (tabs, spacing, line length) | `gdformat src tests` |
| gdformat, check only | Reports files that need formatting and changes nothing | `gdformat --check src tests` |
| gdlint | Reports style problems: naming, order of declarations, unused function arguments and more | `gdlint src tests` |

- Install them once with `pip install -r tools/requirements.txt`. The
  one-time setup script (see the next section) can do this for you.
- When gdformat reports a file, run `gdformat src tests` and it fixes the
  file itself.
- A script fresh from the Godot editor fails both checks. That is expected:
  the editor's starting text (`pass # Replace with function body.` and an
  empty `_process(delta)`) does not follow the style rules. Run
  `gdformat src tests`, then clear what gdlint still reports. For
  `unused-argument`, put an underscore in front of the name (`delta` becomes
  `_delta`), or delete the function if it is still empty.
- If they are not installed on your PC, the local checks skip this step. The
  checks on GitHub always run it.

## The pre-commit hook

A git hook is a small script git runs by itself. This one,
`.githooks/pre-commit`, runs before every commit:

1. It runs the health check.
2. If gdtoolkit is installed, it runs gdformat and gdlint on the scripts you
   are committing.
3. If there are errors, the commit is stopped and the problems are listed. Fix
   them and commit again.

If Python is not installed, the hook prints a notice and lets the commit
through, so it never locks you out.

**One-time setup.** Git does not switch hooks on by itself. Run this once
after downloading the project:

| System | Command |
|---|---|
| Windows | `tools\setup_dev.bat` |
| macOS, Linux | `bash tools/setup_dev.sh` |

It tells git to use the hooks in `.githooks/` (the command behind it is
`git config core.hooksPath .githooks`) and can install gdtoolkit as well.

Do not skip the hook with `git commit --no-verify`. The same checks run on
GitHub anyway, so the problem only comes back later.

## All checks at once: check_all.sh

```text
bash tools/check_all.sh
```

It runs the following steps in order and prints one line for each, marked
PASS, FAIL or SKIPPED, followed by a final verdict.

| Step | What runs | Skipped when |
|---|---|---|
| 1 | The tools' own tests | - |
| 2 | `tools/scaffold.py --check` | - |
| 3 | `tools/validate_project.py` | - |
| 4 | `gdformat --check` and `gdlint` on `src/` and `tests/` | gdtoolkit is not installed, or there are no scripts yet |
| 5 | `tools/godot_check.sh` | no Godot program is found |

Steps 1 to 3 only need Python. A skipped step is not a failure on your PC.
With `bash tools/check_all.sh --require-all` a skipped step counts as a
failure. That form is meant for automatic runs, where every tool is installed
and nothing should be skipped silently.

## The real engine test: godot_check.sh

`tools/godot_check.sh` starts the real Godot engine without a window and
lets it prove that the project works:

| Step | What Godot does |
|---|---|
| 1. Import | Reads every asset, exactly as when the editor opens the project |
| 2. Load check | Loads every script, scene and resource outside `addons/` once and reports each file it cannot load |
| 3. Smoke run | Starts the main scene and lets the game run for a moment |

After each step the script searches Godot's log for script errors, parse
errors and files that could not be loaded, and prints those lines together
with advice. Each step has a time limit, so the test cannot hang.

| Exit code | Meaning |
|---|---|
| 0 | Everything passed |
| 1 | At least one step failed |
| 2 | The test could not run, usually because no Godot program was found |

It runs on GitHub after every push. To run it on your own PC, the script has
to find Godot. It uses the `GODOT` variable if you set it, otherwise a program
named `godot` or `godot4`. In Git Bash:

```text
GODOT="/c/path/to/godot.exe" bash tools/godot_check.sh
```

Replace the path with the place where your Godot 4.7.2 program is. The script
warns when the Godot it found is not the version in `.godot-version`.
`bash tools/godot_check.sh --help` lists a few more settings.

## Automatic checks on GitHub (CI)

`.github/workflows/ci.yml` makes GitHub run the checks on its own computers
after every push, for every branch, and for every pull request. It can also
be started by hand.

| Job | What it runs |
|---|---|
| `validate` | The tools' own tests, the folder check (`scaffold.py --check`), the health check, gdformat and gdlint |
| `godot` | Downloads exactly the Godot version named in `.godot-version` and runs `tools/godot_check.sh` |

Where to see the results:

1. Open the repository on GitHub and click the **Actions** tab.
2. Every push is one row. A green check mark means all checks passed. A red
   cross means something failed.
3. Click the row, then the job with the red cross (`validate` or `godot`) to
   read its output. Problems found by the health check are also shown as
   annotations on the run's summary page, with the same "what" and "fix" text.
4. When the `godot` job fails, Godot's log files are attached to the run as
   a downloadable artifact on the summary page.

A red cross does not damage anything. It means: fix the reported problem and
push again.

## Troubleshooting

### Sprites look blurry or smoothed

- **Symptom:** pixel art has soft edges, or some pixels are wider than others.
- **Cause:** the project is set up for sharp pixels, so one of these changed:
  a node has its own texture filter, a node has a fractional scale, or a
  project setting was changed.
- **Fix:**
  1. Select the node. In the Inspector, under **Texture**, set **Filter** to
     **Inherit**.
  2. Set the node's **Scale** to whole numbers (1, 2, 3).
  3. In **Project > Project Settings... > General**, under **Rendering >
     Textures**, **Default Texture Filter** must be **Nearest**. Under
     **Display > Window**, **Stretch > Mode** must be **viewport** and
     **Stretch > Scale Mode** must be **integer**.
  4. For a soft-looking pixel font: select the font file, open the Import
     dock, set **Antialiasing** to **None** and **Subpixel Positioning** to
     **Disabled**, then click **Reimport**.

### File not found after renaming or moving outside Godot

- **Symptom:** a scene opens with the message "Load failed due to missing
  dependencies:", a sprite or sound is gone, or the health check reports
  `REF001` or `SIDE001`.
- **Cause:** a file was renamed, moved or deleted in Windows Explorer, Finder
  or on the command line. Scenes still point at the old place, and the
  `.import` or `.uid` helper file was left behind.
- **Fix, if you have not committed yet (easiest):**
  1. Give the file its old name and place back, in the same file manager.
  2. Switch to Godot, then rename or move it there, in the FileSystem dock.
- **Fix, if you want to keep the new name:**
  1. Open each broken scene in Godot. In the dialog, every missing file has a
     small folder icon at the right end of its line (its tooltip is
     **Search**). Click it and pick the file at its new place. When every
     line shows a green tick, click **Open**. Do not click **Open Anyway**:
     that opens the scene with the links still broken.
  2. Run the health check. Correct the script lines it reports as `REF001`.
  3. Delete the leftover helper files it reports as `SIDE001`.

A file that was moved outside Godot together with its `.import` helper file
keeps working, but the helper file still names the old place. Godot corrects
the path lines inside it the next time the project is opened, and git then
shows that `.import` file as changed. This is expected. Commit it.

### Works on Windows, broken in the exported game

- **Symptom:** everything works when you press Play on Windows. In the
  exported game, or on another system, a sprite, sound or scene is missing.
  Godot's Output panel may show "Case mismatch opening requested file ...".
- **Cause:** capital letters. Windows treats `Hero.png` and `hero.png` as the
  same file. The exported game does not.
- **Fix:** run the health check. `NAME001` and `NAME002` list names with
  capital letters, and `REF002` lists paths whose capital letters do not
  match the real file. Rename the files inside Godot, and change the paths to
  match exactly.

### Missing .import files

- **Symptom:** the health check shows `INFO [SIDE002]`. Or, after downloading
  the project on another computer, music no longer loops and other import
  settings are back to their defaults, and git shows many new `.import` files.
- **Cause:** the `.import` helper files were not committed, or were deleted.
  Godot then imports the files again with default settings.
- **Fix:**
  1. Open the project in Godot. It writes the missing helper files.
  2. Set the import settings again where needed (Import dock, then
     **Reimport**).
  3. Commit the `.import` and `.uid` files. Never add `*.import` or `*.uid` to
     `.gitignore`.

### The .godot folder was committed

- **Symptom:** the health check reports `GIT001`. Commits are huge, and the
  project keeps showing changes in files you never touched.
- **Cause:** `.godot` is Godot's private cache. It is different on every
  computer and must stay out of git. `.gitignore` already lists it, but it can
  be added by force or by a tool that ignores `.gitignore`.
- **Fix:** run `git rm -r --cached .godot`, then commit. This only makes git
  forget the folder. Nothing is deleted from your disk.

Deleting the `.godot` folder itself never harms the game's own files: Godot
rebuilds its cache the next time the project is opened. Two things in it are
not rebuilt: the editor's memory of open scenes and window layout, and any
passwords or keys typed under **Project > Export...** (they are stored only
in `.godot/export_credentials.cfg`). Note those down before deleting.

### Merge-conflict markers in a scene

- **Symptom:** Godot says "Error while parsing file" or "Scene file ...
  appears to be invalid/corrupt." The health check reports `MERGE001`.
- **Cause:** git combined two versions of a file and could not decide. It left
  both versions in the file, separated by lines starting with `<<<<<<<`,
  `=======` and `>>>>>>>`.
- **Fix:** for scenes (`.tscn`) and resources (`.tres`), do not try to mix the
  two versions by hand. Keep one whole version:

  ```text
  git checkout --ours path/to/file.tscn      (keep your version)
  git checkout --theirs path/to/file.tscn    (keep the other version)
  git add path/to/file.tscn
  ```

  Open the scene in Godot to confirm it is the version you wanted, then redo
  the smaller change by hand. For scripts, open the file, keep the lines you
  want and delete the three marker lines.

To avoid this: do not edit the same scene in two places at the same time.

### Duplicate class_name

- **Symptom:** a script shows the error `Class "Player" hides a global script
  class.` The health check reports `CLASS001` and names both scripts.
- **Cause:** two scripts contain the same `class_name` line. Usually a script
  was copied and the copy still has the old class name.
- **Fix:** change the `class_name` in one of the two scripts, or delete the
  script that is an accidental copy.

### Project opened with the wrong Godot version

- **Symptom:** when opening the project, Godot warns "This project was last
  edited in Godot 4.7. Opening will change it to Godot ..." and asks "Open
  anyway? Project will be modified." Afterwards git shows many changed files,
  the health check reports `PROJ002`, and the checks on GitHub may fail.
- **Cause:** the Godot you started is not the version in `.godot-version`
  (4.7.2). Another version rewrites project files in its own format.
- **Fix:**
  1. Click **Cancel** in that dialog. Install Godot 4.7.2 and use that.
  2. If the project was already opened and changed: close Godot. Check
     `git status`. To throw away the changes, run `git restore .` (careful:
     this discards **all** changes you have not committed). Then delete the
     hidden `.godot` folder and open the project with Godot 4.7.2.

Upgrading Godot on purpose is fine, but do it as its own step: change
`.godot-version`, open the project with the new version, run all checks,
commit.

### A data file is missing in the exported game

- **Symptom:** a `.txt` or `.cfg` file loads fine when you press Play in
  Godot, but the exported game cannot find it.
- **Cause:** Godot only packs files it treats as resources. Plain text files
  are left out unless you ask for them.
- **Fix:** use `.json` or `.tres` instead. This is why the health check does
  not accept `.txt` / `.cfg` files in `data/` (PLACE001). If you really need a
  plain text file in the game, open **Project > Export...**, select the
  preset, open the **Resources** tab and add it to "Filters to export
  non-resource files/folders".

### Script error: has no static type

- **Symptom:** a script will not run. The error ends with "(Warning treated as
  error.)", for example `Variable "speed" has no static type.`
- **Cause:** the strict typing setting. A variable, parameter or function has
  no type.
- **Fix:** add the type. See [Strict script typing](#strict-script-typing).

### The health check says CANNOT RUN

- **Symptom:** the output starts with `CANNOT RUN:` and the exit code is 2.
- **Cause:** the command was not run on this project, or
  `tools/project_layout.json` is missing or has a mistake (often a missing
  comma or quote after a hand edit).
- **Fix:** the message names the reason. Run the command from the project
  folder. If the layout file is broken, fix the spot the message points at, or
  get the last good version back with `git checkout -- tools/project_layout.json`.
