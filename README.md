# RPG Game

An original 2D pixel-art game that mixes top-down action-adventure with
side-scrolling exploration. It is built with the Godot engine, version 4.7.2,
and written in GDScript.

Right now the project is an organized, empty shell: every kind of game file
has a folder made for it, and automatic checks catch the mistakes that usually
break a Godot project. The game itself comes next.

## Open the project

1. Download **Godot 4.7.2 (stable)** from the official release page:
   <https://github.com/godotengine/godot/releases/tag/4.7.2-stable>.
   Take the standard version for your system, not the ".NET" one.
2. Start Godot. In the Project Manager click **Import**, choose the file
   `project.godot` in this folder, and confirm with **Import**.
3. Press F5 (Cmd+B on a Mac) to run the project. A window that says
   "Project setup OK" means everything works.

Why exactly 4.7.2? The version is written in the file `.godot-version`, and
the automatic checks on GitHub test the project with exactly that version. A
different Godot version can rewrite project files when it opens them, and then
the project no longer matches what was tested. If Godot ever shows
"Warning: This project was last edited in Godot 4.7. Opening will change it to
Godot ...", click Cancel and install 4.7.2 instead.

The first time you open the project, Godot creates a hidden `.godot` folder
(its private cache) and small helper files ending in `.import` and `.uid`.
The helper files belong to the project and get committed. The `.godot` folder
never does. [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md) explains why.

## Folder map

| Folder | What lives there | Used by Godot? |
|---|---|---|
| `assets/` | Finished, game-ready media: sprites, tilesets, backgrounds, UI art, audio, video, icon and store art, fonts, shaders | yes |
| `src/` | Everything built inside Godot: scenes (`.tscn`) with their scripts (`.gd`) next to them | yes |
| `data/` | Game data: item, ability and enemy definitions, dialogue, translations | yes |
| `tests/` | Reserved for automated tests of game scripts (no test runner is set up yet) | yes |
| `addons/` | Third-party Godot plugins | yes |
| `raw_assets/` | Editable working files (Aseprite, Photoshop, Krita, audio projects) | no, ignored |
| `docs/` | Documentation | no, ignored |
| `tools/` | The health-check scripts | no, ignored |
| `builds/` | Exported builds of the game, in `windows/` and `linux/` (never committed) | no, ignored |

The full list, with every sub-folder, the file types each one accepts and
example file names, is in
[docs/PROJECT_STRUCTURE.md](docs/PROJECT_STRUCTURE.md).

## Golden rules

Six habits that prevent the most common ways a Godot project breaks.

1. **Use Godot 4.7.2 only.** Do not open the project with another version.
2. **Move, rename, duplicate and delete game files inside Godot**, in the
   FileSystem dock (right-click the file). Never do it in Windows Explorer or
   Finder: Godot would lose track of the file and everything that uses it.
3. **Name everything in lowercase with underscores**: `player_walk.png`, not
   `Player Walk.PNG`. Capital letters can work on your PC and still fail in the
   exported game.
4. **Put every file in its folder.** Finished media goes in `assets/`, working
   files in `raw_assets/`, scenes and scripts in `src/`, data in `data/`.
5. **Commit the `.import` and `.uid` files** Godot creates next to your files.
   Never commit the `.godot` folder or anything inside `builds/`.
6. **Run the health check before you commit**, and do not commit while it
   reports errors.

## Health check

The health check reads the whole project and reports misnamed or misplaced
files, broken links between files, damaged files and similar problems. Every
problem comes with a plain explanation and the way to fix it.

Run it from the project folder (the folder that holds `project.godot`):

| System | Command |
|---|---|
| Windows | `py -3 tools/validate_project.py` |
| macOS, Linux | `python3 tools/validate_project.py` |

It needs Python 3.8 or newer and nothing else. The last line is the verdict:

```text
RESULT: PASS - no problems found.
```

`RESULT: FAIL` means there are errors; each one is listed above the verdict
with a `what:` line and a `fix:` line.

To run every check at once (folder check, health check, script style and, if
Godot is installed where the script can find it, a real engine test), use:

```text
bash tools/check_all.sh
```

On Windows, run that line in Git Bash, which is installed together with Git
for Windows.

### One-time setup

Run this once after downloading the project. From then on the health check
runs by itself before every commit and stops the commit if it finds errors.
Remarks about script tidiness are only shown as notes; they never stop a
commit.

| System | Command |
|---|---|
| Windows | `tools\setup_dev.bat` (double-click works too) |
| macOS, Linux | `bash tools/setup_dev.sh` |

It also installs the script style tools. If Python may not install them for
your user, it makes a private `.venv` folder inside the project for them; git
ignores that folder.

### Checks on GitHub

After every push GitHub runs three checks. See the **Actions** tab of the
repository.

| Check | Means |
|---|---|
| Project checks (structure, names, links) | The same health and folder checks as on your PC |
| Code style (tidiness only, cannot break the game) | Never red; at most a yellow warning |
| Godot engine (import, load every file, run, export) | The real Godot 4.7.2 imports the project, loads every file, starts the game and tests an export |

What to do when one is red:
[docs/BUILD_SAFETY.md](docs/BUILD_SAFETY.md#automatic-checks-on-github-ci).

## Making a playable build

Exporting turns the project into a game a friend can start without Godot.
Presets for Windows and Linux are ready. Install Godot's export templates once
(**Editor > Manage Export Templates...**), then use **Project > Export...**.
The step-by-step guide is in
[docs/BUILD_SAFETY.md](docs/BUILD_SAFETY.md#exporting-the-game-making-the-playable-build).

## Choices that are yours to change

These were set up as sensible starting points. None of them is final.

| Choice | Starting point | Where to change it |
|---|---|---|
| Screen size the game is drawn at | 320 x 180 pixels, enlarged by whole numbers | Project Settings > Display > Window. Decide early: art is drawn for it ([ASSET_GUIDE.md](docs/ASSET_GUIDE.md#4-pixel-art-settings)) |
| Tile size | 16 x 16 pixels (a suggestion; nothing checks it) | Your art and TileSets. Decide before drawing many tiles |
| Strict script typing | A script without types does not run | `project.godot`, see [BUILD_SAFETY.md](docs/BUILD_SAFETY.md#strict-script-typing) |
| Area folders | `overworld`, `dungeons`, `interiors`, `caves`; rooms named `_top` or `_side` | `tools/project_layout.json`, see "Renaming or removing a folder" in [PROJECT_STRUCTURE.md](docs/PROJECT_STRUCTURE.md) |
| Export presets | Windows and Linux | **Project > Export...** in Godot |
| Script style rules | gdlint defaults, unused arguments allowed; never stops a commit or turns GitHub red | `.gdlintrc` |

## More documentation

| Read this | When |
|---|---|
| [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md) | You have a new sprite, sound, font or other file and want to add it, or you need to rename or move something |
| [docs/PROJECT_STRUCTURE.md](docs/PROJECT_STRUCTURE.md) | You want the complete folder list, or you need a new folder |
| [docs/BUILD_SAFETY.md](docs/BUILD_SAFETY.md) | A check failed, something broke, you want to export the game, or you want to know what each safety check does |
| [docs/CREDITS.md](docs/CREDITS.md) | You added art, sound, a font or a plugin made by someone else |
| [CLAUDE.md](CLAUDE.md) | Working rules for Claude Code sessions in this project |
