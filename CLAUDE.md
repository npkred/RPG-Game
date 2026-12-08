# CLAUDE.md

Rules for Claude Code sessions in this repository. The owner is not an experienced programmer, may be on Windows, and edits the game in the Godot editor. Keep the project openable at every commit and explain changes plainly.

## Project facts

- Original 2D pixel-art game: top-down action-adventure rooms mixed with side-view exploration rooms.
- Engine: Godot 4.7.2 stable, pinned in `.godot-version`. Do not change the pin or `config/features` in `project.godot` unasked.
- Language: GDScript only. Static typing is mandatory: `untyped_declaration` is an error in `project.godot`. Type every variable, parameter and return value (`var hp: int = 3`, `var dir := Vector2.ZERO`, `func hit(amount: int) -> void:`), and the loop variable of a `for` over an untyped Array or Dictionary (`for name: String in names:`).
- Indent with tabs. Line length 100 (gdformat and gdlint default).
- Script order (gdlint): `@tool`, `class_name`, `extends`, `##` doc comment, signals, enums, constants, static vars, `@export` vars, public vars, private vars, `@onready` vars, functions.
- Pixel-art setup: 640x360 viewport, 32x32 tiles, integer scaling, nearest filter, pixel snap. Do not change these settings unasked. The HUD and menu text are drawn at Scale 2; the hero (73 px) is drawn at 1x.
- Files the game writes while running (saves, settings) go to `user://`, never `res://`.
- No trademarked game, character or franchise names anywhere: code, file names, data, docs, commit messages.

## Session start

Run `bash tools/setup_dev.sh` once per session (a fresh clone has the git hook switched off and no gdtoolkit). It is safe to repeat.

## Folder contract

- `tools/project_layout.json` is the single source of truth for folders, naming and allowed file types. Read it before placing a file.
- `assets/`: finished media only (images, audio, video, fonts, shaders and their `.tres`), always in a sub-folder. No scripts, no scenes.
- `src/`: scenes (`.tscn`) with their scripts (`.gd`) side by side. No media. A room scene says its view at the end of its name: `_top` or `_side` (`cave_01_shaft_side.tscn`).
- `data/`: `.tres` and `.json`. `.csv` / `.po` only in `data/localization/`. `tests/`: test scripts, scenes and data; `tests/run_tests.tscn` holds the game tests (run by `tools/godot_tests.sh`). `addons/`: third-party plugins, never hand-edit.
- `raw_assets/`, `docs/`, `tools/`, `builds/` are hidden from Godot by `.gdignore`. Never delete a `.gdignore` and never add one elsewhere.
- New folder: add an entry to `folders[]` in `tools/project_layout.json` (its parent must be listed), run `python3 tools/scaffold.py`, commit the JSON, the new `.gitkeep` and the regenerated `docs/PROJECT_STRUCTURE.md`. Never hand-edit `docs/PROJECT_STRUCTURE.md`. A plain sub-folder below a layout folder needs no entry, except directly inside `assets/`.
- Licence / credit files (`license.txt`, `ofl.txt`, `credits.md` ...) stay next to the asset they cover; list third-party assets in `docs/CREDITS.md`.

## Naming

- Files and folders: lowercase snake_case with a lowercase extension (`player_walk.png`, `slime.gd`, `dungeon_01_entrance_top.tscn`).
- `class_name` and node names: PascalCase. Every `class_name` must be unique in the project and differ from every autoload name.
- Functions, variables and signals: snake_case. Constants: UPPER_SNAKE_CASE.

## Before every commit

1. Run `bash tools/check_all.sh` and fix every FAIL, including step 4 (style). For the owner style is only a note; for Claude sessions it is a rule.
2. Never commit while `python3 tools/validate_project.py` reports errors. Never use `git commit --no-verify`. Use `# validator:ignore` (`//` in shaders) only in scripts, only for a path that is deliberately absent, never in `.tscn`, `.tres`, `.cfg` or `project.godot`.
3. Never commit `.godot/`, `.venv/` or anything inside `builds/` (except `.gitkeep` and `.gdignore`).
4. Commit `.import` and `.uid` sidecars together with the files they belong to.
5. `gdformat src tests` fixes formatting. `gdlint src tests` must report no problems.
6. After editing anything in `tools/` or `.githooks/`, also run `bash tools/tests/shell/run_all.sh` and the unit tests (check_all step 1 does both).

CI (`.github/workflows/ci.yml`) reruns these checks on every push. Its job "Godot engine (import, load every file, run, export)" runs `tools/godot_check.sh` in strict mode with the pinned Godot build (import, load and build every file, run the main scene, export a pack and run it), then the game tests (`tools/godot_tests.sh`, which plays `tests/run_tests.tscn` and fails on any FAIL line or engine error), then `tools/godot_check_selftest.sh`, then takes screenshots of every room (artifact `screenshots`, never fails). When gameplay changes on purpose, update `tests/run_tests.gd` with it. Without a local Godot that step is SKIPPED, so read the CI result after pushing (`gh api repos/<owner>/<repo>/actions/runs`).

## Moving or renaming from the command line

The Godot editor does this safely. From a shell, do all of it yourself:

1. `git mv` the file and its sidecar (`<file>.import` or `<file>.uid`) together. Do not edit the sidecar's contents. A moved `.import` still names the old path inside; Godot rewrites those path lines the next time the project is opened. Tell the owner that this later change is expected and gets committed.
2. Update every reference to the old path: `grep -rn "res://old/path" project.godot export_presets.cfg src assets data tests`.
3. Re-run `python3 tools/validate_project.py`. REF001, REF002 and SIDE001 must be gone.

When deleting a file, delete its sidecar and remove every reference too.

## Scenes, resources and UIDs

- Never invent or hand-write a `uid://` value. Copy one only from the `.uid` / `.import` file or scene header that already declares it; otherwise leave the `uid=` attribute out. Godot then loads by `res://` path and adds UIDs when the scene is next saved in the editor.
- Never create `.import` / `.uid` files by hand and never copy one to another file (duplicate IDs fail as UID001).
- Keep hand-written `.tscn` / `.tres` files minimal and valid, storing only non-default properties. A `.tscn` has a `[gd_scene format=3]` header, one `[ext_resource type="..." path="res://..." id="..."]` per dependency with unique ids, then the nodes. Every `ExtResource("id")` / `SubResource("id")` must be declared once (REF004). Use `src/main/main.tscn` as the pattern.
- A `.tres` starts with `[gd_resource type="<BuiltInClass>" format=3]` instead (`type="Resource"` for a custom data script, which is then attached with an `ext_resource` line and `script = ExtResource("...")`), followed by one `[resource]` section holding the properties. A `gd_scene` header in a `.tres` does not load as a resource.
- A Control node that stores anchors (`anchors_preset`, `anchor_*`) needs `layout_mode` on the line above them, as the editor writes it: `3` when the parent is not a Control, `1` under a plain Control, `2` inside a Container.
- Every `res://` path must match the real file exactly, including letter case.
- Game data is `.tres` or `.json` (plus `.csv` / `.po` translations in `data/localization/`). Plain `.txt` / `.cfg` are rejected in `data/` (PLACE001) because Godot leaves them out of exported builds; the engine check's export step proves it.

Owner-facing docs: `README.md`, `docs/ASSET_GUIDE.md`, `docs/BUILD_SAFETY.md`, `docs/CREDITS.md`, `docs/STORY.md` (the story plan and build order), the folder READMEs, and the generated `docs/PROJECT_STRUCTURE.md`. Keep them true when behaviour changes.
