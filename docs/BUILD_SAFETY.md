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
`tests/run_tests.gd` holds the tests. They are spread over several files
that build on each other: the checks of every room in `tests/room_checks.gd`;
the rowing boats, Verdant Isle, the Jungle Temple, Thornmaw, Coral Isle,
the Tide Temple, King Pincer, Ember Isle, the Ember Temple and Cinderhulk
in `tests/isle_tests.gd`; Blackgale Rock, its cannons, the fort's locked
gates, Bosun Wren and Captain Vex in `tests/fort_tests.gd`; the boat to the
Eye of the Storm, Thalassor, the end of the story and the calm sea after it
in `tests/storm_tests.gd`; the Champion's Ring and the Champion's Trial in
`tests/trial_tests.gd`; the pieces of heart that are given, dug up, guarded
by a cannon or sold, and Vex's chart and the corsairs' hoard, in
`tests/piece_tests.gd`; the corsair grapple, the four islets it reaches
and the Smugglers' Grotto with its long chain in `tests/grapple_tests.gd`; wading, fishing (on the shore, by the farm pond and
off the piers), the bag of fish, Sunhaven's store, tavern and inn, the card
game and saves brought over from the game's old name in
`tests/life_tests.gd`; levels, stats and text,
the save slots, OPTIONS, the ITEMS page, Hero Mode, the boss title card, the
bounty board, portraits, elite creatures and feats in `tests/level_tests.gd`;
the Lucky Star casino in `tests/casino_tests.gd`; Hearth & Home, its clothes
rack and decorating the cottage in `tests/decor_tests.gd`; Hydra's farm and the storage chest in
`tests/home_tests.gd`; the shadows on the ground, the cloud shadows and
see-through palms in `tests/depth_tests.gd`; the sword's combos, the streak,
health bars, wind-ups, the sprint, the dash strike, the perfect dodge and
flying loot in `tests/combat_tests.gd`; day and night, Vesper's fallen stars,
the cottage bed, the shade panther, rain and birds in `tests/night_tests.gd`;
the stray dog and the hero's dog in `tests/dog_tests.gd`; the trophy cabinet,
the shop and HUD tips, the Controls menu, the long quest list, the map's tips
and the shading of the ground in `tests/trophy_tests.gd`; Hedda the smith,
scrap, the mail and the Starmetal Edge in `tests/smithy_tests.gd`; the
creatures' animations and batting shots back in `tests/creature_tests.gd`;
and what the tests share in `tests/game_test_base.gd` (its `ROOMS` list names
every room the tests check). Each test starts a room, moves the hero by
pressing the same buttons a player would, and checks the result:

| Test checks that ... |
|---|
| every room in `ROOMS` uses `room.gd`, has a music track and is on the map; its entry points are clear of walls, its edge is closed but for its exits, and every exit and house door leads to a room and an entry point that exist; villagers have a picture, a portrait and something to say and can be reached; star shards, dig spots, waystones, beds, rowing boats, braziers, archery ranges, push-block puzzles, quest items and mooring posts (each on open ground, with room to land beside it, and within the grapple's reach of the ground around another post: the long chain's reach when either post has Long Chain on) are set up right; every id the quest journal and the villagers' dialogue files wait for can happen, and Orla has one hint for every secret and piece of heart; the pieces of heart (lying about, given by a villager, sold or buried) make whole hearts and are all listed in the journal; every fish of `data/items/fish.json` bites in the water of some room |
| the title screen shows the game's name and the mouse buttons and plays its music; OPTIONS opens over it; every sound loads and the volumes work and are saved; NEW GAME opens the opening story, whose pages type out, turn and can be skipped, with pictures of 300 x 130 and texts that fit; the ending has five pages and then the victory screen, which shows the stats in boxes (time played reads 1:05 or 1:02:05) and how much is complete (0 percent for a new adventure, 100 when everything is done); the save slots on the title (CONTINUE, NEW GAME, HERO MODE after a win) work; the Controls menu lists the buttons, changes one, saves it and puts every button back |
| a new game starts in Sunhaven with 3 hearts and no sword, little lights drift over the town, its music plays and entering a room saves the game; a welcome sign stands by the start; Keeper Tamsin waits by the lighthouse and hands Hydra a sword; the piece of heart in Sunhaven is picked up, counted and taken for good, and four pieces give one more heart |
| the hero walks and turns; a bush stops the hero, and walking into its corner slides round it; dash and the OK button both dash, covering ground quickly; walking up and right faces right, aims up and right and steps as far across as up every frame; letting go of the two keys keeps the diagonal aim, and the arrow flies and points that way |
| the chest on the clifftop of Palm Shore opens and holds a key; the cottage chests give a key and coins; Tobin's store sells a potion for 20 coins (10 are not enough) and Hedda's forge the Golden Edge once for 50 and the shield once for 40; the shield stops a shot from the front, not from behind, and is down while swinging; the saved game remembers keys, coins, potions, pieces of heart, the Golden Edge, the stats and opened chests, and CONTINUE starts in the room saved last |
| one sword hit defeats a weak enemy and counts it; a click aims the sword and the arrow at the pointer; the spin attack hits both sides; the Golden Edge takes two hearts a swing; a swing cuts tall grass in front, a spin cuts a bush; the corsair's buckler stops a hit from the front but not from behind or a bomb blast, and the corsair turns slowly; a gull circles, glares, dives and is stopped by a hit; one hit breaks a pot, which can leave a coin; blood spurts and stains, a beaten creature bursts, nothing bleeds with BLOOD off |
| the east road out of Sunhaven leads to Palm Shore; the cottage door leads inside; the storehouse stays locked without a key, opens with one (using it up) and stays open; its chest holds a heart container; the way out leads back to Sunhaven |
| Guard Oswin in Sunhaven shows a hint, talks while the world waits, Enter shows the whole line, and the guard says more once the bow is found; Orla the seer's first talk is free, a hint costs Orla's price once, is repeated for free, and the seer knows when everything is found |
| the message box moves to the top when the hero is low on the screen, so it never hides the hero |
| lava hurts and the hero blinks after a hit; a sword does not break a crystal, an arrow does; a bomb breaks a cracked wall, which is remembered, and hurts a hero standing next to it; metal spikes hurt |
| pausing stops the world and the clock for the time played; the pause menu opens OPTIONS (music, screen shake, blood, damage numbers, flashing, shadows, text speed), the map (Sunhaven marked as here, a ? for Palm Shore, tips for the places), the Controls menu and the QUESTS page (the main quest sends the hero to Tamsin, then after the shards; a long list scrolls); the creature book counts a beaten corsair; a waystone in Sunhaven wakes and the map sends the hero to Palm Shore, but not while a boss fights; SAVE AND QUIT saves |
| a potion refills every heart when the last one is lost; the last heart blinks and beeps; without a potion GAME OVER shows and the room starts again with full hearts and its music |
| a save from the game's old name is copied over once, keeping the old one as a backup |
| the hero wades into the shallows without being hurt |
| Maren and the fishing post are on Palm Shore; without a rod the post says one is needed; Maren hands over the spare rod; the fishing game: a bite, the perfect hook, the balance bar, a run mashed through and one lost, a fish landed and one that gets away; glow guppies bite more in the rain and silver eels at night; the golden carp can be landed and is worth 100 coins; the sea has its own fish; Maren buys the catch |
| facing the farm pond the hero cannot fish without the rod; with it the sword button casts a line into the fresh water; pond fish bite, sea fish do not; an old boot is tossed back; no fishing with a creature close by |
| the FISH page of the HERO screen (Tab) counts the fish and what they are worth; a fish worth nothing is never kept; the catch is kept in a saved game; a purse too full buys nothing |
| the doors of the store, the tavern and the inn lead inside and back out; Tobin buys fish; Greta's fish stew costs 10 coins and fills every heart; the inn's three beds cost 10 coins a night (5 are not enough), fill every heart and save the game |
| the shallows by the harbor are the sea, past them the water is deep and too deep to wade; from a pier the hero casts into the deep water, where the fish of the sea bite; Captain Corwin keeps the docks |
| deep-sea fish bite off the piers; Corwin gives the sturdy line for eight kinds of fish and then tells of the starfin; the line drains the catch bar more slowly; Tobin's shiny lure costs 40 coins, makes fish bite sooner and giant tunas more often; the starfin can be landed and is worth 150 coins |
| one fish a day is the catch of the day and sells for three times its worth; the FISH page and Tobin name it; the next day it is another |
| Marlow deals High or Low in the Salty Gull: the first talk tells the rules, a game costs 5 coins, right guesses grow the pot (8, 12 ... 80 coins), ties lose it, and leaving takes a pot won |
| a beaten sand crab gives 10 XP; enough XP gives level 2, a point, full hearts and a burst of light; the HERO page shows the level, raises HEALTH for a point, and tips tell what each stat does; a dash uses stamina; ATTACK and DEFENSE change critical hits and blocks; the level and stats are saved |
| an I is narrower than an M, big letters are twice the size, small letters show as capitals |
| a saved game continues in the room saved last with everything kept, full hearts and a moment safe from blows; old and odd saves load |
| a blow of 2 shows a 2 over the creature, the hero's lost heart a red -1; none with DAMAGE NUMBERS off |
| the ITEMS page lists every item, each with a picture and a hint where to look; found items say what they do; the BOW card counts the bow; every upgrade step is an item |
| Hero Mode gives foes half as much health again, costs twice the hearts, drops hearts half as often and shows (HERO) on the slot |
| a boss's title card comes up with its name and title and goes after a moment (not while the screen is dark); a boss has no small health bar |
| a beaten boss counts at once, stays a moment, shakes and flashes white, then bursts; a plain creature bursts at once |
| every bounty names a creature of the creature book; the bounty board stands in Sunhaven with a gold mark; reading it puts up a bounty, creatures beaten after count, the board pays coins and XP, the next one goes up, and bounties are saved |
| Keeper Tamsin shows a portrait whose mouth moves while the words appear and whose eyes blink |
| an elite creature is tougher, glows gold, hurts more, gives four times the XP and leaves a ring of coins; never a boss, none when switched off |
| every feat has its own id and a kind the game knows, and its words fit; beating a first creature on the shore earns FIRST FOE with a banner, once; the FEATS page shows it |
| the Lucky Star's door leads inside and back out; the slot machines (5 a pull, 25 on the gold ones) pay for three of a kind; blackjack pays a blackjack, a win, a push and a double; the purple table plays High or Low for 25 |
| Hearth & Home's door leads inside; Juniper's catalogue sells a sofa for 120; Esc leaves |
| the clothes rack in Hearth & Home opens; later outfits are not out yet; an outfit not owned cannot be worn; TIDE TEAL costs 120 and goes on at once, dyeing the hero in the world and the picture on the rack; Hydra's own colours and owned outfits go on for free; STORM VIOLET comes in after the storm; the outfit worn is saved, and one not owned is never loaded on |
| the cottage starts furnished; the planning desk opens decorating; a sofa fits, is solid and can be moved or put away; paintings hang on the wall; nothing stands on the sofa, in a wall or in the doorway, nor shuts off a corner; the furniture is saved |
| the gate north of the cottage leads to the farm; grass is tilled, a seed planted and watered; a watered crop grows in the night, a dry one does not; a ripe crop is picked and the shipping bin pays for it; seeds and sprinklers are bought at the stand; a starmelon grows back; sprinklers water the patches round them; rain waters every patch; the farm is saved |
| the storage chest in the cottage keeps goods, potions and fish, takes back only what the bag can hold, and is saved |
| an outdoor room has shadows, cloud shadows and see-through palms; shadows are long in the morning and evening, short at noon, faint under the moon and gone under rain clouds; a palm in Sunhaven turns see-through when the hero is behind it; a thrown creature flies up and lands; with SHADOWS off there are none |
| three quick swings are a combo whose third, the finisher, hits twice as hard and throws creatures (one more heart against a wall); hits make a streak shown in the HUD, giving stamina back, ringing higher and turning to FURY; a dash strike, a perfect dodge (the world slows, the next blow is a counter twice as hard); the last creature of a fight falls in slow motion; coins hop out, ring higher and hearts fly to the hero |
| a creature's health bar shows once it is hurt; a crab close to the hero winds up and rams, and a blow breaks it off; arrows count in the streak and a power shot flies on; a sprint after a dash is faster than a walk |
| the day starts at 8; Sunhaven grows dark at dusk, with crickets, fireflies, the night tune and light round the hero and every door, and light again at dawn with its own music; indoors there is no night |
| by day the HUD shows a sun and Vesper is away; at night the moon, Vesper asks for the fallen stars, and the three star shards glow and are picked up; Vesper makes the Moon Pendant, which strikes harder at night outdoors |
| the cottage bed puts the hero to sleep while the world waits, waking after dark by day and in the morning at night with every heart full; the hours slept are not time played |
| by day no shade panther hunts on Palm Shore, at night one does; its eyes glow, it stalks, crouches, pounces and rests, takes three blows and is gone in the morning |
| a shower fades in, is heard, splashes and brings lightning, then passes; no rain indoors |
| Sunhaven has birds on open ground that fly off when the hero comes near or it rains; no birds indoors |
| a stray dog hides on Palm Shore; petting it adopts it, and the dog follows, sits, hops back, digs up something buried on the shore and comes along to Sunhaven, where it barks at the piece of heart; the stray is gone for good |
| a trophy cabinet stands in the cottage, empty at first; Thornmaw's thorn appears in it and twinkles; every boss and the Champion's Crest add a trophy; the trophies are saved |
| standing by Tobin's potions shows their tip (price, what they do, how to buy); the mouse points at shop items and at the HUD's hearts, potions, level and item slots |
| the outdoor rooms lay their wavy edges and shadows over the tiles, the indoor rooms do not; an island room is shaded too, the beach meets the sea, and a plant cut on the sand leaves plain sand |
| Hedda works at the forge in Sunhaven, which glows at night; a beaten corsair leaves scrap iron, counted in the HUD; the iron mail (50 coins and 5 scrap) gives a steel plate, the starmetal mail (120 and 15) two; Hedda buys scrap; the Starmetal Edge (150 and 20) takes three hearts a swing; a plate takes a blow and mends after a while; scrap and plates are saved |
| every creature shows frames of the right size: the crab scuttles, the slime oozes, the jellyfish pulses, the bat flaps, the gunner raises its blunderbuss to fire |
| a swing or a spin bats a creature's shot back, faster and golden, hurting the creature it hits twice as hard and never the hero; a shockwave along the ground cannot be batted |
| the boat at the end of the first pier in Sunhaven waits until Tamsin has handed over the sword, then rows the hero to Verdant Isle; the boat there rows back to the first pier |
| in the Jungle Temple the rune gate is shut until the push block slides onto the socket; the chest behind it holds the bow; the hall's north gate stays shut until both power crystals are shattered (a sword bounces off them, an arrow breaks them) |
| Thornmaw waits in its lair and a storm seal shuts the door; nothing hits it under the ground; it bursts out, a sword hurts it, it spits a fan of seeds; when it falls the seal breaks and the Jungle Sun Shard lies there; walking over it picks it up (one shard of three) |
| the boat at the end of the second pier waits for the first Sun Shard, then rows the hero to Coral Isle, where Old Nerys lives by the pier; the boat there rows back to the second pier |
| in the Tide Temple a chest holds bombs and a bomb breaks the cracked wall in the east; the block slides up, over the bridge and into the rune socket, which opens the hall's south gate; a blast opens the alcove with the big bomb bag |
| King Pincer waits in its lair behind a storm seal; sword and arrow clang off its shell, a bomb hurts it; it winds up and charges, and a charge into the wall leaves it dizzy; dizzy, a real swing of the sword hurts it; badly hurt, it blows bubbles as it gets up; when it falls the seal breaks and walking over the Tide Sun Shard picks it up |
| the boat at the end of the third pier waits for the second Sun Shard, then rows the hero to Ember Isle, where Sooty Pell keeps camp; the boat there rows back to the third pier |
| a dash ends in a river of lava two tiles wide and the lava burns; in the wind boots the dash crosses it unhurt; a plain dash crosses a stream one tile wide unhurt |
| in the Ember Temple the old fire burns and both braziers across the lava are cold; a plain arrow stops at a cold brazier and does not light it; an arrow shot through the old fire catches and lights the brazier it reaches; with both lit the gate to the lair opens; the forge's chest holds the wind boots and a blast opens the alcove |
| Cinderhulk sleeps on one knee and does not hurt; a storm seal shuts the door; it wakes when the hero comes near; a swing of the sword hurts it; its smash sends fire waves rolling out; a third of its health gone, it kneels; when it falls the seal breaks and walking over the Ember Sun Shard picks it up |
| the boat at the end of the fourth pier waits until the lighthouse is lit, then rows the hero to Blackgale Rock, where it storms; the boat there rows back to the fourth pier |
| a cannon in the armory fires while the hero is in reach; a cannonball batted back flies home and wrecks its cannon; a bomb wrecks one too |
| a common key does not open the keep gate; the chest in the armory holds a key that opens the cell; Bosun Wren can be talked to through the bars and, freed, gives the captain's key and the corsair grapple; the captain's key opens the keep gate |
| Captain Vex waits behind a storm seal; a blow from the front is parried, but Vex is slow to turn and a blow from behind lands; a slash hurts a hero in front, then Vex stands open and a blow lands; a third of Vex's health gone, Vex kneels and two corsairs come running; when Vex falls the seal breaks and a heart container is left |
| the boat to the Eye of the Storm waits at the end of the Blackgale jetty until Captain Vex is beaten, then rows the hero into the storm, and a boat there rows back |
| Thalassor sleeps under the whirlpool (no boss bar, nothing reaches it) and rises when the hero comes near; its scales turn the sword while its eye is shut, but a bomb hurts; it opens its eye to spit a fan of water orbs, and one batted back leaves it reeling and hurt, open to the sword |
| Thalassor aims and its head crashes down on the hero, which hurts; then it lies dazed, a blow lands, and it swims back to the whirlpool |
| Thalassor calls lightning: rings warn first, then the bolts strike and hurt a hero who stayed in the ring |
| a third of Thalassor's health gone, it dives under the whirlpool where nothing reaches it, two storm gulls come, and it rises again; when it falls the storm breaks (`storm_broken`) and the adventure is won |
| after the end the Eye is calm: no Thalassor, a new name, no storm |
| after the end a boat on the south beach of Sunhaven rows the hero to the Champion's Ring, where the gong waits and a boat rows back |
| the sword strikes the gong and the Champion's Trial begins: the five echoes rise one after another in the middle of the ring, each with its round on its title card and its health bar; an echo has no Boss Id, saves nothing and leaves no heart container or shard; what it called up fades with it and hearts fall before the next; beating the fifth wins the Champion's Crest and the ring's music comes back |
| won again, the trial pays a purse of coins; falling in the middle of it starts the ring again, with the gong still and no echo left |
| once the Great Light shines, Old Nerys tells of the moonray (which needs the light); caught, it earns a piece of heart at the next talk, only once, and the journal counts it |
| the dog digs up a piece of heart on Verdant Isle; one spot dug up does not finish the dog's quest, all five do |
| Gunners' Point on Blackgale Rock is open ground with deep water on both sides; its cannon fires down the spit, a ball batted back with a real sword swing wrecks it, and the piece at the tip is taken |
| Tobin sells one piece of heart for 250 coins (249 are not enough); it is sold once and gone for good |
| beaten, Captain Vex leaves a chart; picked up, it starts the hunt for the corsairs' hoard in the journal (leading to Coral Isle); after an older game beat Vex without the chart, it still lies on the keep |
| the hoard on Coral Isle is hidden, even from the dog, without the chart; with it the dog smells it, and it holds the scout's spyglass and coins and finishes the hunt |
| without the grapple its button does nothing; with it the button throws the hook, which catches on the far post of the pond on Verdant Isle; on the rope nothing hurts the hero, who lands on the island and is pulled back to the bank the same way |
| the hook clinks off a tree and comes back with the hero standing still; it dazes a crab and drags it closer, a dazed crab does not hurt to touch, and the daze wears off |
| the hook snags a coin and a heart lying on deep water, and brings both back to the hero, who picks them up and stays put |
| on each of the four islets (Verdant Isle's pond, Coral Isle's sandbar, Blackgale Rock's wreck, Gull Rock off Sunhaven) the rope lands the hero beside the post, the piece of heart lies a few open steps away and is picked up, and the rope takes the hero back to the shore |
| an open way leads from the wreck islet to the sea gate of the Smugglers' Grotto; in the cave the rope pulls the hero from post to post to the north rock, whose chest holds a key, and on to the landing, where the key opens the gate to the hoard; the gate stays open, and back from the hoard the hero stands north of it |
| two elite corsairs guard the hoard; the rope pulls the hero to the hoard island; without the long chain the hook falls short of the strongbox post; picked up, the long chain makes the grapple reach further, the hook then reaches the strongbox post, and the strongbox holds 200 coins |

The tests never touch your own saved games or settings: they save into
`user://test_save_game.cfg` and `test_save_game_2.cfg` (deleted at the end)
and put back any setting they change.

Reading the output: one line per test, `PASS` or `FAIL`. Under a `FAIL` line
each `-` line names one thing that did not happen. Example:

```text
  FAIL  test_chests_give_items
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
in `tests/screenshot_base.gd`) and takes pictures of the title screen, the
Controls menu, the save slots and HERO MODE, the opening story; Sunhaven
(the start, Tamsin's sword, Market Row, the harbor, the lighthouse by day and
by night, Hedda's forge yard) and Palm Shore (the clifftop, the beach, Maren's
jetty); the sword's spin, finisher and FURY, cut grass, arrows aimed with the
mouse, the creatures, blood, damage numbers, a new level, an elite and a feat
banner; the cottage, its bed and the hero asleep, the storehouse, the farm and
its seed stand; the fishing game on the shore, by the pond and off the piers,
the golden carp, the starfin and the FISH page; the store, the tavern, the
inn, Marlow's High or Low, the casino with its slots and blackjack, Hearth &
Home with the catalogue, the clothes rack and Hydra in a new outfit, and
decorating; a piece of heart, the bounty board, the
pause menu, OPTIONS, rain, a palm turned see-through, long shadows, dusk and
night, Vesper and a star shard, the shade panther, the stray dog and the
hero's dog digging, Hedda with the mail plates and the Starmetal Edge, a
conversation, a waystone and the map offering travel, Orla's hint, a bomb, the
shield, a batted shot, the map and its tips, the QUESTS, CREATURES and FEATS
pages, the trophy cabinet, the five ending pages and the victory screen. Open
the run on the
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
