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
- [The game tests: godot_tests.sh](#the-game-tests-godot_testssh)
- [Automatic checks on GitHub (CI)](#automatic-checks-on-github-ci)
- [Exporting the game (making the playable build)](#exporting-the-game-making-the-playable-build)
- [Protecting the main branch (recommended once)](#protecting-the-main-branch-recommended-once)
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
| gdformat and gdlint | On commit and on GitHub as notes only; step 4 of `tools/check_all.sh` | Untidy script code (never stops a commit or turns GitHub red) |
| Pre-commit hook (`.githooks/pre-commit`) | Every commit | Committing a project that has errors |
| `tools/check_all.sh` | On demand | Forgetting one of the checks |
| `tools/godot_check.sh` | On GitHub, or on your PC | Errors only the real engine finds, including in the exported game |
| `tools/godot_tests.sh` | On GitHub, or on your PC | A game feature that stopped working: walking, chests, items, exits, hazards, the bosses |
| Export presets (`export_presets.cfg`) | When you export, and on GitHub | Building the game with the wrong settings |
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

for name in names:                        # error if "names" is a plain Array
for name: String in names:                # good
```

The error Godot shows looks like this:

```text
Variable "speed" has no static type. (Warning treated as error.)
```

Warnings do not stop the game. Plugins in `addons/` are not affected: Godot
leaves that folder out of these checks by default.

**The one-line way to relax it.** In `project.godot`, change
`gdscript/warnings/untyped_declaration=2` to `=1` (show a warning but run
anyway) or `=0` (off). The same switch is in Godot under **Project > Project
Settings... > General**: turn on **Advanced Settings**, then go to **Debug >
GDScript** and set **Untyped Declaration** to Warn. Think twice before
relaxing it; the strictness prevents real bugs.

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

This is what the check prints when a picture has a bad name and was only half
copied:

```text
Project check (tools/validate_project.py)

ERROR [NAME001] assets/sprites/player/Player Walk.png
    what: The file name "Player Walk.png" breaks the naming rule: lowercase snake_case: ...
    fix:  Rename it to "player_walk.png". Do it inside the Godot editor (FileSystem dock > ...

ERROR [FILE002] assets/sprites/player/Player Walk.png
    what: The file is named .png but it is cut off: the end of the picture is missing ...
    fix:  Export it again from your art / audio program in the right format ...

INFO [SIDE002] 3 files, for example assets/sprites/player/Player Walk.png
    what: File has no Godot sidecar (.import / .uid helper file) yet. Nothing is broken.
    fix:  Open the project in the Godot editor once, then commit the new .import / .uid ...

Summary: 2 errors, 0 warnings, 3 info - checked 114 files in 85 folders.
RESULT: FAIL - fix the 2 errors listed above, then run this check again.
```

(Long lines are shortened here with `...`; the real output shows them whole.)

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
| 0 | No errors (warnings and notes are allowed) |
| 1 | At least one error (or a warning, with `--strict`) |
| 2 | The check could not run. The message starts with `CANNOT RUN:` |

When one check finds more than 30 problems, the first 30 are listed and the
rest are only counted. Fix those and run the check again.

### Every check

| ID | Level | What it means | How to fix |
|---|---|---|---|
| STRUCT001 | error | A folder at the top of the project is not in the folder plan. Tool folders such as `venv` or `node_modules` count too, because Godot would scan them. | Move its contents into the existing folders and delete it. If the project really needs it, add it to the folder plan (see [The folder builder](#the-folder-builder-scaffolder)). |
| STRUCT002 | error | A loose file sits at the top of the project. | Move it into the folder the message names. Files the game does not use go in `raw_assets/` or `docs/`. |
| STRUCT003 | warning | A folder from the folder plan, or its `.gitkeep`, is missing. Nothing breaks. | Run `python3 tools/scaffold.py`. If you removed the folder on purpose, take its entry out of `tools/project_layout.json`. |
| NAME001 | error | A file or folder name is not lowercase snake_case. | Rename it inside Godot. The message suggests the new name. |
| NAME002 | error | A file extension has capital letters (`.PNG`). | Rename it inside Godot to the lowercase extension. |
| NAME003 | error | Two names differ only by capital letters (`Hero.png`, `hero.png`). | Keep one; rename or delete the other. |
| NAME004 | error | A name Windows cannot use: a reserved word (`con`, `nul`, `aux`, `com1` ...), a forbidden character (such as `?`, `*`, `:` or `<`), or a dot or space at the end. | Rename it using only lowercase letters, digits and underscores. |
| NAME005 | warning | A path is longer than 180 characters. | Shorten the file name or the folder names above it. |
| PLACE001 | error | This kind of file is not allowed in this folder. Also: a `.csv` outside `data/localization/`, a stray `.gdignore` or a second `project.godot` inside the game folders, or a file in a new folder made directly inside `assets/`. | Follow the message: it names the right folder, or the layout entry the new folder needs. Move files by dragging them in Godot's FileSystem dock. |
| FILE001 | error | A file is empty (0 bytes). | Replace it with the real file (the save or copy probably failed), or delete it. |
| FILE002 | error | The content does not match the extension, for example a JPG renamed to `.png`, a web page saved as `.ogg`, Ogg Opus audio in an `.ogg` file, a cut-off PNG, or a `.tscn` / `.tres` that does not start like one. | Export the file again in the right format, or copy it again. Renaming never converts a file. |
| FILE003 | error | The file is only a Git LFS placeholder, not the real file. | Install Git LFS, run `git lfs install` and `git lfs pull`, or copy the real file in again. |
| FILE004 | warning | A large file: over 10 MB in the game folders, over 50 MB in the folders Godot ignores (`raw_assets/`, `docs/`, `tools/`). | Make it smaller if you can. |
| FILE005 | error | A file that is too large: over 50 MB in the game folders, over 95 MB in the folders Godot ignores. GitHub refuses files over 100 MB. | Make it smaller (in the game folders: music as OGG instead of WAV; in `raw_assets/`: long masters as FLAC), or keep it outside the project. |
| FILE006 | error or warning | A text file Godot reads is not clean UTF-8 text. A hidden "byte order mark" at the start is an error in `project.godot`, `.cfg` and `.import` files and only a warning in scripts, shaders, scenes and resources. | Save it again as "UTF-8" (without BOM) in your text editor. |
| FILE007 | error | A symbolic link (a shortcut-like file) stands where a real file or folder should be. Godot and git handle these differently on each system. | Replace the link with a real copy of the file or folder. |
| FILE008 | error | A file or folder could not be read, so it was **not** checked. | Check its permissions, or whether another program has it locked, then run the check again. |
| FILE009 | error | A `.json` file is not JSON that Godot can read. The message gives the line and column. | Correct the file at that place. Missing commas and quotes are the usual cause. |
| MERGE001 | error | Git merge-conflict markers were left in a file. | See [Merge-conflict markers in a scene](#merge-conflict-markers-in-a-scene). |
| REF001 | error | A `res://` path points at a file that does not exist, or at a file in a folder Godot ignores (such as `raw_assets/`). | Correct the path on the reported line, or put the missing file back. |
| REF002 | error | A `res://` path matches a file except for capital letters. | Change the path to the exact name the message shows. |
| REF003 | error | A path that exists on one computer only (`C:\...`, `/home/...`, `/Users/...`, `file://`). | Use a path inside the project (`res://...`). Copy the file into the project first if needed. |
| REF004 | error | A scene or resource file uses an internal id (`ExtResource("...")` or `SubResource("...")`) that the file never declares, or declares one twice. Usually a hand edit gone wrong. | Undo the hand edit (`git checkout -- <file>`), or open the file in Godot and fix the broken part there. |
| UID001 | error | Two files have the same `uid://` ID, usually because a file was copied outside Godot. | Follow the message: it says which copy needs a fresh ID and how. Duplicate files inside Godot next time. |
| UID002 | warning | A line in a scene links to a file by ID and by path, and they disagree. | Open the scene in Godot and save it again. |
| SIDE001 | error | A leftover `.import` or `.uid` helper file whose own file is gone. | Delete the helper file, or put its file back. |
| SIDE002 | info | A file has no helper file yet. | Open the project in Godot once, then commit the new helper files. |
| CLASS001 | error | Two scripts declare the same `class_name`, or a `class_name` has the same name as an autoload. | See [Duplicate class_name](#duplicate-class_name). |
| CLASS002 | warning | A `class_name` is not PascalCase (`StateMachine`). | Rename the class and update the places that use it. |
| PROJ001 | error | `project.godot` is missing or has no main scene, or its main scene, an autoload or the icon points at a missing file, at a `uid://` no file has, or into a folder Godot ignores. | In Godot open **Project > Project Settings...** and pick an existing file. |
| PROJ002 | warning | The project was last saved by a different Godot line (for example 4.8) than the one in `.godot-version`. A different 4.7.x patch release leaves no trace in the project and is not detected. | See [Project opened with the wrong Godot version](#project-opened-with-the-wrong-godot-version). |
| GIT001 | error | The `.godot` folder, or a file inside `builds/`, is tracked by git. | Run the `git rm --cached` command the message shows, then commit. Nothing is deleted from your disk. |

Where the checks look: naming and placement are checked in the folders Godot
uses (`assets/`, `data/`, `src/`, `tests/`). Plugins in `addons/` are not
judged, and their `.json` files are not read. File size, symbolic links,
unreadable files, names that clash by letter case, Windows-illegal names and
merge-conflict markers are checked in the whole project, including
`raw_assets/`. Files inside `builds/` are not looked at.

### Telling the check to skip one line

Sometimes a script mentions a `res://` path on purpose that does not exist in
the project. Put the words `validator:ignore` in a comment at the end of that
line and the check skips it:

```gdscript
var mod_path: String = "res://mods/extra_levels.json"  # validator:ignore
```

In a shader file the comment starts with `//` instead of `#`. Never put this
comment into a scene (`.tscn`), a resource (`.tres`), a `.cfg` file or
`project.godot`: a `#` line there can damage the file. Fix the path instead.

Files the game itself writes while it runs (save games, settings) do not
belong under `res://` at all. Use `user://`, for example
`user://save_01.json`. The game folder is read-only in the exported game.
Godot stores `user://` files in a folder of its own on each player's computer.

Use the skip comment rarely. A skipped line is a line nobody checks.

## The folder builder (scaffolder)

`tools/scaffold.py` creates the project's folders from the folder plan in
`tools/project_layout.json`, and writes the folder guide
[PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md). It never deletes or renames
anything. The only file it overwrites is `docs/PROJECT_STRUCTURE.md`, so never
edit that page by hand.

| Command | What it does |
|---|---|
| `python3 tools/scaffold.py` | Creates whatever is missing: folders, their `.gitkeep` and `.gdignore` files, and the folder guide |
| `python3 tools/scaffold.py --check` | Changes nothing. Lists what is missing or out of date |
| `python3 tools/scaffold.py --root PATH` | Works on the project in another folder |

| Exit code | Meaning |
|---|---|
| 0 | Everything is in place, or only warnings (a missing folder or `.gitkeep`: nothing breaks) |
| 1 | An error: a missing or stray `.gdignore`, an out-of-date folder guide, a folder name with the wrong capital letters, or something in the way that you must fix by hand |
| 2 | `tools/project_layout.json` is missing or has a mistake. Nothing was changed |

What the check prints when a folder was deleted:

```text
scaffold --check: OK, with 1 warning. Nothing below can break the game.

WARNING missing folder: assets/sprites/bosses/

To put it back, run this command from the project folder, then commit the result:

    python3 tools/scaffold.py
    (on Windows:  py -3 tools/scaffold.py)
```

How to add, rename or remove a folder, how to allow a new kind of file, and
what the check reports, is explained step by step at the end of
[PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md) ("How to add a new folder",
"Renaming or removing a folder", "Allowing a new kind of file", "Checking the
folders"). That page is written by this tool, so it always matches it.

## Script style: gdformat and gdlint

Two small programs from the `gdtoolkit` package keep script code tidy. **Their
findings never stop a commit and never turn GitHub red**: untidy code cannot
break the game.

| Tool | What it does | Command |
|---|---|---|
| gdformat | Rewrites scripts in one consistent layout (tabs, spacing, line length) | `gdformat src tests` |
| gdformat, check only | Reports files that need formatting and changes nothing | `gdformat --check src tests` |
| gdlint | Reports style remarks: naming, order of declarations and more | `gdlint src tests` |

- `tools/setup_dev.sh` (Windows: `tools\setup_dev.bat`) installs them.
- When gdformat reports a file, run the command that `tools/check_all.sh`
  prints after "How to fix:" and it tidies the file itself. Usually that is
  `gdformat src tests`; when the setup made a `.venv` folder it is a longer
  command that starts the formatter from there.
- gdlint's settings are in `.gdlintrc`. The rule about unused function
  arguments is switched off there, because the starting text the Godot editor
  writes for a new script has one.
- One exception is a real error: when gdformat says it **could not read** a
  script, the script almost always has a syntax error, and Godot cannot load
  it either. Open it in the Godot editor, which marks the faulty line in red.
- If gdtoolkit is not installed on your PC, the local checks skip this step.
  GitHub always runs it.

## The pre-commit hook

A git hook is a small script git runs by itself. This one,
`.githooks/pre-commit`, runs before every commit:

1. It runs the health check. **Only health-check errors stop a commit.**
2. If gdtoolkit is installed, it runs gdformat and gdlint on the scripts in
   `src/` and `tests/` that the commit adds or changes. What they find is
   printed as a `NOTE`; the commit goes ahead.
3. It adds a `NOTE` when a file was changed again after you added it to the
   commit (the commit holds the older version), and when new files in the game
   folders are not part of the commit.

The line that starts with `OK` or `COMMIT STOPPED` says how it went:

| Line | Meaning |
|---|---|
| `OK - project check passed.` | Committed |
| `OK - project check passed (with tidiness notes, see above).` | Committed; the notes are optional tidying |
| `OK - project check passed, BUT a script could not be read (see the WARNING above).` | Committed, but a script probably has a syntax error: open it in Godot and fix it |
| `COMMIT STOPPED - nothing was committed and none of your work is lost.` | Fix the errors listed above it and commit again |

If Python is not installed, the hook prints a notice and lets the commit
through, so it never locks you out.

**One-time setup.** Git does not switch hooks on by itself. Run this once
after downloading the project:

| System | Command |
|---|---|
| Windows | `tools\setup_dev.bat` (double-click works too) |
| macOS, Linux | `bash tools/setup_dev.sh` |

It tells git to use the hooks in `.githooks/` (the command behind it is
`git config core.hooksPath .githooks`) and installs gdtoolkit. When Python is
not allowed to install packages for your user (common on macOS and newer
Linux), it makes a private Python environment in a `.venv` folder inside the
project instead. Git ignores that folder and the check tools find it by
themselves. With `--hooks-only` the script only switches the hook on and
installs nothing. Running it again is always safe.

The stop message mentions `git commit --no-verify` as an emergency exit. Avoid
it: the same checks run on GitHub anyway, so the problem only comes back later.

## All checks at once: check_all.sh

```text
bash tools/check_all.sh
```

It runs the following steps in order and prints one line for each, marked
PASS, FAIL or SKIPPED, followed by a final verdict. It takes about half a
minute without Godot.

| Step | What runs | Skipped when |
|---|---|---|
| 1 | The tools' own tests (Python unit tests, and the tests of the shell scripts in `tools/tests/shell/`) | Python 3 is not installed. The shell-script tests are left out on Windows |
| 2 | `tools/scaffold.py --check` | Python 3 is not installed |
| 3 | `tools/validate_project.py` | Python 3 is not installed |
| 4 | `gdformat --check` and `gdlint` on `src/` and `tests/` | gdtoolkit is not installed, or there are no scripts yet |
| 5 | `tools/godot_check.sh` (the real engine test), then `tools/godot_tests.sh` (the game tests) | No Godot program is found |

A failure in step 1 means the check tools themselves are broken, not your
game. A failure in step 4 is only untidiness, unless it names a syntax error.

| Verdict | Meaning |
|---|---|
| `RESULT: PASS - all 5 steps passed.` | Everything was checked and is fine |
| `RESULT: PASS - 4 passed, 0 failed, 1 skipped ...` | Fine, but the skipped step was **not** checked on this computer. GitHub runs it |
| `RESULT: FAIL - ...` | Scroll up: each failed step says what is wrong and how to fix it. If step 4 is the only failure and names no syntax error, it is only tidiness: committing is fine |
| `RESULT: NOT CHECKED - ...` | Not a single step could run (for example, neither Python nor Godot is installed). Exit code 1 |

With `bash tools/check_all.sh --require-all` a step skipped because a program
is missing counts as a failure. That form is meant for a computer where every
tool is installed and nothing should be skipped silently.

## The real engine test: godot_check.sh

`tools/godot_check.sh` starts the real Godot engine without a window and
lets it prove that the project works:

| Step | What Godot does |
|---|---|
| 1. Import | Reads every asset, exactly as when the editor opens the project |
| 2. Load check | Loads every script, scene and resource outside `addons/` once, and builds every scene once, and reports each file it cannot load or build |
| 3. Smoke run | Starts the main scene and lets the game run for 120 frames |
| 4. Export check | Packs the game data with an export preset (as for a release), then starts the game from that pack, in an empty folder. A file the exported game would miss shows up here |

After each step the script searches Godot's log for script errors, parse
errors, files that could not be loaded, missing nodes, missing input actions
and similar problems, and prints those lines together with advice. Each step
has a time limit, so the test cannot hang.

**Strict mode.** Some engine error lines have no rule of their own in the
script. By default they are printed as a note and do not fail the test. With
`GODOT_CHECK_STRICT=1` every such line fails it. **GitHub always runs strict**,
so a note that appears on your PC will turn GitHub red: fix it.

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
`bash tools/godot_check.sh --help` lists the other settings.

**Self-test.** `tools/godot_check_selftest.sh` proves that the engine test
really catches problems: it builds a tiny project of its own, breaks it in ten
different ways (a script with a syntax error, a missing file, a missing node,
a file the exported game would miss, and so on) and checks that every one is
caught, while the healthy version passes. GitHub runs it after the engine
test.

## The game tests: godot_tests.sh

The engine test proves that every file loads. The game tests go further: they
**play the game** without a window and check that it still works.
`tools/godot_tests.sh` starts `tests/run_tests.tscn`, whose script
`tests/run_tests.gd` holds the tests (the checks of every room are in
`tests/room_checks.gd`, the longer checks of the side areas in
`tests/side_area_tests.gd`, of levels, stats and text in `tests/level_tests.gd`,
of day and night, Vesper's fallen stars, the cottage bed and the alien prowler in `tests/night_tests.gd`,
of the storage chest in the hero's home and of Hydra's farm in `tests/home_tests.gd`,
of the Lucky Star casino's slot machines, its blackjack table and the high-stakes High or Low
table in `tests/casino_tests.gd`,
of Hearth & Home, Juniper's furniture catalogue and decorating the cottage in `tests/decor_tests.gd`,
of the sword's combos, finisher, dash strike, perfect dodge and hit streak, and of the creatures' health bars and wind-ups, the sprint, the plunge and power shots in `tests/combat_tests.gd`,
of the shadows on the ground, the cloud shadows and see-through trees in `tests/depth_tests.gd`,
of the stray dog and the hero's dog in `tests/dog_tests.gd`,
of Hedda the smith, alien scrap, the steel plates of the mail and the Starmetal Edge in
`tests/smithy_tests.gd`,
of the trophy cabinet in the cottage and of the shop tips in `tests/trophy_tests.gd`,
of wading, fishing by any water and off the docks, the deep-sea fish, Corwin's line,
Tobin's lure, the catch of the day, the card game, the bag of fish (Tab), selling the catch,
Meadow Harbor's store, tavern and inn, and saves brought over from the game's old name in
`tests/life_tests.gd`,
of the rowing boat to Lighthouse Isle, the reef fish, Keeper Tamsin, the dark lighthouse and
its great lamp, the golden hook and the moonray in `tests/isle_tests.gd`,
of the story (the Kingstones, the Crypt Warden, Captain Aldric, the knights in pods,
the Overmind's shield, the escape, the ending pages, the village after the end,
the Champion's Trial) in
`tests/story_tests.gd`,
of the creatures' animations in `tests/creature_tests.gd`, and what the tests
share in `tests/game_test_base.gd`). Each test starts a room, moves the hero
by pressing the same buttons a player would, and checks the result:

| Test checks that ... |
|---|
| every room exit and portal leads to a room and an entry that exist; every room is on the map; every energy gate has a Gate Id and something that opens it; every piece of heart has a Pickup Id of its own, lies clear of walls, and the pieces make whole hearts; no enemy or pot starts inside a wall and every cave spider hangs from something; every springboard and every updraft is in a side-view room and stands on a floor or a plank; every quest item has an Item Flag and a message; a room with a Clear Flag has enemies; every id in `data/world/journal.json` is an item or a flag something in the rooms sets, every quest text fits in two lines, every step's `where` is a place on the map, and its list of pieces of heart matches the rooms; there is exactly one seer's hint for every secret and piece of heart, each fits in one dialogue box, leads to a place on the map, and its gone_after can happen; every node a room change removes exists; every stone and socket of a push-block puzzle has an id and stands on the tile grid, and no room has more sockets than stones; every waystone has a Stone Id of its own, stands clear of walls, has a Waystone entry point with nothing solid on it and is the waystone of its place on the map; every brazier has a Brazier Id of its own and stands clear of walls; every alien pod has a Pod Id, a gift and a message and stands clear of walls and lava; no villager stands on lava; every villager who is a person or an animal has a portrait with three 96 x 96 frames; a villager with a Dialogue File has stages, the first one said from the start, and every id a stage waits for can happen; what a villager's Shown If, Hidden If and Gift If, a sign's Later If, a portal's Gone After, a gong's Appears After, a room change's After and a Crypt Warden's Wakes After wait for can happen, a gong's Prize Item is a real item, and a room change swaps every tile for one just as solid, harmful and wet; each of the three Kingstones lies in exactly one room, clear of walls, or is one villager's gift, and what it waits for can happen |
| the title screen and the victory screen load and the victory screen shows the stats in boxes with pictures (time played reads 1:05 or 1:02:05), counts the quests and pieces of heart and says how much is complete (0 percent for a new game, 100 once everything in the journal has happened); the title menu offers CONTINUE only when there is a saved game, the line under it tells what the chosen line does, and OPTIONS opens its page and Esc closes it; the Controls menu lists the sword's buttons, tells for every action what it does and which gamepad button does it (the line follows the chosen row, and while it waits for a key it says how to keep the old one), Enter then a key changes a button, a button given to another action is taken from it, changes are saved, R puts every button back and Esc closes it; CONTINUE lists the save slots that hold an adventure and each slot line names the level, the time, the place and a star for a won adventure; Esc and BACK go back; NEW GAME lists all three slots with the empty one chosen, a used slot asks to be picked twice, after a win a slot for a new game offers NORMAL and HERO MODE (Esc goes back to the slots), and picking a slot plays in it; pressing Enter on CONTINUE and Enter again on a slot (the keys a player presses) puts the saved game in the title's place without an error and goes on in the room saved last; NEW GAME in an empty slot opens the opening story, whose pictures load at 300 x 130 and whose texts fit in three lines; Enter shows a whole page and then turns it, and Escape skips the rest of the story |
| every sound effect loads, every room has music, and the volumes are applied and saved |
| a new game starts in the village with 3 hearts and no sword, fireflies float over it, and entering a room saves the game; walking into the village's piece of heart counts it and its message says 1 OF 4; four pieces give one more heart |
| the hero walks and turns in top-down rooms; walking up and right faces right, aims up and right and steps as far across as up every frame (no zig-zag); letting go of the two keys one after the other keeps the diagonal; the bow button then shoots up and right with the arrow picture turned that way; in a side-view room, holding up shoots diagonally up |
| the village chest opens and gives the sword; the cottage chests give a key and coins; Tobin's store sells a potion for 20 coins and Hedda's forge the Golden Edge once for 50; what was found, the pieces of heart, the time played and the foes defeated are saved and CONTINUE brings them back; Hedda's forge sells the shield once for 40 coins and it stops a shot from the front, but not one from behind or while the sword swings |
| one sword hit defeats a weak enemy and it is counted as a foe defeated; a mouse click to the left swings left and defeats an enemy there; a right click shoots exactly at the mouse pointer, at a steep and at a shallow angle, each arrow showing its picture turned that way, and the hero turns towards the shot; a hit spurts blood whose drops land as stains, a beaten alien bursts into more than 20 drops, bits and pieces that all land, leaving a pool and stains; with BLOOD off a hit leaves no blood, and a machine does not bleed; holding the sword button charges a spin attack that hits enemies on both sides; with the Golden Edge one swing takes two hearts; a swing cuts tall grass in front of the hero and a spin cuts a bush beside the hero; an alien guard's shield stops a hit from the front but not one from behind or a bomb, and the guard turns towards the hero, slowly; an alien drone circles the hero, stops and turns red, then dives fast, and a hit stops the dive (two hits beat it); an alien hopper hops at the hero in a top-down room too; one hit breaks a pot and it can leave a coin |
| each of the five first creatures (walker, wisp, ghost mage, blood bat, horned brute) shows frames of the right size; the walker steps through its walk cycle, the wisp's flame flickers, the bat flaps its wings, the ghost mage raises its hand to cast, and the brute walks, then lowers its head to charge |
| three quick swings are the three steps of a combo and the third, the finisher, hits twice as hard; three hits in a row are a streak of 3 and the HUD shows 3 HITS; after a rest a swing starts a new combo; a hit gives stamina back; a streak of 8 is FURY with one more damage, the hits of a streak ring higher and the HUD says FURY; a blow to the hero ends the streak, and so does time without a hit, with a word of praise for a good one; a plain swing pushes a creature back and the finisher throws it much further; thrown into a wall, it loses one more heart; a swing right after a dash, or the sword button during it, is a dash strike as heavy as a finisher, and long after a dash a swing is a plain one; a dash through a creature is a perfect dodge: the world slows for a moment, the dash's stamina comes back, the hero stays safe and the next blow, only that one, is a counter twice as hard; the last creature of a fight falls in slow motion, for a moment only; a dropped coin hops out and one that lies there does not; coins picked up one after another ring higher; a heart near the hero flies to them and one far away stays |
| a creature has a health bar, hidden while unhurt, shown over its head once hurt (a boss has none); a walker close to the hero winds up, then leaps at the hero, and a blow during the wind-up breaks it off; an arrow that hits counts in the streak, and in a long streak a power shot flies on into the next creature and hits one harder; a dash starts with a burst of wind, holding the direction after it keeps the hero sprinting faster than a walk, and letting go ends it; in a side-view room down and the sword in the air is a plunge that drops like a stone, the landing shakes a creature close by, the blade hits a creature under it twice as hard, Hydra bounces off it and the plunge counts in the streak |
| an outdoor top-down room has shadows (just under the things in the room), cloud shadows and see-through trees; shadows are long in the morning and evening and short at noon, always away from the upper left; the hero casts one, a bare puff of smoke and the drone (which draws its own) do not, a house counts as lower than its picture and an arrow as flying over the ground; a shadow starts at the feet, the head's lies away from the light and something lifted has its shadow apart; at night the moon casts faint ones and no clouds pass, under rain both fade; a willow turns see-through while the hero is behind it and solid again after, a sign never does; a thrown creature flies up and lands; indoors the light stays put and no clouds pass; a side-view room has none of it |
| a swing of the sword bats an alien orb back the way it came, faster and golden; it hurts the creature it hits twice as hard as a plain hit and is gone, and never hurts the hero; a spin attack bats an orb back too; a shockwave along the ground cannot be batted |
| a new game starts at level 1 with a full stamina bar; a beaten walker gives 10 XP; enough XP gives level 2, a point to spend, full hearts, a burst of light round the hero (gone a moment later), a message and LV2+ in the HUD; CHARACTER is second in the pause menu, and the line under the menu tells what each line opens; CHARACTER opens the HERO page of the HERO screen, with the hero, the level and the points; the frame starts on HEALTH and the screen opens without a tip; pointing the mouse at the stat shows its tip, which says a point can be spent, and moving the mouse off it hides the tip again; Enter on HEALTH spends the point on one more heart, the page shows the new rank and the hero swings the sword; with no point left nothing is raised; the tip of STAMINA tells what it does and what one more rank would give; E and Q turn to the next and the last page; Esc closes the screen and Esc again goes back to the game; a dash uses stamina, with too little the hero cannot dash and the bar flashes, and it fills up again; ATTACK 5 makes every blow a critical hit and ATTACK 0 none; DEFENSE 5 blocks about half the blows and DEFENSE 0 none; the level, XP, points and ranks are saved, and a new game resets them |
| CONTINUE after closing the game goes back to the room saved last, with the hero at its entrance, the coins, level and items kept and every heart full; just after arriving the hero cannot be hurt, and a moment later they can; an old save with only a few values loads (the missing ones start from zero), and a save naming an entrance the room no longer has, or none at all, puts the hero at the room's first entrance |
| talking to Elder Wren shows the dialogue box with the elder's portrait; the mouth opens and shuts while the words appear, then the eyes blink now and then; a speaker without a portrait shows none |
| in Hero Mode a foe of 2 hearts has 3, a blow of 1 costs 2 hearts and hearts drop half as often; a new game chosen as Hero Mode is one, and its slot line says (HERO) |
| every boss has a short title; entering the lair shows the Horned Brute's title card with its name and GUARDIAN OF THE ALIEN LAIR, which goes after a moment while the fight goes on; on a dark screen the card waits until it clears; it goes at once when the boss is gone |
| a beaten boss counts as beaten at once, but its picture stays where it fell, shakes and flashes white, then bursts; a plain creature bursts at once |
| every bounty names a creature of the creature book and its words fit the message box; the bounty board stands in the village with a gold mark; reading it puts up a bounty and the mark goes; the QUESTS page shows the bounty and how far along it is; creatures beaten before do not count, those beaten after do; a message says when it is done, the QUESTS page says so and the mark comes back; reading the board again pays the coins and XP and puts up the next bounty; the bounties are saved with the game |
| an elite creature has three times the health (all of it at first), gives four times the XP, hurts a heart more, glows gold and sparkles; beaten, it leaves a ring of coins and its XP and is counted; rooms pick an elite now and then, never a boss, and none while elites are switched off |
| the village has as many birds as its Birds setting, all on the ground and each on open ground; a bird flies off when the hero comes near; the birds fly off when it rains; a cave has no birds |
| every feat has its own id, a kind the game knows and a name and text that fit; a new adventure has none; beating a first creature earns FIRST FOE with a banner and saves it, once only; HUNTER counts the creatures beaten; the Champion's Crest earns CHAMPION; FEATS in the pause menu opens the FEATS page of the HERO screen, whose tips show a feat done and how far along another is, and which counts the feats earned |
| an outdoor room has rain ready but starts dry; a shower fades in, is heard and splashes on the ground; lightning flashes and dies away; a cave has no rain; back outside during the shower it rains at once; the shower passes and the sound stops; showers start and end by themselves as time goes by, and none start while showers are switched off |
| an adventure starts at 8 in the morning, light; an outdoor room grows dark at dusk and is dark at night, with crickets chirping, the night tune playing (on into the next outdoor room), fireflies, light round the hero (further than in a dark cave) and by every house door; the birds roost at night; it grows light at dawn and is light in the morning, the crickets are quiet and the room's own music is back; caves have no night and keep their own music; silver eels bite more often at night |
| by day the HUD shows a sun and Vesper the stargazer is away; at night the HUD shows the moon and Vesper comes out and asks for the fallen stars; at night a star shard glows in the fields, the woods and on the shore, and the hero picks each one up; all three found is remembered; Vesper is away again by day, and back at night makes the Moon Pendant, which strikes harder at night outdoors but not by day nor in a cave |
| the cottage has a bed the hero can use; the hero sleeps while the world waits and wakes again; sleeping by day wakes the hero after dark with every heart full, the hours slept are not time played and a message says it is night; sleeping at night wakes the hero in the morning; the time of day is saved; the storage chest in the cottage opens its screen while the world waits, lists potions, bombs, scrap and the fish carried, stores one or all and takes one back with the keys, takes back only as many as the bag holds, closes with Esc, and what it holds is saved (an old save has an empty chest) |
| the gate north of the cottage leads to Hydra's farm; facing the field the sword button tills grass, asks for seeds on bare soil without them, plants a seed bought at the seed stand (five to a packet, the kind bought last first), waters it; a watered crop grows in the night and a dry one does not; a ripe crop is picked into the basket and the shipping bin pays its coins and counts it; sprinklers are sold one at a time, take a patch and water the patches round them each morning but not those further away; rain waters every patch; a starmelon grows back after picking; the field, seeds and shipped count are saved (an old save has a field of grass) |
| a stray dog hides in the Whispering Woods and the hero has no dog yet; something is buried there; petting the stray adopts it, it gets up as the hero's dog where it sat, and the QUESTS page tells what it can do; the dog follows the hero, sits when the hero stands still and hops back when it falls far behind; near something buried it digs it up, a potion pops out and the spot is remembered, then it follows again; it comes along into the village but waits outside side-view rooms; near a piece of heart it barks at it, gives up when the hero walks away and lets it be for a while; a dug spot stays dug and the stray is gone for good |
| Hedda the smith works at a forge in the village, which glows at night, and sells mail there; the starmetal mail is not there yet and the hero has no plates; the HUD shows no scrap and the QUESTS page knows nothing of Hedda; her anvil rings when the hero is near; talking to her, the hero meets her and the QUESTS page says why; a beaten alien guard leaves alien scrap, which the hero picks up, the first piece saying what it is for, and the HUD starts counting it; with too little scrap the mail cannot be bought and the hero is told what it costs; with enough the iron mail is bought for 50 coins and 5 scrap, once only, with one plate in place; then Hedda offers the starmetal mail, which tempers it for 120 coins and 15 scrap, with two plates, a new icon and the quest done; then Hedda buys spare scrap, 5 pieces for 30 coins, again and again; without the Golden Edge she offers no blade, with it she offers the Starmetal Edge for 150 coins and 20 scrap, which a message, the HUD and the tip on the ITEMS page name, and one swing of it takes three hearts; a plate takes a blow instead of a heart, the last plate takes part of a bigger blow and a heart the rest; plates mend one at a time, never more than the mail has; the scrap is saved and every plate is back in place in a loaded game |
| on the Sunny Shore a hint to fish shows by Maren's fishing post, without a rod the post only says one is needed, Maren hands over her spare rod, and with it the sword button by the post starts the fishing game for the sea while the world waits: pressing before a bite scares the fish, a fish bites after a while, a bite not hooked in time gets away, a press hooks the fish (at once: a perfect hook, the catch bar starts fuller), holding the button moves the green right and letting go lets it slide back, the catch bar fills while the fish is in the green and drains while it is out, a run held by mashing makes the bar jump up and one not held drops it, keeping the fish in the green lands it, a perch goes into the bag (worth 3 coins, paid when sold) and the kind caught is remembered, a fish kept out of the green gets away, glowing guppies bite more often in the rain, silver eels at night, the golden carp bites only once the four other fish are caught, is worth 100 coins and bites only once, the fish log counts the kinds caught, the sea has its own fish and those of other waters do not bite there, Maren then marvels at the carp, Esc puts the rod away, and talking to Maren sells the catch and says what she paid |
| facing the village pond the hero cannot fish without the rod; with it a hint to fish shows over the hero and the sword button casts a line into the pond while the world waits; pond fish bite there and the fish of the sea and the alien pools stay away; a trout landed goes into the bag; an old boot is tossed back but counts in the fish log; Esc reels the line in; with a creature close by there is no fishing and no hint; in a side-view room the hero can fish the cave pool |
| a fish worth nothing is never kept; Tab opens the HERO screen on its FISH page and the world waits; the tip of a fish never caught says ??? and where it bites; the tip of a fish in the bag tells how many, what one is worth and what all of them are worth; Tab closes it again; the catch is kept in a saved game; a purse too full for even one fish buys nothing, and only the fish whose coins fit are sold |
| the road west of Market Row leads to Meadow Harbor; the doors of the store, the tavern and the inn on Market Row lead inside, and the inn's door back out by the inn; Tobin of the general store buys fish and talking to him sells the catch; Greta sells fish stew, a bowl costs 10 coins, fills every heart and is not kept, and there is always more; the inn has three beds that save; with 5 coins there is no bed and a message says what a night costs; a night costs 10 coins, the hero wakes with full hearts, a message says the journey is saved, and the game is saved at the inn after paying |
| the shallows by the harbor are the sea and past them the water is deep and too deep to wade; a dock goes out over it; from the dock the hero casts into the deep water and the fishing game knows it is deep; the fish of the sea bite there and pond trout do not; Captain Corwin keeps the docks |
| off the docks sea bass, lanternfish and giant tuna bite; deep-sea fish stay out of the sea and fresh water; sea fish bite less often in deep water; the starfin bites only once the three deep fish are caught; Captain Corwin offers his line for eight kinds of fish, seven are not enough and the eighth landed makes a seasoned angler; a plain line drains the catch bar at the usual speed, Corwin hands over his sturdy line and then tells of the starfin, the QUESTS page ticks off his line and his tale starts the starfin quest, and with the line the bar drains more slowly; Tobin sells one shiny lure for 40 coins; with it fish bite sooner, the starfin's runs take more mashing, the starfin can be landed (worth 150 coins, once) and giant tunas bite more often |
| the catch of the day is a fish worth coins and sells for three times its worth while other fish sell for their worth; the FISH page marks it and its tip says so; selling two to Tobin fetches six times its worth and he names the catch of the day; the next day it is another fish |
| Marlow deals cards in the Salty Gull; the first talk tells the rules, then talking opens the card game; without 5 coins there is no game; a game costs 5 coins and turns over a card; no pot can be taken before a right guess; a right guess makes the pot 8 coins and the next one 12; taking the pot pays it; the house wins ties; six right guesses take the top pot of 80 coins; leaving the table takes a pot already won |
| the casino's door on Market Row leads inside and back out by the door; Viola, Silas, the slot machines, the gold slot machines, the blackjack table and the purple table are inside; three crystals are the jackpot (150 times the bet), two cherries pay twice the bet, three different symbols pay nothing; the slot machine pauses the world; no pull without 5 coins; a pull costs 5 coins; the reels stop one by one on a press; Esc leaves; the gold machine plays for 25 a pull; two aces and a nine make 21; an ace and a king are blackjack, which pays two and a half times the bet; over 21 is bust; the dealer draws below 17 and a dealer bust pays twice the bet; a push gives the bet back; a double takes one card and wins twice as much; the purple table plays High or Low for 25 |
| the door of Hearth & Home on Market Row leads inside and back out; the hero can talk to Juniper across the counter; Juniper's catalogue opens and the world waits; the FLOOR page shows the furniture that stands; a sofa costs 120 and goes in the furniture bag; without the coins nothing is bought; the next page shows rugs; Esc leaves the catalogue; the cottage starts furnished and the stove stands in its corner; the planning desk opens decorating; the sofa goes down where it fits, two cells wide, and is solid; nothing stands on the sofa, in the doorway or in a wall; a rug may lie in front of the door; a piece that would shut off a corner of the room cannot go there; a painting does not go on the floor but hangs on the wall; a piece is picked up and moved; putting away sends a piece back to the bag; Esc ends decorating; the furniture of the cottage and the bag are saved; a game saved before furniture starts furnished |
| the rowing boat waits on Meadow Harbor's first dock and the hero can step into it from the dock; it rows to Lighthouse Isle, which has its name, and the hero lands on a dock; the shallows round the isle and its lagoon are a reef, and past it the sea is deep; a boat waits by the isle's dock and rows back to the harbor, where the hero lands by the boat |
| from the isle's beach the hero casts onto the reef; coral snappers, pufferfish, parrotfish and flounders bite there and pond trout do not; reef fish stay out of the sea; the moonray stays away while the lighthouse is dark, comes at night once its lamp burns, but never by day; with the golden hook the catch bar fills faster, and the parrotfish is landed and goes into the bag |
| Keeper Tamsin waits by the lighthouse and asks for the lamp to be lit (the QUESTS page names the lantern); the lighthouse stands dark; its door leads into the tower, a dark side-view climb with the great lamp at the top; without a flame the lamp stays cold and says so; the lantern lights it, the dark in the tower lifts, and the doorway at the foot leads out; outside the lighthouse shines and at night its beams sweep the sea; Tamsin gives her golden hook, the QUESTS page ticks it off, and she tells of the moonray |
| a trophy cabinet stands in the cottage, empty in a new game, and walking up to it says so; beating the Burrower Queen puts her fang in it, which twinkles as it is new; walking up names it and it stops twinkling; after that the cabinet counts its trophies; every boss and the Champion's Crest add one, several new ones are counted, a full cabinet says so, and the trophies and which ones the hero has seen are kept in a saved game |
| standing in front of the potions in Tobin's store shows a tip with their name, price and, with no coins, how many more coins they need; with enough coins the lantern's tip says what it does and to walk into it to buy it; walking away hides the tip; the mouse over the potions points at them and away from them at nothing; walking into the lantern buys it and the tip hides while the message about it shows; in the HUD, the mouse on a heart finds the hearts' tip, on the potions how many there are, on the level the level, and on the lantern's new slot the lantern; the middle of the screen has no HUD tip |
| by day no alien prowler hunts in the fields, at night two do; a prowler's eyes glow over the dark; it stalks the hero, then crouches with its eyes red, pounces at the hero and rests after the pounce; it takes three blows and the creature book counts it; in the morning the prowlers are gone |
| the ITEMS page of the HERO screen lists every item the hero can keep, each with an icon, a text that fits and a hint of where to look; every step of a card on the UPGRADES page is a real item; a found item's tip shows its name and what it does, one not found yet ??? and where to look, potions how many; right, then down, picks the box below; resting the mouse on a box shows its tip beside the box, never over it; a click on the UPGRADES tab turns to it, which tells how many steps of the bow are found and where to look for the next; a click on the X closes the screen |
| a blow of 2 shows a 2 rising over the creature, a hero who loses a heart shows a red -1, the numbers fade away, and with DAMAGE NUMBERS off no number shows |
| text is spaced by the letters' real widths (an I is narrower than an M, a space is 3 pixels), big letters are twice as wide and tall, a character the font does not have shows as ?, small letters show as capitals, and the pause menu's title uses the big letters |
| the east exit of the village leads to the fields; the path north leads to the Whispering Woods, where a burrower cannot be hit and does not hurt while buried, comes up near the hero and spits, and a hit sends it back down; beating every creature there sets the room's Clear Flag, Rowan then hands over the steel arrowheads, and arrows hit twice as hard; at his archery range a sword does not count on a target, an arrow hits one and starts the clock, the targets left are counted, when time is up the targets stand up again, hitting all eight in time wins Rowan's quiver, and with it the bow shoots three arrows; the trail north leads to the Hollow, where the Burrower Queen is safe while buried, comes up near the hero, spits a fan, is not sent down by a hit, calls two burrowers on her next visit, takes them with her when she falls, leaves a heart container and stays beaten; her alien seal breaks with her and the tunnel east leads to the Old Mine, where the hero rides a lift over the lava and another up the shaft, and a rotten plank breaks under the hero and is back later, and with the feather cloak the heat over the first lava pit carries a gliding hero up and they glide into the nook with Doran's savings; the alien door on the east side of the lair stays shut until the Horned Brute falls (and is gone in a save where the brute fell before the door existed) and leads to the Alien Hatchery, where an egg does not hurt and lets out a hatchling that runs at the hero; the room counts as cleared only once every egg and every hatchling is beaten, then the chamber door opens and its chest gives the wind boots, with which the hero walks faster; stairs in the shrine's sanctum lead down to the Sunken Crypt, which is dark: without a lantern the hero sees little and a brazier stays cold, Tobin's store sells the lantern for 30 coins, with it the hero sees far and walking up to a brazier lights it, the kneeling knight stirs and says how many are left, the lantern and a lit brazier give firelight, all four lit wake the Crypt Warden while the seal holds, its fall breaks the seal, the dark fades and the whole crypt is lit, its chest holds a heart container, and the braziers stay lit and the crypt stays lit on the next visit; the shrine's garden leads east to the Proving Ring, where the doorway is open and no foe is out until a sword swing at the gong starts the trial and shuts the doorway; three waves come one after another, each named in a message, the trial is won only once the last wave falls, then the doorway and the prize gate open and the hero takes the piece of heart behind it; on the next visit the trial stays won, no foes or gates are left, and the gong only rings; walking into the village well climbs down into the Old Well, where a springboard throws the hero up onto the plank five tiles higher, and with the jump button held up to the plank seven tiles higher, whose chest holds the big bomb bag: it comes with ten bombs, the hero then carries up to 40, also after loading, and a jump up into the shaft climbs back out to the village; a bomb's blast breaks the cracked wall at the foot of the well and the doorway behind it leads into the Hopper Den, where an alien seal shuts the doorway and the Great Hopper leaps at the hero, its landing sends shockwaves along the floor and a shockwave hurts; at half health it gets angry and calls small hoppers; beaten, it takes its brood with it, leaves a heart container, the seal opens, and it stays beaten; the gap in the shore's west cliff leads to the Gull Cliffs, where an alien skimmer does not dive at a hero above it, stops and aims at a hero below it, dives, climbs back up and flies on, is sent climbing by a hit while it aims and is beaten by two hits; the wind over the alien vent does not lift a hero without the feather cloak, the outcrop's chest holds the cloak, with jump held the cloak glides (a slow fall), the wind carries a gliding hero up, and a glide from the outcrop into the wind, a ride up to its top and a glide west reach the chest on the west cliff top |
| after the Horned Brute the lair's portal opens but burns, throws the hero back and says why; Elder Wren then tells of the three Kingstones, which is remembered, shows three sockets in the HUD and sends the QUESTS page to the Old Mine; the Earth stone in the mine is taken by walking into it and its message counts it; in the crypt a knight kneels asleep, Captain Aldric is not there yet, there is no boss and no seal, and a hit does not hurt it; a brazier lit makes it stir and says how many are left; with all four it rises, seals the way out and shows its health bar; up close it raises its sword and strikes; below half health it calls two hatchlings; when it falls Captain Aldric appears where it fell and the crypt seal breaks; he gives the Sun stone, leaves the crypt and is then in the village; the Sea stone in the Hopper Den stays hidden until the Great Hopper falls, then appears, and the third stone says ALL THREE; a stone taken does not come back; with all three the portal is safe and leads to the mothership; there five knights sleep in alien pods and are not yet by the portal; a sword swing cracks a pod and says to strike again, the third hit breaks it, the knight gives a gift (a potion from Sir Cedric, a heart container from Sir Osric), the screen says so and the knight appears by the portal; a broken pod gives nothing more; with all five free the QUESTS page ticks off the captured knights, and after leaving the room all five still guard the portal and the pods stay broken; in the core the Overmind starts behind its shield, the hero's Kingstones shatter it and the screen says so, wisps come to guard its shut eye, a shut eye cannot be hurt, with its wisps gone the eye opens and an arrow in it hurts; the ending pages the game opens after the Overmind lead to the victory screen, have five pictures of 300 x 130 with texts that fit, and turning the last page ends them |
| while a boss lives, a red alien seal shuts the lair's way back to the fields and a message says the way out is shut; walking into it does not leave the room; once the boss falls the seal shuts down and the way is open, and a beaten boss's room is not sealed again; the Hollow seals its south way (its tunnel east keeps its own seal), the Hopper Den keeps only its own seal, and the Overmind's core is sealed |
| a message stays in its room and the message box never hides the hero |
| talking to a villager opens the dialogue box and pauses the world; the villager says something new after the sword is found; talking to Bessie the goat sends her home and Farmer Bram pays 50 coins, once; every villager has a picture and words and stands clear of walls; every cracked wall has a Wall Id and a picture |
| lava hurts in top-down and side-view rooms, metal spikes hurt |
| the hero can wade into water, and water never hurts |
| a sword cannot break the crystals, arrows can; the bomb button sets a bomb down, its blast breaks the cracked beach cliff and hurts a hero standing too close, and the opening leads into the Sea Grotto, where walking over Old Nell's lucky shell picks it up; Doran the miner asks for his pickaxe, walking over it in the Old Mine picks it up, and he then gives his lucky charm, which makes hearts drop twice as often (at most 80 in 100) and ticks the quest off in the journal; Orla the seer's first talk is free, without coins she tells nothing, for her price she tells the hint for the easiest thing not found yet and repeats it for free, a thing found needs no hint, and once everything is found her crystal shows no more; with the feather cloak a glide reaches each of the four floating pieces of heart (from the Sea Grotto's high ledge, off the Old Well's top plank, and from the top of the wind at the Gull Cliffs and in the Crystal Cave); in the Forgotten Shrine walking into a stone pushes it a tile, a pillar stops it, a stone pushed onto a socket drops in for good and filling every socket breaks the old seal |
| the cave has gravity, the hero can jump, and jumps up through planks; a cave spider drops when the hero walks under it and climbs back up its thread; an alien hopper crouches when the hero comes near, leaps high at them and lands, a hit while it crouches spoils the leap, and two hits beat it |
| the cave chest gives the bow |
| pausing stops the world and the clock for the time played; the pause menu opens OPTIONS, whose line at the bottom tells what the chosen line does, which changes the volume, switches screen shake (and with it off the screen keeps still), blood, damage numbers and flashing (and with it off the hero turns see-through instead of blinking after a hit), steps the text speed through FAST, INSTANT and SLOW (FAST shows the words quicker) and closes with Esc; the pause menu opens the map (the village marked as here and as where the main quest goes on, a ? for the fields, the secret grotto hidden; pointing at the village shows a tip that says you are here and which quest goes on there, pointing at the ? only ???), the QUESTS page of the HERO screen (a quest shows up once heard of, names the place where it goes on, moves on step by step, goes to the end when done; the secrets are counted; the main quest's tip names its place and a finished quest's tip says DONE; with every quest heard of the list is longer than the nine rows that fit, moving down past the last row scrolls it, a click on the little arrow scrolls it back, and down from the last quest goes to the counts and their tips), the CREATURES page of the HERO screen (every enemy scene is listed with a picture and a tip that fits, every creature has a box above the count of kinds beaten; beating an enemy counts its kind, the counts are saved, a beaten kind's tip shows its name and count, an unbeaten one only ???) and the Controls menu, and SAVE AND QUIT saves; walking up to a waystone wakes it, the map then offers every awake waystone, the arrow keys pick one and Enter travels there, and the map offers no travel while a boss fights |
| with one heart left the last heart blinks and beeps; losing every heart shows GAME OVER and restarts the room |
| both bosses show a health bar; beating the Horned Brute opens the portal to the alien mothership; a sentry fires at a hero it can see, not through a wall, and three hits break it; the energy gate blocks the way until both power crystals are shattered; the Overmind's shield stops hits until its eye opens; beating it starts the escape from the falling ship: a clock runs and the screen says to run, the escape has its own music, there is no waystone travel, a piece of the ceiling that lands on the hero hurts, when the clock runs out the hero tries again from the core with the full time, a saved game goes on with the escape, the aliens in the great hall have fled, eight heaps of wreckage lie across it and block the straight way down, and the portal home ends the adventure, is remembered and plays the victory fanfare; a saved game then goes on at home in the village, where the five knights stand, Elder Wren, Mira and Pip speak of the victory, the sign by the start welcomes the hero home, the fields are called GREEN FIELDS and have no purple ground or alien walls left, and the lair's portal is gone |
| the silver gong in the Proving Ring stays away until the end of the adventure; then a sword swing at it starts the Champion's Trial and shuts the gate, the Horned Brute, the Burrower Queen and the Crypt Warden come one after another, each with its health bar, none of them is remembered as beaten, the trial is won with the Champion's Crest, a message names it, and with the crest the hearts mend |
| before the end a rockfall in the Sunny Shore's east cliff blocks the way and its sign says so; after it the rocks are gone, the sign points east and the way leads to the Fallen Ship, where burning heaps of hull lie and a chest holds the scout eye, named in a message; with the eye the map marks the 3 hidden things on the shore, never the mothership (gone after the end), and counts HIDDEN 22; Orla no longer sells the mothership's hint; Elder Wren and Pip talk about the wreck |

The tests never touch your own saved games or settings: they save into
`user://test_save_game.cfg` and `test_save_game_2.cfg` (deleted at the end)
and put back any setting they change.

Reading the output: one line per test, `PASS` or `FAIL`. Under a `FAIL` line
each `-` line names one thing that did not happen. Example:

```text
  FAIL  test_chest_gives_the_sword
        - walking into the chest opens it
RESULT: FAIL - 15 passed, 1 failed. Each FAIL line above says what did not work.
```

That means the game itself changed: here the chest no longer opens when the
hero walks into it. Think about what you changed last (the chest scene, its
collision shapes, the hero's collision layer ...). If you changed the game on
purpose, for example moved the chest, the test has to change with it: ask
Claude to update `tests/run_tests.gd`.

The game tests also fail when Godot prints an engine error line while they
run (`ERROR:`, `SCRIPT ERROR:`); those lines are shown under "The game printed
engine errors".

| Exit code | Meaning |
|---|---|
| 0 | Every test passed |
| 1 | At least one test failed, or Godot printed an error |
| 2 | The tests could not run, usually because no Godot program was found |

It runs on GitHub after every push, and as part of step 5 of `check_all.sh`.
On your own PC it finds Godot the same way as the engine test:

```text
GODOT="/c/path/to/godot.exe" bash tools/godot_tests.sh
```

`bash tools/godot_tests.sh --help` lists the other settings.

**Screenshots.** After the tests, GitHub starts the game once more in a
virtual screen (`tests/take_screenshots.tscn`; which pictures, in order, is in
`tests/take_screenshots.gd`, and the tools and longer sequences it uses are
in `tests/screenshot_base.gd`) and takes a picture of the
title screen, the save slots, NORMAL and HERO MODE for a new game, the first page of the opening story, every room, the pause menu, the OPTIONS page, damage numbers over a creature and the hero, the finisher of the sword's combo with the streak in the HUD and a streak long enough for FURY, the long shadows of the late afternoon and a willow turned see-through with the hero behind it, an elite alien walker glowing gold, the banner of a feat just earned, the ITEMS page of the HERO screen with the sword's tip and with the tip of the lantern not found yet, the UPGRADES page, the map, the map's tip for the place the hero is in, the QUESTS page of the HERO screen, the CREATURES and FEATS pages of the HERO screen with a tip, the HERO page of the HERO screen, the burst of light at a new level, the level and stamina bars in the HUD, a conversation, a bomb going off,
a cave spider dropping, the shield stopping a shot, the sword batting an alien orb back at a sentry, the Whispering Woods, Rowan's archery range with its clock running, a burrower bursting out, the Hollow, its alien seal and the Burrower Queen spitting, the Old Mine with its lift, ledge and breaking planks, Doran's pickaxe in the mine and Doran in the village, a waystone and the map offering travel, the Horned Brute's title card as its fight starts and its last moments before it bursts, the bounty board with its gold mark and a bounty just put up, a shower of rain over the village, the village at dusk and at night, the hero by the cottage bed and asleep, Vesper the stargazer talking at night, a star shard glowing in the woods, an alien prowler crouched to pounce at night, the stray dog in the woods being petted, the hero's dog sitting beside the hero, digging something up and what it found, Hedda the smith's forge with a piece of alien scrap, Hedda talking, the hero's steel plates in the HUD with one knocked away, the Starmetal Edge on Hedda's table and its violet swing, Orla the seer telling a hint, the portal, the Alien Hatchery with a fresh hatchling and its back chamber, the Sunken Crypt in the dark, by lantern light and at the cracked stone of its hidden tomb, its kneeling knight, the Crypt Warden raising its sword, Captain Aldric talking and then in the village, the Proving Ring before its trial and during the second wave, the Old Well and a springboard throwing the hero up, the cracked wall at its foot, the Great Hopper's shockwaves and the Great Hopper angry with its brood, Maren's fishing post on the Sunny Shore, the fishing game while the golden carp is reeled in and the golden carp landed, the hint to fish by the village pond, a line cast into the pond with the fishing box at the top of the screen, a brook trout landed, the FISH page of the HERO screen with a catch in it, Meadow Harbor's street, its docks and Captain Corwin, a line cast into deep water off a dock, Tobin's general store, the Salty Gull tavern and Greta talking, the Rose and Anchor inn with the hint to rest by a bed, Captain Corwin's deal for his sturdy line, the starfin landed off a dock, the FISH page with the deep-sea fish, Marlow telling the rules of High or Low, a game of High or Low after a right guess, the Lucky Star casino, Viola at its door, the slot reels spinning, a jackpot, a hand of blackjack, Hearth & Home, Juniper talking, the furniture catalogue on the sofa, decorating the cottage at the planning desk and the cottage after, the gap in the shore's west cliff, the Gull Cliffs, the hero gliding up the wind over the alien vent and the west cliff top, the heat over the Old Mine's lava lifting the hero towards the nook, the Crystal Cave's alien vent and its piece of heart, the mothership, a captured knight in an alien pod, the pod's glass cracking and breaking, the five freed knights guarding the portal and one of them talking, an alien canister breaking, the Forgotten Shrine before and
after its puzzle, the final boss, the Kingstones flying into its shield and shattering it, the wisps that guard its shut eye, the escape starting in the core and the
great hall with its wreckage and a falling piece, the knights home in the village after the end, the Champion's Trial with the Horned Brute out and the Champion's Crest won, the trophy cabinet in the cottage with all six trophies, Lighthouse Isle with its dock, its lighthouse and Keeper Tamsin, a cast onto the reef, the dark climb inside the lighthouse and its great lamp lit, the lighthouse shining at night, the Green Fields after the end, the Fallen Ship and the map with the scout eye's sparkles, the five ending pages, and
the victory screen. Open the run on the
**Actions** tab and download **screenshots** under "Artifacts" to look at the
game without opening Godot. This step never turns the check red.

## Automatic checks on GitHub (CI)

`.github/workflows/ci.yml` makes GitHub run the checks on its own computers
after every push, for every branch, and for every pull request. It can also
be started by hand.

| Job (as GitHub shows it) | What it runs | When it is red |
|---|---|---|
| Project checks (structure, names, links) | The tools' own tests, the folder check (`scaffold.py --check`) and the health check | A health-check or folder error, or the check tools themselves are broken. The errors are listed with the same "what" and "fix" text as on your PC |
| Code style (tidiness only, cannot break the game) | `gdformat --check` and `gdlint` | Never. Style findings show as yellow warnings titled "Code style". Tidy up when you have time |
| Godot engine (import, load every file, run, export) | Downloads exactly the Godot version named in `.godot-version`, runs `tools/godot_check.sh` in strict mode, the game tests (`tools/godot_tests.sh`), the engine check's self-test, and takes the screenshots | The real engine found a problem: a script that does not load, a missing file, an error while the game runs, a problem in the exported game, or a game test that failed ([reading a failed game test](#the-game-tests-godot_testssh)) |

Where to see the results:

1. Open the repository on GitHub and click the **Actions** tab.
2. Every push is one row. A green check mark means all checks passed. A red
   cross means something failed.
3. Click the row, then the job with the red cross, to read its output.
   Problems found by the health check are also shown as annotations on the
   run's summary page.
4. When the engine job fails or is stopped, Godot's log files are attached to
   the run as a downloadable artifact named `godot-check-logs` on the summary
   page.
5. The pictures of the title screen and every room are attached to every
   run as an artifact named `screenshots`.

A red cross does not damage anything. It means: fix the reported problem and
push again.

## Exporting the game (making the playable build)

"Exporting" turns the project into a game other people can start without
Godot. Two export presets are ready in `export_presets.cfg`: **Windows
Desktop** and **Linux**.

**Once per computer: install the export templates.** Godot needs extra files
(the "export templates") to build a game. In Godot open **Editor > Manage
Export Templates...** and install the templates for 4.7.2. If the window says
it is offline, click **Go Online** first. The templates must be the same
version as Godot.

**Every time you want a build:**

1. In Godot open **Project > Export...**.
2. Select the preset on the left, **Windows Desktop** or **Linux**.
3. Click **Export Project...**. The file name is already filled in
   (`builds/windows/rpg_game.exe` or `builds/linux/rpg_game.x86_64`). Untick
   **Export With Debug** for a build you give away, then click **Save**.
4. Give the whole folder (`builds/windows/` or `builds/linux/`) to the player,
   for example as a zip file. The game data is a separate `.pck` file next to
   the program, and the game does not start without it.

Notes:

- `builds/` is never committed: git ignores everything in it except the
  placeholder files. Keep the builds you want to share somewhere else too.
- The presets leave `tests/` out of the exported game.
- A Mac build is not set up. It needs its own preset (**Add...** in the export
  window) and signing, which is a topic of its own.
- The Windows program gets its icon from `icon.svg` by itself. You do not need
  an `.ico` file.

**What the export check on GitHub proves, and what it does not.** Step 4 of
the engine test packs the game data with a preset and starts the game from
that pack. That catches the most common export problem: a file the game needs
but the export leaves out. It does not build the `.exe`, because that needs the
export templates, and it does not test on Windows or on a Mac. So after an
important change, export once yourself and start the build.

## Protecting the main branch (recommended once)

Right now the repository's default branch is the branch the AI sessions work
on, and nothing stops a commit with a red check from landing there. That is
fine while the project is being set up. Once the game work starts, it is
worth having a stable branch that only receives work that passed every check.
This is your choice; nothing here sets it up for you.

1. On GitHub, create a branch named `main` from the current state (the branch
   menu on the repository's front page: type `main` and choose **Create
   branch**).
2. Open **Settings > General** and set the default branch to `main`.
3. Open **Settings > Branches** (on some accounts it is under **Settings >
   Rules > Rulesets**) and add a rule for `main` that requires a pull request
   and requires these status checks to pass: "Project checks (structure,
   names, links)" and "Godot engine (import, load every file, run, export)".
   The code style job never fails, so it does not need to be required.

From then on, work happens on other branches and reaches `main` only through
a pull request whose checks are green. GitHub's menus change from time to
time; if a name above differs, look for "branch protection" in GitHub's help.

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

### A data file is missing in the exported game

- **Symptom:** a file loads fine when you press Play in Godot, but the
  exported game cannot find it. On GitHub the engine job fails in step 4
  ("Export check") with "The exported game printed ... error line(s)".
- **Cause:** Godot only packs files it treats as resources. Plain `.txt` and
  `.cfg` files are left out unless you ask for them, and so is the `.csv`
  itself (Godot turns every `.csv` into a translation and packs only that).
- **Fix:** use `.json` or `.tres` instead. This is why the health check does
  not accept `.txt` / `.cfg` files in `data/`, and `.csv` files outside
  `data/localization/` (PLACE001). If you really need a plain text file in the
  game, open **Project > Export...**, select the preset, open the
  **Resources** tab and add it to "Filters to export non-resource
  files/folders".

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
- **Cause:** two scripts contain the same `class_name` line, or a `class_name`
  has the same name as an autoload. Usually a script was copied and the copy
  still has the old class name.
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

### Script error: has no static type

- **Symptom:** a script will not run. The error ends with "(Warning treated as
  error.)", for example `Variable "speed" has no static type.`
- **Cause:** the strict typing setting. A variable, parameter, function or
  loop variable has no type.
- **Fix:** add the type. See [Strict script typing](#strict-script-typing).

### The health check says CANNOT RUN

- **Symptom:** the output starts with `CANNOT RUN:` and the exit code is 2.
- **Cause:** the command was not run on this project, or
  `tools/project_layout.json` is missing or has a mistake (often a missing
  comma or quote after a hand edit).
- **Fix:** the message names the reason. Run the command from the project
  folder. If the layout file is broken, fix the spot the message points at, or
  get the last good version back with `git checkout -- tools/project_layout.json`.
