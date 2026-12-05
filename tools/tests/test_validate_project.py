"""Self-tests for tools/validate_project.py.

Run from the project folder:
    python3 -m unittest discover -s tools/tests -p "test_*.py"

Every test builds a small throw-away project in a temporary folder (with a
copy of the real tools/project_layout.json), so nothing here touches the real
project and no network is needed. git is only used by the GIT001 tests, which
are skipped when git is not installed.
"""

import contextlib
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

TOOLS_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

import validate_project as vp  # noqa: E402  (needs the sys.path line above)

REAL_LAYOUT = os.path.join(TOOLS_DIR, "project_layout.json")
SCRIPT = os.path.join(TOOLS_DIR, "validate_project.py")

# --- sample file contents ---------------------------------------------------

PNG = b"\x89PNG\r\n\x1a\n" + b"\x00\x00\x00\rIHDR" + b"\x00" * 32
JPEG = b"\xff\xd8\xff\xe0\x00\x10JFIF\x00" + b"\x00" * 32
WEBP = b"RIFF\x24\x00\x00\x00WEBPVP8 " + b"\x00" * 32
WAV = b"RIFF\x24\x00\x00\x00WAVEfmt " + b"\x00" * 32
OGG_VORBIS = b"OggS\x00\x02" + b"\x00" * 20 + b"\x01\x1e" + b"\x01vorbis" + b"\x00" * 32
OGG_OPUS = b"OggS\x00\x02" + b"\x00" * 20 + b"\x01\x13" + b"OpusHead" + b"\x00" * 32
MP3_ID3 = b"ID3\x04\x00\x00\x00\x00\x00\x00" + b"\x00" * 32
MP3_RAW = b"\xff\xfb\x90\x00" + b"\x00" * 32
TTF = b"\x00\x01\x00\x00\x00\x0f\x00\x80" + b"\x00" * 32
OTF = b"OTTO\x00\x0f\x00\x80" + b"\x00" * 32
WOFF = b"wOFF\x00\x01\x00\x00" + b"\x00" * 32
WOFF2 = b"wOF2\x00\x01\x00\x00" + b"\x00" * 32
SVG = '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"></svg>\n'
SVG_WITH_PROLOG = '<?xml version="1.0" encoding="UTF-8"?>\n<!-- made by hand -->\n' + SVG
HTML = b"<!DOCTYPE html>\n<html><body>404 Not Found</body></html>\n"
LFS_POINTER = (
    "version https://git-lfs.github.com/spec/v1\n"
    "oid sha256:4d7a214614ab2935c943f9e0ff69d22eadbb8f32b1258daaa5e2ca24d17e2393\n"
    "size 12345\n"
)
# Built at runtime so that this test file never contains a real marker line.
CONFLICT_START = "<" * 7 + " HEAD"
CONFLICT_MIDDLE = "=" * 7
CONFLICT_END = ">" * 7 + " feature/new-boss"

MAIN_GD = 'extends Node\n## Entry point.\n\n\nfunc _ready() -> void:\n\tprint("boot OK")\n'
MAIN_TSCN = (
    "[gd_scene format=3]\n"
    "\n"
    '[ext_resource type="Script" path="res://src/main/main.gd" id="1_main"]\n'
    "\n"
    '[node name="Main" type="Node"]\n'
    'script = ExtResource("1_main")\n'
)
ICON_IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://c1con0svg0abc"
path="res://.godot/imported/icon.svg-218a8f2b3041327d8a5756f3a245f83b.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://icon.svg"
dest_files=["res://.godot/imported/icon.svg-218a8f2b3041327d8a5756f3a245f83b.ctex"]

[params]

compress/mode=0
svg/scale=1.0
"""


def png_import(uid, source):
    name = source.rsplit("/", 1)[-1]
    return (
        '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\nuid="%s"\n'
        'path="res://.godot/imported/%s-0123456789abcdef.ctex"\n\n[deps]\n\n'
        'source_file="res://%s"\ndest_files=["res://.godot/imported/%s-0123456789abcdef.ctex"]\n\n[params]\n\n'
        "compress/mode=0\n" % (uid, name, source, name)
    )


def project_godot(
    main_scene='"res://src/main/main.tscn"',
    icon='"res://icon.svg"',
    features='"4.7", "GL Compatibility"',
    extra="",
):
    """Text of a project.godot in exactly the shape Godot 4 writes it."""
    lines = [
        "; Engine configuration file.",
        "; It's best edited using the editor UI and not directly,",
        "; since the parameters that go here are not all obvious.",
        ";",
        "; Format:",
        ";   [section] ; section goes between []",
        ";   param=value ; assign values to parameters",
        "",
        "config_version=5",
        "",
        "[application]",
        "",
        'config/name="Test Game"',
    ]
    if main_scene is not None:
        lines.append("run/main_scene=" + main_scene)
    if features is not None:
        lines.append("config/features=PackedStringArray(%s)" % features)
    if icon is not None:
        lines.append("config/icon=" + icon)
    lines += [
        "",
        "[file_customization]",
        "",
        "folder_colors={",
        '"res://addons/": "gray",',
        '"res://assets/": "blue"',
        "}",
        "",
    ]
    return "\n".join(lines) + extra


def load_real_layout():
    with open(REAL_LAYOUT, "r", encoding="utf-8") as handle:
        return json.load(handle)


def make_healthy_project(root, layout=None):
    """Create the smallest project that the validator must accept without complaint."""
    layout = layout or load_real_layout()
    os.makedirs(os.path.join(root, "tools"))
    with open(os.path.join(root, "tools", "project_layout.json"), "w", encoding="utf-8", newline="\n") as handle:
        json.dump(layout, handle, indent=2)
    paths = [entry["path"] for entry in layout["folders"]]
    ignored = [entry["path"] for entry in layout["folders"] if entry.get("godot_ignored")]
    for path in paths:
        os.makedirs(os.path.join(root, *path.split("/")), exist_ok=True)
    for path in paths:
        if not any(other.startswith(path + "/") for other in paths):
            open(os.path.join(root, *(path.split("/") + [".gitkeep"])), "w").close()
        if path in ignored:
            open(os.path.join(root, *(path.split("/") + [".gdignore"])), "w").close()
    files = {
        "project.godot": project_godot(),
        "icon.svg": SVG,
        ".godot-version": "4.7.2-stable\n",
        ".gitignore": ".godot/\n/builds/*\n!/builds/.gitkeep\n!/builds/.gdignore\n",
        "README.md": "# Test Game\n",
        "src/main/main.tscn": MAIN_TSCN,
        "src/main/main.gd": MAIN_GD,
    }
    for rel, text in files.items():
        with open(os.path.join(root, *rel.split("/")), "w", encoding="utf-8", newline="\n") as handle:
            handle.write(text)


def filesystem_is_case_sensitive(folder):
    probe = os.path.join(folder, "CaseProbe.tmp")
    open(probe, "w").close()
    try:
        return not os.path.exists(os.path.join(folder, "caseprobe.tmp"))
    finally:
        os.remove(probe)


class ProjectCase(unittest.TestCase):
    """Base class: a healthy temporary project plus helpers to break it."""

    def setUp(self):
        self.root = tempfile.mkdtemp(prefix="validator_test_")
        self.addCleanup(shutil.rmtree, self.root, True)
        # Never let an outer git process (for example a commit hook) leak in.
        saved = dict((key, os.environ.pop(key)) for key in list(os.environ) if key.startswith("GIT_"))
        self.addCleanup(os.environ.update, saved)
        make_healthy_project(self.root)

    # -- building the project --

    def path(self, rel):
        return os.path.join(self.root, *rel.split("/"))

    def write(self, rel, content=""):
        target = self.path(rel)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        if isinstance(content, bytes):
            with open(target, "wb") as handle:
                handle.write(content)
        else:
            with open(target, "w", encoding="utf-8", newline="\n") as handle:
                handle.write(content)
        return target

    def remove(self, rel):
        target = self.path(rel)
        if os.path.isdir(target):
            shutil.rmtree(target)
        else:
            os.remove(target)

    def edit_layout(self, change):
        layout = load_real_layout()
        change(layout)
        self.write("tools/project_layout.json", json.dumps(layout, indent=2))

    # -- running the validator --

    def findings(self):
        return vp.validate(self.root)[1]

    def found(self, check_id, path=None):
        return [
            item
            for item in self.findings()
            if item.check_id == check_id and (path is None or item.path == path)
        ]

    def assertFires(self, check_id, path=None, severity=None):
        items = self.found(check_id, path)
        if not items:
            self.fail(
                "%s did not fire%s. Findings: %r" % (check_id, " for " + path if path else "", self.findings())
            )
        self.assertEqual(items[0].severity, severity or vp.CHECKS[check_id][0])
        self.assertTrue(items[0].what.strip() and items[0].fix.strip(), "every finding needs what + fix text")
        return items[0]

    def assertSilent(self, check_id, path=None):
        items = self.found(check_id, path)
        self.assertEqual(items, [], "%s fired but should not: %r" % (check_id, [(i.path, i.what) for i in items]))

    def assertNoProblems(self):
        """No errors and no warnings at all (info notes are fine)."""
        problems = [item for item in self.findings() if item.severity != "info"]
        self.assertEqual(problems, [], "\n".join("%s %s: %s" % (i.check_id, i.path, i.what) for i in problems))

    def cli(self, *args):
        """Run main() in-process. Returns (exit_code, output)."""
        buffer = io.StringIO()
        with contextlib.redirect_stdout(buffer), contextlib.redirect_stderr(io.StringIO()):
            try:
                code = vp.main(["--root", self.root] + list(args))
            except SystemExit as exc:  # argparse
                code = exc.code
        return code, buffer.getvalue()


# ---------------------------------------------------------------------------
# The healthy project and real Godot file formats (no false positives)
# ---------------------------------------------------------------------------


class HealthyProjectTests(ProjectCase):
    def test_minimal_project_has_no_problems(self):
        self.assertNoProblems()
        code, output = self.cli()
        self.assertEqual(code, 0)
        self.assertIn("RESULT: PASS", output)

    def test_every_check_id_of_the_spec_is_registered_with_its_severity(self):
        expected = {
            "STRUCT001": "error", "STRUCT002": "error", "STRUCT003": "error",
            "NAME001": "error", "NAME002": "error", "NAME003": "error", "NAME004": "error", "NAME005": "warning",
            "PLACE001": "error",
            "FILE001": "error", "FILE002": "error", "FILE003": "error", "FILE004": "warning",
            "FILE005": "error", "FILE006": "error",
            "MERGE001": "error",
            "REF001": "error", "REF002": "error", "REF003": "error",
            "UID001": "error", "UID002": "warning",
            "SIDE001": "error", "SIDE002": "info",
            "CLASS001": "error", "CLASS002": "warning",
            "PROJ001": "error", "PROJ002": "warning",
            "GIT001": "error",
        }  # fmt: skip
        self.assertEqual(dict((key, value[0]) for key, value in vp.CHECKS.items()), expected)

    def test_project_as_godot_writes_it_has_no_problems(self):
        """Everything the Godot 4 editor generates, in the exact formats it uses."""
        self.write("icon.svg.import", ICON_IMPORT)
        self.write("src/main/main.gd.uid", "uid://b1maingd0scr\n")
        self.write(
            "src/main/main.tscn",
            '[gd_scene format=3 uid="uid://b1mainscene00"]\n\n'
            '[ext_resource type="Script" uid="uid://b1maingd0scr" path="res://src/main/main.gd" id="1_main"]\n'
            '[ext_resource type="Texture2D" uid="uid://c1con0svg0abc" path="res://icon.svg" id="2_icon"]\n'
            '[ext_resource type="TileSet" uid="uid://d1tileset0abc" path="res://assets/tilesets/overworld/overworld.tres" id="3_tiles"]\n'
            '[ext_resource type="PackedScene" uid="uid://e1player0scn0" path="res://src/entities/player/player.tscn" id="4_player"]\n\n'
            '[sub_resource type="RectangleShape2D" id="RectangleShape2D_abcde"]\nsize = Vector2(16, 16)\n\n'
            '[node name="Main" type="Node"]\nscript = ExtResource("1_main")\n\n'
            '[node name="Sprite" type="Sprite2D" parent="."]\ntexture = ExtResource("2_icon")\n\n'
            '[node name="Label" type="Label" parent="."]\ntext = "Line one; not a comment\nLine \\"two\\" # still text"\n\n'
            '[node name="Player" parent="." instance=ExtResource("4_player")]\n',
        )
        self.write("assets/tilesets/overworld/overworld_grass.png", PNG)
        self.write(
            "assets/tilesets/overworld/overworld_grass.png.import",
            png_import("uid://f1grass0png00", "assets/tilesets/overworld/overworld_grass.png"),
        )
        self.write(
            "assets/tilesets/overworld/overworld.tres",
            '[gd_resource type="TileSet" format=3 uid="uid://d1tileset0abc"]\n\n'
            '[ext_resource type="Texture2D" uid="uid://f1grass0png00" '
            'path="res://assets/tilesets/overworld/overworld_grass.png" id="1_grass"]\n\n'
            '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_x1y2z"]\n'
            'texture = ExtResource("1_grass")\n\n[resource]\nsources/0 = SubResource("TileSetAtlasSource_x1y2z")\n',
        )
        self.write("src/entities/player/player.gd", "class_name Player extends CharacterBody2D\n\nconst SPEED := 80.0\n")
        self.write("src/entities/player/player.gd.uid", "uid://g1player0gd00\n")
        self.write(
            "src/entities/player/player.tscn",
            '[gd_scene load_steps=2 format=3 uid="uid://e1player0scn0"]\n\n'
            '[ext_resource type="Script" uid="uid://g1player0gd00" path="res://src/entities/player/player.gd" id="1_p"]\n\n'
            '[node name="Player" type="CharacterBody2D"]\nscript = ExtResource("1_p")\n',
        )
        self.write("src/autoload/game_state.gd", "extends Node\n\nvar hearts := 3\n")
        self.write("src/autoload/game_state.gd.uid", "uid://h1gamestate00\n")
        self.write("src/autoload/save_system.gd", "extends Node\n")
        self.write("src/autoload/save_system.gd.uid", "uid://i1savesys0000\n")
        self.write("assets/audio/music/overworld_theme.ogg", OGG_VORBIS)
        self.write("assets/audio/sfx/player/player_jump.wav", WAV)
        self.write("assets/fonts/pixel_main.ttf", TTF)
        self.write("assets/shaders/hit_flash.gdshader", "shader_type canvas_item;\n// res://not/checked/in/comments.png\n")
        self.write("assets/shaders/hit_flash.gdshader.uid", "uid://j1hitflash000\n")
        self.write("data/localization/strings.csv", "keys,en,fr\nHELLO,Hello,Bonjour\n")
        self.write("data/localization/strings.en.translation", b"RSRC\x00\x00binary")
        self.write("data/dialogue/old_man_intro.json", '{"lines": ["It is dangerous to go alone."]}\n')
        self.write(
            "project.godot",
            project_godot(
                main_scene='"uid://b1mainscene00"',
                icon='"uid://c1con0svg0abc"',
                extra=(
                    "\n[autoload]\n\n"
                    'GameState="*res://src/autoload/game_state.gd"\n'
                    'SaveSystem="*uid://i1savesys0000"\n'
                    "\n[internationalization]\n\n"
                    'locale/translations=PackedStringArray("res://data/localization/strings.en.translation", '
                    '"res://data/localization/strings.fr.translation")\n'
                ),
            ),
        )
        self.write(
            "export_presets.cfg",
            '[preset.0]\n\nname="Windows Desktop"\nplatform="Windows Desktop"\nrunnable=true\n'
            'export_filter="all_resources"\ninclude_filter="*.json"\nexport_path="builds/windows/game.exe"\n\n'
            '[preset.0.options]\n\ncustom_template/debug=""\napplication/icon="res://icon.svg"\n',
        )
        self.assertNoProblems()
        self.assertSilent("SIDE002", "icon.svg")
        self.assertSilent("SIDE002", "src/main/main.gd")
        code, output = self.cli("--strict")
        self.assertEqual(code, 0, output)

    def test_real_layout_file_loads(self):
        layout = vp.Layout.load(REAL_LAYOUT)
        self.assertIn("assets", layout.top_level)
        self.assertTrue(layout.rules_for("raw_assets/sprites").godot_ignored)
        self.assertTrue(layout.rules_for("addons/some_plugin/deep").exempt)
        self.assertEqual(layout.rules_for("assets").allow, ())
        self.assertEqual(layout.rules_for("assets/sprites/player/my_own_folder").allow, ("image", "resource"))
        self.assertIsNone(layout.rules_for("docs").allow)


# ---------------------------------------------------------------------------
# STRUCT
# ---------------------------------------------------------------------------


class StructureTests(ProjectCase):
    def test_struct001_fires_for_unknown_top_level_folder(self):
        self.write("stuff/notes.txt", "hello\n")
        self.write("stuff/Bad Folder/Bad Name.PNG", PNG)
        self.write("stuff/hero.JPG", JPEG)
        item = self.assertFires("STRUCT001", "stuff")
        self.assertIn("assets/", item.fix)
        # the contents of the unknown folder are not reported one by one
        self.assertSilent("PLACE001")
        self.assertSilent("NAME001")
        self.assertSilent("NAME002")
        self.assertEqual(len([item for item in self.findings() if item.severity == "error"]), 1)

    def test_struct001_silent_for_dot_folders_caches_and_engine_folders(self):
        self.write(".github/workflows/ci.yml", "name: ci\n")
        self.write(".vscode/settings.json", "{}\n")
        self.write("node_modules/thing/index.js", "x\n")
        self.write("venv/lib/site.py", "x\n")
        self.write(".godot/imported/a.ctex", b"\x00")
        self.write("android/build/.gdignore", "")
        self.write("android/build/src/Main Activity.java", "x\n")
        self.assertSilent("STRUCT001")
        self.assertNoProblems()

    def test_struct002_fires_for_loose_root_file(self):
        self.write("notes.txt", "todo\n")
        self.write("hero.png", PNG)
        self.assertIn("docs/", self.assertFires("STRUCT002", "notes.txt").fix)
        item = self.assertFires("STRUCT002", "hero.png")
        self.assertIn("assets/sprites/", item.fix)

    def test_struct002_silent_for_allowed_root_files(self):
        self.write("LICENSE", "MIT\n")
        self.write("CLAUDE.md", "# notes\n")
        self.write("export_presets.cfg", '[preset.0]\n\nname="Web"\n')
        self.write("default_bus_layout.tres", '[gd_resource type="AudioBusLayout" format=3 uid="uid://bus0layout00"]\n\n[resource]\n')
        self.write("icon.svg.import", ICON_IMPORT)
        self.write(".gdlintrc", "max-line-length: 120\n")
        self.write("Thumbs.db", b"\x00junk")
        self.write(".DS_Store", b"\x00junk")
        self.assertSilent("STRUCT002")
        self.assertNoProblems()

    def test_struct003_fires_for_missing_layout_folder(self):
        self.remove("assets/sprites/player")
        item = self.assertFires("STRUCT003", "assets/sprites/player")
        self.assertIn("tools/scaffold.py", item.fix)

    def test_struct003_reports_a_missing_tree_once(self):
        self.remove("data")
        items = self.found("STRUCT003")
        self.assertEqual([item.path for item in items], ["data"])
        self.assertIn("5 folders", items[0].what)

    def test_struct003_silent_when_all_folders_exist(self):
        self.assertSilent("STRUCT003")


# ---------------------------------------------------------------------------
# NAME
# ---------------------------------------------------------------------------


class NameTests(ProjectCase):
    def test_name001_fires_and_suggests_the_new_name(self):
        self.write("assets/sprites/player/Player Walk.png", PNG)
        item = self.assertFires("NAME001", "assets/sprites/player/Player Walk.png")
        self.assertIn('"player_walk.png"', item.fix)

    def test_name001_fires_for_folders_hyphens_camel_case_and_extra_dots(self):
        self.write("src/entities/enemies/BigBoss/big_boss.gd", "extends Node\n")
        self.write("assets/sprites/items/heart-container.png", PNG)
        self.write("assets/sprites/items/small.key.png", PNG)
        self.write("src/core/StateMachine.gd", "extends Node\n")
        self.assertIn('"big_boss"', self.assertFires("NAME001", "src/entities/enemies/BigBoss").fix)
        self.assertIn('"heart_container.png"', self.assertFires("NAME001", "assets/sprites/items/heart-container.png").fix)
        self.assertIn('"small_key.png"', self.assertFires("NAME001", "assets/sprites/items/small.key.png").fix)
        self.assertIn('"state_machine.gd"', self.assertFires("NAME001", "src/core/StateMachine.gd").fix)

    def test_name001_warns_when_suggested_name_is_taken(self):
        self.write("assets/sprites/player/Hero.png", PNG)
        self.write("assets/sprites/player/hero.txt", "x")  # different file, makes "hero.png" free
        self.write("assets/sprites/npcs/Old Man.png", PNG)
        self.write("assets/sprites/npcs/old_man.png", PNG)
        self.assertNotIn("already exists", self.assertFires("NAME001", "assets/sprites/player/Hero.png").fix)
        self.assertIn("already exists", self.assertFires("NAME001", "assets/sprites/npcs/Old Man.png").fix)

    def test_name001_reports_a_badly_named_file_once_not_its_sidecar(self):
        self.write("assets/sprites/player/Hero Idle.png", PNG)
        self.write("assets/sprites/player/Hero Idle.png.import", png_import("uid://heroidle0000", "assets/sprites/player/Hero Idle.png"))
        self.assertEqual(len(self.found("NAME001")), 1)

    def test_name001_silent_for_good_names_and_places_godot_does_not_look(self):
        self.write("assets/sprites/player/player_walk_01.png", PNG)
        self.write("assets/sprites/player/player_walk_01.png.import", png_import("uid://walk01png0000", "assets/sprites/player/player_walk_01.png"))
        self.write("src/core/state_machine.gd", "extends Node\n")
        self.write("src/core/state_machine.gd.uid", "uid://statemachine0\n")
        self.write("assets/README.md", "# Assets\n")
        self.write("addons/SomePlugin/Plugin-Main.gd", "extends Node\n")
        self.write("raw_assets/sprites/My Hero (final) v2.aseprite", b"\x00\x01")
        self.write("docs/Design Notes.md", "# Notes\n")
        self.write("tools/Some-Tool.py", "print(1)\n")
        self.write(".github/ISSUE_TEMPLATE/Bug Report.md", "x\n")
        self.write("assets/sprites/player/WIP Stuff/.gdignore", "")
        self.write("assets/sprites/player/WIP Stuff/Sketch 1.png", PNG)
        self.write("data/localization/strings.csv", "keys,en\nA,a\n")
        self.write("data/localization/strings.en.translation", b"RSRC")
        self.write("assets/sprites/player/.DS_Store", b"\x00")
        self.write("assets/sprites/player/Thumbs.db", b"\x00")
        self.assertSilent("NAME001")
        self.assertSilent("NAME002")
        self.assertNoProblems()

    def test_layout_decides_what_godot_ignores_even_before_gdignore_exists(self):
        self.remove("raw_assets/.gdignore")
        self.remove("docs/.gdignore")
        self.write("raw_assets/sprites/My Hero.PSD", b"8BPS")
        self.write("docs/Design Notes.md", "# Notes\n")
        self.write("docs/old_script.gd", 'class_name Main\nconst A := preload("res://gone.png")\n')
        self.assertNoProblems()

    def test_folder_names_defined_by_the_layout_are_always_accepted(self):
        def add_folder(layout):
            layout["folders"].append({"path": "src/UI-Kit", "purpose": "example"})

        self.edit_layout(add_folder)
        self.write("src/UI-Kit/button.gd", "extends Button\n")
        self.write("src/UI-Kit/Sub Folder/label.gd", "extends Label\n")
        self.assertSilent("NAME001", "src/UI-Kit")
        self.assertFires("NAME001", "src/UI-Kit/Sub Folder")
        self.assertSilent("STRUCT003")

    def test_editor_backups_and_temporary_files_are_not_judged(self):
        """Godot neither imports nor exports them, so they cannot break anything."""
        self.write("src/main/main.tscn.tmp", MAIN_TSCN)
        self.write("src/core/player.gd~", "extends Node\n")
        self.write("assets/sprites/player/Hero Old.png.bak", PNG)
        self.write("assets/sprites/player/desktop.ini", "[.ShellClassInfo]\n")
        self.write("data/localization/~$strings.csv", b"\x00lock")
        self.write("data/localization/.~lock.strings.csv#", "lock\n")
        self.write("notes.bak", "x\n")
        self.write("godot.log", "")
        self.assertNoProblems()

    def test_name002_fires_for_capital_extension(self):
        self.write("assets/sprites/player/hero.PNG", PNG)
        item = self.assertFires("NAME002", "assets/sprites/player/hero.PNG")
        self.assertIn('"hero.png"', item.fix)
        self.assertSilent("NAME001")
        self.assertSilent("PLACE001")  # still recognised as a picture

    def test_name002_silent_for_lowercase_extension_and_ignored_folders(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("raw_assets/sprites/hero.PSD", b"8BPS")
        self.write("addons/plugin/Icon.PNG", PNG)
        self.assertSilent("NAME002")

    def test_name003_fires_for_names_differing_only_by_case(self):
        if not filesystem_is_case_sensitive(self.root):
            self.skipTest("this disk cannot hold two names that differ only by letter case")
        self.write("docs/Notes.md", "a\n")
        self.write("docs/notes.md", "b\n")
        self.write("raw_assets/Reference/a.txt", "a\n")  # collides with the layout folder raw_assets/reference
        self.write("raw_assets/reference/a.txt", "a\n")
        item = self.assertFires("NAME003", "docs/Notes.md")
        self.assertIn("docs/notes.md", item.what)
        self.assertFires("NAME003", "raw_assets/Reference")
        # only the top-most pair is reported, not every file below it
        self.assertEqual(len(self.found("NAME003")), 2)

    def test_name003_silent_for_distinct_names(self):
        self.write("docs/notes.md", "a\n")
        self.write("docs/notes_2.md", "b\n")
        self.assertSilent("NAME003")

    def test_name004_fires_for_windows_reserved_and_illegal_names(self):
        self.write("raw_assets/reference/aux.png", PNG)
        self.write("docs/con/readme.txt", "x\n")
        self.assertFires("NAME004", "raw_assets/reference/aux.png")
        self.assertFires("NAME004", "docs/con")
        try:
            self.write("docs/what?.md", "x\n")
            self.write("docs/notes.", "x\n")
        except OSError:
            return  # this system cannot even create such names
        if os.path.exists(self.path("docs/what?.md")) and "notes." in os.listdir(self.path("docs")):
            self.assertFires("NAME004", "docs/what?.md")
            self.assertFires("NAME004", "docs/notes.")

    def test_name004_rules(self):
        for bad in ("con", "CON", "nul.txt", "Aux.png", "com1", "LPT9.gd", "a:b", "a<b", "a>b", 'a"b', "a|b",
                    "a?b", "a*b", "a\\b", "tab\tname", "trailing.", "trailing "):  # fmt: skip
            self.assertIsNotNone(vp.windows_name_problem(bad), bad)
        for good in ("console.gd", "auxiliary.png", "com10.txt", "nul_handler.gd", "lpt.txt", ".gitkeep",
                     "player walk.png", "a.b.c"):  # fmt: skip
            self.assertIsNone(vp.windows_name_problem(good), good)

    def test_name004_silent_for_similar_but_legal_names(self):
        self.write("src/core/console.gd", "extends Node\n")
        self.write("assets/sprites/items/auxiliary_tank.png", PNG)
        self.assertSilent("NAME004")

    def test_name005_fires_for_very_long_path(self):
        rel = "docs/" + "/".join(["long_folder_name_%02d" % n for n in range(9)]) + "/" + "f" * 20 + ".md"
        self.assertGreater(len(rel), 180)
        try:
            self.write(rel, "x\n")
        except OSError:
            self.skipTest("this system cannot create such a long path")
        item = self.assertFires("NAME005", rel)
        self.assertEqual(item.severity, "warning")

    def test_name005_silent_for_normal_paths(self):
        self.assertSilent("NAME005")

    def test_suggest_snake_case(self):
        cases = {
            "Player Walk": "player_walk",
            "PlayerWalk": "player_walk",
            "HTTPServer2": "http_server2",
            "heart-container": "heart_container",
            "  spaced  out  ": "spaced_out",
            "small.key": "small_key",
            "__weird__": "weird",
            "already_fine_01": "already_fine_01",
        }
        for source, wanted in cases.items():
            self.assertEqual(vp.suggest_snake_case(source), wanted)


# ---------------------------------------------------------------------------
# PLACE
# ---------------------------------------------------------------------------


class PlacementTests(ProjectCase):
    def test_place001_picture_in_src_points_at_the_art_folders(self):
        self.write("src/entities/player/hero.png", PNG)
        item = self.assertFires("PLACE001", "src/entities/player/hero.png")
        self.assertIn("assets/sprites/, assets/tilesets/, assets/backgrounds/ or assets/ui/", item.fix)
        self.assertIn("picture", item.what)

    def test_place001_script_in_assets_points_at_src(self):
        self.write("assets/sprites/player/player.gd", "extends Node\n")
        item = self.assertFires("PLACE001", "assets/sprites/player/player.gd")
        self.assertIn("under src/", item.fix)
        self.assertIn("script", item.fix)

    def test_place001_loose_file_in_assets_points_at_its_sub_folders(self):
        self.write("assets/hero.png", PNG)
        self.write("assets/audio/boss_battle.ogg", OGG_VORBIS)
        picture = self.assertFires("PLACE001", "assets/hero.png")
        self.assertIn("assets/sprites/", picture.fix)
        self.assertIn("loose", picture.what)
        sound = self.assertFires("PLACE001", "assets/audio/boss_battle.ogg")
        self.assertIn("assets/audio/music/, assets/audio/sfx/ or assets/audio/ambience/", sound.fix)

    def test_place001_other_types(self):
        self.write("src/main/level.json", "{}\n")
        self.write("data/items/sword.tscn", "[gd_scene format=3]\n")
        self.write("assets/sprites/player/hero.psd", b"8BPS\x00\x01")
        self.write("assets/sprites/player/pixel.ttf", TTF)
        self.write("assets/audio/music/hit_flash.gdshader", "shader_type canvas_item;\n")
        self.assertIn("data/", self.assertFires("PLACE001", "src/main/level.json").fix)
        self.assertIn("src/", self.assertFires("PLACE001", "data/items/sword.tscn").fix)
        self.assertIn("raw_assets/", self.assertFires("PLACE001", "assets/sprites/player/hero.psd").fix)
        self.assertIn("assets/fonts/", self.assertFires("PLACE001", "assets/sprites/player/pixel.ttf").fix)
        self.assertIn("assets/shaders/", self.assertFires("PLACE001", "assets/audio/music/hit_flash.gdshader").fix)

    def test_place001_silent_for_correctly_placed_files(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("assets/sprites/player/hero.png.import", png_import("uid://hero0png00000", "assets/sprites/player/hero.png"))
        self.write("assets/sprites/player/my_own_folder/hero_alt.png", PNG)  # user folders inherit the rules
        self.write("assets/sprites/player/hero_frames.tres", '[gd_resource type="SpriteFrames" format=3]\n\n[resource]\n')
        self.write("assets/audio/default_bus_layout.tres", '[gd_resource type="AudioBusLayout" format=3]\n\n[resource]\n')
        self.write("assets/audio/sfx/player/player_jump.wav", WAV)
        self.write("assets/fonts/pixel_main.ttf", TTF)
        self.write("assets/fonts/pixel_main.png", PNG)
        self.write("assets/shaders/water.gdshader", "shader_type canvas_item;\n")
        self.write("assets/README.md", "# Assets\n")
        self.write("data/items/bow.tres", '[gd_resource type="Resource" format=3]\n\n[resource]\n')
        self.write("data/dialogue/intro.json", "{}\n")
        self.write("data/localization/strings.csv", "keys,en\nA,a\n")
        self.write("data/localization/strings.en.translation", b"RSRC")
        self.write("src/entities/player/player.gd", "extends Node\n")
        self.write("src/entities/player/player.gd.uid", "uid://playergd00000\n")
        self.write("src/entities/player/player.tscn", "[gd_scene format=3]\n\n[node name=\"Player\" type=\"Node\"]\n")
        self.write("tests/test_player.gd", "extends Node\n")
        self.write("raw_assets/sprites/hero.aseprite", b"\x00\x01")
        self.write("raw_assets/sprites/hero_export.png", PNG)
        self.write("docs/design.md", "# Design\n")
        self.write("addons/some_plugin/plugin.cfg", '[plugin]\nname="x"\nscript="plugin.gd"\n')
        self.write("addons/some_plugin/plugin.gd", "@tool\nextends EditorPlugin\n")
        self.write("addons/some_plugin/icon.png", PNG)
        self.assertSilent("PLACE001")
        self.assertNoProblems()


# ---------------------------------------------------------------------------
# FILE
# ---------------------------------------------------------------------------


class FileTests(ProjectCase):
    def test_file001_fires_for_empty_files(self):
        self.write("assets/sprites/player/hero.png", b"")
        self.write("src/core/empty.gd", "")
        self.write("src/core/empty.tscn", "")
        self.write("data/dialogue/intro.json", "")
        self.write("src/main/main.gd.uid", "")
        for rel in ("assets/sprites/player/hero.png", "src/core/empty.gd", "src/core/empty.tscn",
                    "data/dialogue/intro.json", "src/main/main.gd.uid"):  # fmt: skip
            self.assertFires("FILE001", rel)
        self.assertSilent("FILE002")  # an empty file is reported once, as empty

    def test_file001_silent_for_placeholder_files_and_ignored_folders(self):
        self.write("raw_assets/sprites/empty.png", b"")
        self.write("docs/empty.txt", "")
        self.write("assets/README.md", "")
        self.write("addons/plugin/empty.gd", "")
        self.assertSilent("FILE001")  # .gitkeep / .gdignore of the healthy project are empty too

    def test_file002_fires_when_content_does_not_match_extension(self):
        self.write("assets/sprites/player/photo.png", JPEG)
        self.write("assets/audio/music/theme.ogg", b"this is not audio at all\n")
        self.write("assets/audio/music/opus_theme.ogg", OGG_OPUS)
        self.write("assets/audio/sfx/ui/click.wav", HTML)
        self.write("assets/audio/music/song.mp3", PNG)
        self.write("assets/ui/icons/icon_bow.svg", PNG)
        self.write("assets/fonts/pixel.ttf", WOFF)
        self.write("assets/sprites/items/key.webp", WAV)
        self.assertIn("JPEG", self.assertFires("FILE002", "assets/sprites/player/photo.png").what)
        self.assertIn("plain text", self.assertFires("FILE002", "assets/audio/music/theme.ogg").what)
        self.assertIn("Opus", self.assertFires("FILE002", "assets/audio/music/opus_theme.ogg").what)
        self.assertIn("web page", self.assertFires("FILE002", "assets/audio/sfx/ui/click.wav").what)
        self.assertFires("FILE002", "assets/audio/music/song.mp3")
        self.assertFires("FILE002", "assets/ui/icons/icon_bow.svg")
        self.assertFires("FILE002", "assets/fonts/pixel.ttf")
        self.assertFires("FILE002", "assets/sprites/items/key.webp")

    def test_file002_silent_for_real_formats(self):
        samples = {
            "assets/sprites/player/a.png": PNG,
            "assets/sprites/player/b.jpg": JPEG,
            "assets/sprites/player/c.jpeg": JPEG,
            "assets/sprites/player/d.webp": WEBP,
            "assets/sprites/player/e.svg": SVG,
            "assets/sprites/player/f.svg": SVG_WITH_PROLOG,
            "assets/audio/music/a.ogg": OGG_VORBIS,
            "assets/audio/music/b.mp3": MP3_ID3,
            "assets/audio/music/c.mp3": MP3_RAW,
            "assets/audio/music/d.mp3": b"\x00" * 64 + MP3_RAW,
            "assets/audio/sfx/ui/a.wav": WAV,
            "assets/fonts/a.ttf": TTF,
            "assets/fonts/b.otf": OTF,
            "assets/fonts/c.ttf": OTF,
            "assets/fonts/d.woff": WOFF,
            "assets/fonts/e.woff2": WOFF2,
            "assets/fonts/f.fnt": b"info face=pixel size=8\n",
            "raw_assets/reference/not_really.png": JPEG,
            "addons/plugin/odd.png": JPEG,
        }
        for rel, content in samples.items():
            self.write(rel, content)
        self.assertSilent("FILE002")
        self.assertNoProblems()

    def test_file003_fires_for_lfs_pointer(self):
        self.write("assets/sprites/player/hero.png", LFS_POINTER)
        self.write("src/world/overworld/overworld_a1.tscn", LFS_POINTER)
        self.assertFires("FILE003", "assets/sprites/player/hero.png")
        self.assertFires("FILE003", "src/world/overworld/overworld_a1.tscn")
        self.assertSilent("FILE002")  # reported once, as a placeholder

    def test_file003_silent_for_real_files(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("data/dialogue/version.txt", "version 3 of the intro text\n")
        self.assertSilent("FILE003")

    def _small_limits(self):
        def change(layout):
            layout["limits"] = {"warn_file_size_mb": 0.05, "max_file_size_mb": 0.2}

        self.edit_layout(change)

    def test_file004_fires_for_large_file(self):
        self._small_limits()
        self.write("assets/sprites/player/big.png", PNG + b"\x00" * 100000)
        self.write("raw_assets/audio/master.flp", b"\x00" * 100000)
        self.assertFires("FILE004", "assets/sprites/player/big.png")
        self.assertFires("FILE004", "raw_assets/audio/master.flp")
        self.assertSilent("FILE005")
        self.assertEqual(self.cli()[0], 0)  # a warning does not fail the check

    def test_file005_fires_for_too_large_file(self):
        self._small_limits()
        self.write("assets/audio/music/huge.wav", WAV + b"\x00" * 300000)
        item = self.assertFires("FILE005", "assets/audio/music/huge.wav")
        self.assertEqual(item.severity, "error")
        self.assertSilent("FILE004", "assets/audio/music/huge.wav")  # one finding per file

    def test_file004_file005_silent_for_small_files_and_exported_builds(self):
        self._small_limits()
        self.write("assets/sprites/player/small.png", PNG)
        self.write("builds/windows/game.exe", b"MZ" + b"\x00" * 300000)
        self.write("builds/game.pck", b"GDPC" + b"\x00" * 300000)
        self.write(".godot/imported/big.ctex", b"\x00" * 300000)
        self.assertSilent("FILE004")
        self.assertSilent("FILE005")

    def test_file006_fires_for_bom_and_invalid_utf8(self):
        self.write("src/core/with_bom.gd", b"\xef\xbb\xbfextends Node\n")
        self.write("src/core/latin1.tscn", b'[gd_scene format=3]\n\n[node name="Caf\xe9" type="Node"]\n')
        self.write("src/core/utf16.gd", "extends Node\n".encode("utf-16"))
        self.assertIn("BOM", self.assertFires("FILE006", "src/core/with_bom.gd").what)
        item = self.assertFires("FILE006", "src/core/latin1.tscn")
        self.assertEqual(item.line, 3)
        self.assertFires("FILE006", "src/core/utf16.gd")

    def test_file006_silent_for_clean_utf8(self):
        self.write("src/core/accents.gd", 'extends Node\n\nconst TITLE := "Caf\u00e9 \u2764 \u65e5\u672c"\n')
        self.write("raw_assets/reference/with_bom.cfg", b"\xef\xbb\xbfa=1\n")
        self.write("docs/with_bom.gd", b"\xef\xbb\xbfextends Node\n")
        self.write("addons/plugin/with_bom.gd", b"\xef\xbb\xbfextends Node\n")
        self.write("data/dialogue/latin1.txt", b"Caf\xe9\n")  # not a Godot text format
        self.assertSilent("FILE006")


# ---------------------------------------------------------------------------
# MERGE
# ---------------------------------------------------------------------------


class MergeTests(ProjectCase):
    def conflict(self, ours, theirs):
        return "\n".join([CONFLICT_START, ours, CONFLICT_MIDDLE, theirs, CONFLICT_END]) + "\n"

    def test_merge001_fires_for_conflict_markers(self):
        self.write("src/core/broken.gd", "extends Node\n" + self.conflict("var a = 1", "var a = 2"))
        self.write("src/main/main.tscn", MAIN_TSCN + self.conflict('text = "a"', 'text = "b"'))
        self.write("tools/helper.py", self.conflict("x = 1", "x = 2"))
        self.write(".github/workflows/ci.yml", "name: ci\n" + ">" * 7 + " other-branch\n")
        item = self.assertFires("MERGE001", "src/core/broken.gd")
        self.assertEqual(item.line, 2)
        self.assertFires("MERGE001", "src/main/main.tscn")
        self.assertFires("MERGE001", "tools/helper.py")
        self.assertFires("MERGE001", ".github/workflows/ci.yml")
        self.assertEqual(len(self.found("MERGE001", "src/core/broken.gd")), 1)  # once per file

    def test_merge001_silent_for_lookalikes(self):
        self.write(
            "data/dialogue/story.txt",
            "Chapter 1\n" + "=" * 7 + "\nOnce upon a time\nHe drew an arrow: " + "<" * 7 + " like this\n",
        )
        self.write("docs/git_help.md", "# Conflicts\n\n" + self.conflict("mine", "theirs"))
        self.write("src/core/arrows.gd", 'extends Node\n\nconst BAR := "%s"\n\t# %s not at the line start\n' % ("<" * 7, ">" * 7))
        self.write("src/core/shift.gd", "extends Node\n\nvar a := 1 << 2\nvar b := 256 >> 2\n")
        self.write("assets/sprites/player/hero.png", PNG + b"\n" + b"<" * 7 + b" HEAD\n")  # binary: never scanned
        self.assertSilent("MERGE001")


# ---------------------------------------------------------------------------
# REF
# ---------------------------------------------------------------------------


class ReferenceTests(ProjectCase):
    def gd(self, body, rel="src/core/refs.gd"):
        self.write(rel, "extends Node\n\n" + body)
        return rel

    def test_ref001_fires_for_missing_paths(self):
        rel = self.gd(
            'const A := preload("res://assets/sprites/player/missing.png")\n'
            "\n"
            "func _ready() -> void:\n"
            '\tvar scene := load("res://src/world/overworld/nowhere.tscn")\n'
            "\tvar single := load('res://src/world/caves/also_nowhere.tscn')\n"
            '\tvar folder := DirAccess.open("res://src/levels/")\n'
            '\tvar hash_is_text := "#"; var after := load("res://src/after_hash.tscn")\n'
        )
        self.write(
            "src/core/broken_scene.tscn",
            "[gd_scene format=3]\n\n"
            '[ext_resource type="Script" path="res://src/core/gone.gd" id="1_x"]\n'
            '[ext_resource type="Texture2D" uid="uid://unknown0uid000" path="res://assets/ui/hud/gone.png" id="2_x"]\n'
            '[ext_resource type="Script" path="sibling_gone.gd" id="3_x"]\n\n'
            '[node name="N" type="Node"]\n',
        )
        self.write("assets/shaders/broken.gdshader", 'shader_type canvas_item;\n#include "res://assets/shaders/gone.gdshaderinc"\n')
        self.write("data/items/broken.tres", '[gd_resource type="Resource" format=3]\n\n[resource]\nicon_path = "res://assets/ui/icons/gone.png"\n')
        self.write("data/items/settings.cfg", '[paths]\nintro="res://src/ui/menus/gone.tscn"\n')
        self.write(
            "project.godot",
            project_godot(extra='\n[gui]\n\ntheme/custom="res://assets/ui/gone_theme.tres"\n'),
        )
        lines = sorted(item.line for item in self.found("REF001", rel))
        self.assertEqual(lines, [3, 6, 7, 8, 9])
        self.assertEqual(sorted(item.line for item in self.found("REF001", "src/core/broken_scene.tscn")), [3, 4, 5])
        self.assertEqual(self.assertFires("REF001", "assets/shaders/broken.gdshader").line, 2)
        self.assertFires("REF001", "data/items/broken.tres")
        self.assertFires("REF001", "data/items/settings.cfg")
        item = self.assertFires("REF001", "project.godot")
        self.assertIn("gone_theme.tres", item.what)
        self.assertIn("validator:ignore", item.fix)

    def test_ref001_mentions_a_file_with_the_same_name_elsewhere(self):
        self.write("assets/sprites/npcs/old_man.png", PNG)
        rel = self.gd('const A := preload("res://assets/sprites/player/old_man.png")\n')
        self.assertIn("res://assets/sprites/npcs/old_man.png", self.assertFires("REF001", rel).what)

    def test_ref001_silent_for_legitimate_references(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("src/world/overworld/level_1.tscn", "[gd_scene format=3]\n")
        self.write("data/localization/strings.csv", "keys,en\nA,a\n")
        self.gd(
            "# preload(\"res://in/a/comment.png\") is ignored\n"
            "## doc comment 'res://also/ignored.png'\n"
            'const HERO := preload("res://assets/sprites/player/hero.png")  # trailing "res://comment.png"\n'
            'const SCRIPT := preload("res://src/main/main.gd")\n'
            "const SINGLE := preload('res://src/main/main.tscn')\n"
            'const NAME := &"res://src/main/main.gd"\n'
            'const HASH := "# res://src/main/main.gd is fine because it exists"\n'
            'const NOT_A_PATH := "see res://nothing/here.png for details"\n'
            "\n"
            "func _ready() -> void:\n"
            '\tvar by_number := load("res://src/world/overworld/level_%d.tscn" % 1)\n'
            '\tvar by_name := load("res://src/world/overworld/{name}.tscn".format({"name": "level_1"}))\n'
            '\tvar joined := load("res://src/world/overworld/level_" + str(1) + ".tscn")\n'
            '\tvar folder := DirAccess.open("res://src/world/overworld/")\n'
            '\tvar folder_no_slash := DirAccess.open("res://src/world")\n'
            '\tvar root := DirAccess.open("res://")\n'
            '\tvar cache := "res://.godot/imported/hero.png-abc.ctex"\n'
            '\tvar save := "user://save_game.json"\n'
            '\tvar optional := load("res://override_settings.tres")  # validator:ignore\n'
            '\tvar translation := load("res://data/localization/strings.en.translation")\n'
            '\tvar pattern := "res://data/*.json"\n'
            '\tvar text := """multi-line text\n'
            "res://not/a/real/path.png inside a paragraph\n"
            '"""\n'
            '\tvar sub := "res://src/main/main.tscn::Script_abc12"\n'
        )
        self.write("src/world/overworld/level_helper.gd", "extends Node\n")
        self.write("addons/plugin/plugin.gd", '@tool\nextends EditorPlugin\nconst X := "res://optional/user_config.json"\n')
        self.write("raw_assets/reference/old.gd", 'const X := preload("res://gone.png")\n')
        self.write(
            "src/world/overworld/level_1.tscn",
            "[gd_scene format=3]\n\n"
            "; a comment with res://ignored/path.png\n"
            '[ext_resource type="Texture2D" path="res://assets/sprites/player/hero.png" id="1_h"]\n'
            '[ext_resource type="Script" path="../../main/main.gd" id="2_m"]\n'
            '[ext_resource type="Script" path="level_helper.gd" id="3_l"]\n\n'
            '[node name="Level" type="Node2D"]\n'
            'metadata/note = "text with \\"res://quoted/inside.png\\" in the middle"\n',
        )
        self.assertSilent("REF001")
        self.assertSilent("REF002")
        self.assertNoProblems()

    def test_ref002_fires_for_wrong_letter_case(self):
        self.write("assets/sprites/player/hero.png", PNG)
        rel = self.gd(
            'const A := preload("res://assets/Sprites/player/Hero.png")\n'
            'const B := "res://SRC/main/"\n'
            'const C := "res://src/Main/mai"\n'
        )
        self.write(
            "src/core/case_scene.tscn",
            '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://src/main/Main.gd" id="1_x"]\n',
        )
        items = dict((item.line, item) for item in self.found("REF002", rel))
        self.assertEqual(sorted(items), [3, 4, 5])
        self.assertIn('exactly "res://assets/sprites/player/hero.png"', items[3].fix)
        self.assertIn("res://src/main/main.gd", self.assertFires("REF002", "src/core/case_scene.tscn").fix)
        self.assertSilent("REF001")

    def test_ref002_silent_for_exact_case(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.gd('const A := preload("res://assets/sprites/player/hero.png")\n')
        self.assertSilent("REF002")

    def test_ref003_fires_for_machine_specific_paths(self):
        rel = self.gd(
            'const A := "C:/Users/me/Desktop/hero.png"\n'
            'const B := "D:\\\\Art\\\\hero.png"\n'
            'const C := "/home/me/art/hero.png"\n'
            'const D := "/Users/me/art/hero.png"\n'
            'const E := "file:///tmp/hero.png"\n'
        )
        self.write(
            "src/core/abs_scene.tscn",
            '[gd_scene format=3]\n\n[node name="N" type="Node"]\nmetadata/source = "C:\\\\Users\\\\me\\\\hero.png"\n',
        )
        self.write("export_presets.cfg", '[preset.0]\n\nname="Linux"\nexport_path="/home/me/builds/game.x86_64"\n')
        self.assertEqual(sorted(item.line for item in self.found("REF003", rel)), [3, 4, 5, 6, 7])
        self.assertEqual(self.assertFires("REF003", "src/core/abs_scene.tscn").line, 4)
        self.assertIn("Project > Export", self.assertFires("REF003", "export_presets.cfg").fix)

    def test_ref003_silent_for_project_paths_and_lookalikes(self):
        self.gd(
            "# my art lives in C:/Users/me/art and /home/me/art\n"
            'const A := "res://src/main/main.gd"\n'
            'const B := "user://save.json"\n'
            'const C := "https://example.com/home/index.html"\n'
            'const D := "/root/Main/Player"\n'
            'const E := "world/home/door"\n'
            'const F := "Q:\\nWhere is my home?\\nA:\\nOver there\\n"\n'
            'const G := "Score 3:/5"\n'
            'const H := "ratio 16:9 / 4:3"\n'
            'const I := "C:/Users/me/x.png"  # validator:ignore\n'
            "\n"
            "func open_save_folder() -> void:\n"
            '\tOS.shell_open("file://" + ProjectSettings.globalize_path("user://"))\n'
            '\tvar on_linux := OS.get_executable_path().begins_with("/home/")\n'
        )
        # export presets exactly as Godot writes them, including its default deploy scripts
        self.write(
            "export_presets.cfg",
            '[preset.0]\n\nname="Linux"\nplatform="Linux"\nrunnable=true\ncustom_features=""\n'
            'export_filter="all_resources"\ninclude_filter=""\nexclude_filter=""\n'
            'export_path="builds/linux/game.x86_64"\npatches=PackedStringArray()\n\n'
            '[preset.0.options]\n\ncustom_template/debug=""\ncustom_template/release=""\n'
            'ssh_remote_deploy/host="user@host_ip"\nssh_remote_deploy/port="22"\n'
            'ssh_remote_deploy/run_script="#!/usr/bin/env bash\nexport DISPLAY=:0\n'
            'unzip -o -q \\"{temp_dir}/{archive_name}\\" -d \\"{temp_dir}\\"\n'
            '\\"{temp_dir}/{exe_name}\\" {cmd_args}"\n'
            'ssh_remote_deploy/cleanup_script="#!/usr/bin/env bash\n'
            'pkill -x -f \\"{temp_dir}/{exe_name} {cmd_args}\\"\nrm -rf \\"{temp_dir}\\""\n\n'
            '[preset.1]\n\nname="Windows Desktop"\nplatform="Windows Desktop"\n'
            'export_path="../exports/game.exe"\n\n[preset.1.options]\n\n'
            "ssh_remote_deploy/run_script=\"Expand-Archive -LiteralPath '{temp_dir}\\\\{archive_name}' "
            "-DestinationPath '{temp_dir}'\n$action = New-ScheduledTaskAction -Execute "
            "'{temp_dir}\\\\{exe_name}' -Argument '{cmd_args}'\"\n",
        )
        self.assertSilent("REF003")
        self.assertNoProblems()

    def test_validator_ignore_opts_a_line_out_of_reference_checks(self):
        rel = self.gd(
            'const A := preload("res://nope/a.png")\n'
            'const B := preload("res://nope/b.png")  # validator:ignore\n'
        )
        self.assertEqual([item.line for item in self.found("REF001", rel)], [3])


# ---------------------------------------------------------------------------
# UID
# ---------------------------------------------------------------------------


class UidTests(ProjectCase):
    def test_uid001_fires_for_two_scenes_with_the_same_uid(self):
        self.write("src/world/caves/cave_01.tscn", '[gd_scene format=3 uid="uid://dup0scene0000"]\n')
        self.write("src/world/caves/cave_02.tscn", '[gd_scene format=3 uid="uid://dup0scene0000"]\n')
        item = self.assertFires("UID001", "src/world/caves/cave_01.tscn")
        self.assertIn("src/world/caves/cave_02.tscn", item.what)
        self.assertEqual(len(self.found("UID001")), 1)

    def test_uid001_fires_across_sidecar_kinds(self):
        self.write("src/core/a.gd", "extends Node\n")
        self.write("src/core/a.gd.uid", "uid://dup0script000\n")
        self.write("src/core/b.gd", "extends Node\n")
        self.write("src/core/b.gd.uid", "uid://dup0script000\n")
        self.write("assets/sprites/player/a.png", PNG)
        self.write("assets/sprites/player/a.png.import", png_import("uid://dup0mixed0000", "assets/sprites/player/a.png"))
        self.write("data/items/bow.tres", '[gd_resource type="Resource" format=3 uid="uid://dup0mixed0000"]\n\n[resource]\n')
        self.assertFires("UID001", "src/core/a.gd")
        self.assertFires("UID001", "assets/sprites/player/a.png")

    def test_uid001_silent_when_a_uid_is_only_referenced_elsewhere(self):
        """A file, its sidecar and every scene that uses it all show the same uid: that is normal."""
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("assets/sprites/player/hero.png.import", png_import("uid://hero0png00000", "assets/sprites/player/hero.png"))
        self.write("src/main/main.gd.uid", "uid://main0script00\n")
        for name in ("room_a", "room_b"):
            self.write(
                "src/world/caves/%s.tscn" % name,
                '[gd_scene format=3 uid="uid://%s0scene0"]\n\n'
                '[ext_resource type="Texture2D" uid="uid://hero0png00000" path="res://assets/sprites/player/hero.png" id="1_h"]\n'
                '[ext_resource type="Script" uid="uid://main0script00" path="res://src/main/main.gd" id="2_m"]\n\n'
                '[node name="Room" type="Node2D"]\n'
                'metadata/also_mentions = "uid://hero0png00000"\n' % name.replace("_", "0"),
            )
        self.write("src/core/loader.gd", 'extends Node\n\nconst HERO := preload("uid://hero0png00000")\n')
        self.assertSilent("UID001")
        self.assertSilent("UID002")
        self.assertNoProblems()

    def test_uid002_fires_when_uid_and_path_disagree(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("assets/sprites/player/hero.png.import", png_import("uid://hero0png00000", "assets/sprites/player/hero.png"))
        self.write("assets/sprites/npcs/old_man.png", PNG)
        self.write(
            "src/world/caves/room.tscn",
            "[gd_scene format=3]\n\n"
            '[ext_resource type="Texture2D" uid="uid://hero0png00000" path="res://assets/sprites/player/old_name.png" id="1_stale"]\n'
            '[ext_resource type="Texture2D" uid="uid://hero0png00000" path="res://assets/sprites/npcs/old_man.png" id="2_other"]\n',
        )
        items = self.found("UID002", "src/world/caves/room.tscn")
        self.assertEqual(sorted(item.line for item in items), [3, 4])
        self.assertEqual(items[0].severity, "warning")
        self.assertIn("res://assets/sprites/player/hero.png", items[0].what)
        # Godot loads through the uid, so the stale text path is not a broken link
        self.assertSilent("REF001")
        self.assertEqual(self.cli()[0], 0)

    def test_uid002_silent_when_they_agree_or_the_uid_is_unknown(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("assets/sprites/player/hero.png.import", png_import("uid://hero0png00000", "assets/sprites/player/hero.png"))
        self.write("assets/sprites/npcs/old_man.png", PNG)  # opened in Godot later: no sidecar yet
        self.write(
            "src/world/caves/room.tscn",
            "[gd_scene format=3]\n\n"
            '[ext_resource type="Texture2D" uid="uid://hero0png00000" path="res://assets/sprites/player/hero.png" id="1_h"]\n'
            '[ext_resource type="Texture2D" uid="uid://not0known0yet" path="res://assets/sprites/npcs/old_man.png" id="2_o"]\n',
        )
        self.assertSilent("UID002")
        self.assertNoProblems()


# ---------------------------------------------------------------------------
# SIDE
# ---------------------------------------------------------------------------


class SidecarTests(ProjectCase):
    def test_side001_fires_for_orphan_sidecars(self):
        self.write("assets/sprites/player/deleted.png.import", png_import("uid://deleted000000", "assets/sprites/player/deleted.png"))
        self.write("src/core/renamed.gd.uid", "uid://renamed000000\n")
        item = self.assertFires("SIDE001", "assets/sprites/player/deleted.png.import")
        self.assertIn("deleted.png", item.what)
        self.assertFires("SIDE001", "src/core/renamed.gd.uid")
        # an orphan is reported once, not also as a naming / placement problem
        self.assertSilent("PLACE001")
        self.assertSilent("NAME001")

    def test_side001_silent_when_the_source_exists_or_godot_does_not_look(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("assets/sprites/player/hero.png.import", png_import("uid://hero0png00000", "assets/sprites/player/hero.png"))
        self.write("src/main/main.gd.uid", "uid://main0script00\n")
        self.write("raw_assets/reference/leftover.png.import", "x\n")
        self.write("addons/plugin/leftover.gd.uid", "uid://leftover00000\n")
        self.assertSilent("SIDE001")

    def test_side002_is_only_an_info_note(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("assets/shaders/water.gdshader", "shader_type canvas_item;\n")
        for rel in ("assets/sprites/player/hero.png", "assets/shaders/water.gdshader", "src/main/main.gd", "icon.svg"):
            self.assertFires("SIDE002", rel, severity="info")
        code, output = self.cli("--strict")
        self.assertEqual(code, 0)
        self.assertIn("4 info", output)
        self.assertIn("INFO [SIDE002] 4 files", output)
        self.assertNotIn("INFO", self.cli("--quiet")[1])
        self.assertNotIn("SIDE002", self.cli("--format", "github")[1])

    def test_side002_silent_when_sidecars_exist_or_none_are_needed(self):
        self.write("icon.svg.import", ICON_IMPORT)
        self.write("src/main/main.gd.uid", "uid://main0script00\n")
        self.write("data/dialogue/intro.json", "{}\n")
        self.write("data/items/bow.tres", '[gd_resource type="Resource" format=3]\n\n[resource]\n')
        self.write("raw_assets/reference/sketch.png", PNG)
        self.write("addons/plugin/icon.png", PNG)
        self.assertSilent("SIDE002")


# ---------------------------------------------------------------------------
# CLASS
# ---------------------------------------------------------------------------


class ClassNameTests(ProjectCase):
    def test_class001_fires_for_duplicate_class_name(self):
        self.write("src/entities/player/player.gd", "class_name Player\nextends CharacterBody2D\n")
        self.write("src/entities/npcs/player_copy.gd", "@tool\nclass_name Player extends Node2D\n")
        item = self.assertFires("CLASS001")
        self.assertIn("src/entities/player/player.gd", item.what)
        self.assertIn("src/entities/npcs/player_copy.gd", item.what)
        self.assertEqual(len(self.found("CLASS001")), 1)

    def test_class001_fires_between_project_and_addon(self):
        self.write("src/core/state_machine.gd", "class_name StateMachine\nextends Node\n")
        self.write("addons/fsm/state_machine.gd", "class_name StateMachine\nextends Node\n")
        self.assertFires("CLASS001")

    def test_class001_silent_for_distinct_classes_and_lookalikes(self):
        self.write("src/entities/player/player.gd", "class_name Player extends CharacterBody2D\n")
        self.write(
            "src/entities/enemies/slime.gd",
            "# class_name Player would clash\n"
            "class_name Slime\n"
            "extends CharacterBody2D\n"
            "\n"
            'const HELP := "class_name Player"\n'
            'const LONG := """\n'
            "class_name Player\n"
            '"""\n'
            "\n"
            "class Player:\n"
            "\tvar class_name_label := 1\n",
        )
        self.write("raw_assets/reference/old_player.gd", "class_name Player\n")
        self.write("docs/example.gd", "class_name Player\n")
        self.assertSilent("CLASS001")
        self.assertSilent("CLASS002")
        self.assertNoProblems()

    def test_class002_fires_for_non_pascal_case(self):
        self.write("src/core/player_state.gd", "class_name player_state\nextends Node\n")
        self.write("src/core/camel.gd", "class_name cameraRig extends Node\n")
        item = self.assertFires("CLASS002", "src/core/player_state.gd")
        self.assertEqual(item.severity, "warning")
        self.assertIn('"PlayerState"', item.fix)
        self.assertIn('"CameraRig"', self.assertFires("CLASS002", "src/core/camel.gd").fix)

    def test_class002_silent_for_pascal_case_and_addons(self):
        self.write("src/core/a.gd", "class_name PlayerState\nextends Node\n")
        self.write("src/core/b.gd", "class_name HUD extends Control\n")
        self.write("src/core/c.gd", "class_name Camera2DRig extends Node\n")
        self.write("addons/plugin/d.gd", "class_name some_plugin_class\nextends Node\n")
        self.assertSilent("CLASS002")


# ---------------------------------------------------------------------------
# PROJ
# ---------------------------------------------------------------------------


class ProjectFileTests(ProjectCase):
    def test_proj001_fires_when_project_file_is_missing(self):
        self.remove("project.godot")
        self.assertFires("PROJ001", "project.godot")
        self.assertEqual(self.cli()[0], 1)  # a finding, not "cannot run"

    def test_proj001_fires_for_missing_main_scene(self):
        self.write("project.godot", project_godot(main_scene='"res://src/main/title_screen.tscn"'))
        item = self.assertFires("PROJ001", "project.godot")
        self.assertIn("main scene", item.what)
        self.assertSilent("REF001")  # reported once

    def test_proj001_fires_when_no_main_scene_is_set(self):
        self.write("project.godot", project_godot(main_scene=None))
        self.assertIn("No main scene", self.assertFires("PROJ001").what)
        self.write("project.godot", project_godot(main_scene='""'))
        self.assertIn("empty", self.assertFires("PROJ001").what)

    def test_proj001_fires_for_wrong_case_and_non_project_paths(self):
        self.write("project.godot", project_godot(main_scene='"res://src/Main/main.tscn"'))
        self.assertIn("res://src/main/main.tscn", self.assertFires("PROJ001").fix)
        self.write("project.godot", project_godot(main_scene='"C:/games/main.tscn"'))
        self.assertIn("res://", self.assertFires("PROJ001").what)
        self.write("project.godot", project_godot(main_scene='"res://src/main"'))
        self.assertFires("PROJ001")

    def test_proj001_fires_for_missing_autoload_and_icon(self):
        self.write(
            "project.godot",
            project_godot(
                icon='"res://icon.png"',
                extra='\n[autoload]\n\nGameState="*res://src/autoload/game_state.gd"\nAudio="res://src/autoload/audio.tscn"\n',
            ),
        )
        whats = [item.what for item in self.found("PROJ001")]
        self.assertEqual(len(whats), 3, whats)
        self.assertTrue(any('autoload "GameState"' in what and "res://src/autoload/game_state.gd" in what for what in whats))
        self.assertTrue(any('autoload "Audio"' in what for what in whats))
        self.assertTrue(any("project icon" in what for what in whats))
        self.assertSilent("REF001")

    def test_proj001_unknown_uid_is_only_a_warning(self):
        self.write("project.godot", project_godot(main_scene='"uid://nobody0has0it"'))
        item = self.assertFires("PROJ001", "project.godot", severity="warning")
        self.assertIn("uid://nobody0has0it", item.what)
        self.assertEqual(self.cli()[0], 0)
        self.assertEqual(self.cli("--strict")[0], 1)

    def test_proj001_fires_when_uid_belongs_to_a_missing_file(self):
        self.write("src/autoload/game_state.gd.uid", "uid://h1gamestate00\n")  # the script itself is gone
        self.write("project.godot", project_godot(extra='\n[autoload]\n\nGameState="*uid://h1gamestate00"\n'))
        item = self.assertFires("PROJ001", "project.godot", severity="error")
        self.assertIn("src/autoload/game_state.gd", item.what)

    def test_proj001_silent_for_uid_and_star_forms(self):
        self.write("src/main/main.tscn", '[gd_scene format=3 uid="uid://b1mainscene00"]\n\n[node name="Main" type="Node"]\n')
        self.write("icon.svg.import", ICON_IMPORT)
        self.write("src/autoload/game_state.gd", "extends Node\n")
        self.write("src/autoload/game_state.gd.uid", "uid://h1gamestate00\n")
        self.write("src/autoload/audio.tscn", '[gd_scene format=3 uid="uid://k1audio0scene"]\n')
        self.write(
            "project.godot",
            project_godot(
                main_scene='"uid://b1mainscene00"',
                icon='"uid://c1con0svg0abc"',
                extra=(
                    "\n[autoload]\n\n"
                    'GameState="*uid://h1gamestate00"\n'
                    'Audio="*res://src/autoload/audio.tscn"\n'
                    'Plain="res://src/autoload/game_state.gd"\n'
                ),
            ),
        )
        self.assertSilent("PROJ001")
        self.assertNoProblems()

    def test_proj001_silent_without_icon(self):
        self.write("project.godot", project_godot(icon=None))
        self.assertSilent("PROJ001")
        self.write("project.godot", project_godot(icon='""'))
        self.assertSilent("PROJ001")

    def test_proj002_fires_for_version_mismatch(self):
        self.write("project.godot", project_godot(features='"4.6", "GL Compatibility"'))
        item = self.assertFires("PROJ002", "project.godot")
        self.assertEqual(item.severity, "warning")
        self.assertIn("4.6", item.what)
        self.assertIn("4.7.2-stable", item.what)

    def test_proj002_silent_when_versions_match_or_cannot_be_compared(self):
        self.assertSilent("PROJ002")  # 4.7 vs 4.7.2-stable
        self.write("project.godot", project_godot(features='"4.7", "Forward Plus", "C#"'))
        self.assertSilent("PROJ002")
        self.write("project.godot", project_godot(features=None))
        self.assertSilent("PROJ002")
        self.write("project.godot", project_godot(features='"4.6", "GL Compatibility"'))
        self.remove(".godot-version")
        self.assertSilent("PROJ002")


# ---------------------------------------------------------------------------
# GIT
# ---------------------------------------------------------------------------


def git_available():
    try:
        return subprocess.run(["git", "--version"], stdout=subprocess.PIPE, stderr=subprocess.PIPE).returncode == 0
    except OSError:
        return False


class GitTests(ProjectCase):
    def git(self, *args):
        result = subprocess.run(["git", "-C", self.root] + list(args), stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.assertEqual(result.returncode, 0, result.stderr.decode("utf-8", "replace"))

    def test_git001_silent_without_a_repository(self):
        self.write(".godot/editor/cache.cfg", "x=1\n")
        self.write("builds/game.exe", b"MZ")
        self.assertSilent("GIT001")
        self.assertNoProblems()

    @unittest.skipUnless(git_available(), "git is not installed")
    def test_git001_fires_for_tracked_cache_and_builds(self):
        self.git("init", "-q")
        self.write(".godot/editor/cache.cfg", "x=1\n")
        self.write(".godot/uid_cache.bin", b"\x00")
        self.write("builds/windows/game.exe", b"MZ")
        self.write("builds/README.md", "notes\n")
        self.git("add", "-f", ".godot", "builds")
        item = self.assertFires("GIT001", ".godot")
        self.assertIn("2 files", item.what)
        self.assertIn("git rm -r --cached .godot", item.fix)
        self.assertFires("GIT001", "builds/windows/game.exe")
        self.assertFires("GIT001", "builds/README.md")
        self.assertEqual(len(self.found("GIT001")), 3)  # builds/.gitkeep and builds/.gdignore are fine

    @unittest.skipUnless(git_available(), "git is not installed")
    def test_git001_silent_for_a_clean_repository(self):
        self.git("init", "-q")
        self.write(".godot/editor/cache.cfg", "x=1\n")
        self.write("builds/windows/game.exe", b"MZ")
        self.git("add", ".")  # .gitignore keeps the cache and the builds out
        self.assertSilent("GIT001")
        self.assertNoProblems()


# ---------------------------------------------------------------------------
# Tree walking
# ---------------------------------------------------------------------------


class WalkTests(ProjectCase):
    def test_symlinks_are_never_followed_out_of_the_project(self):
        outside = tempfile.mkdtemp(prefix="validator_outside_")
        self.addCleanup(shutil.rmtree, outside, True)
        with open(os.path.join(outside, "Bad Name.png"), "wb") as handle:
            handle.write(JPEG)
        with open(os.path.join(outside, "secret.gd"), "w") as handle:
            handle.write("class_name Main\n" + CONFLICT_START + "\n")
        try:
            os.symlink(outside, self.path("assets/sprites/player/linked_folder"))
            os.symlink(os.path.join(outside, "secret.gd"), self.path("src/core/linked.gd"))
        except (OSError, NotImplementedError, AttributeError):
            self.skipTest("symbolic links are not available here")
        self.write("src/core/uses_link.gd", 'extends Node\nconst A := preload("res://assets/sprites/player/linked_folder/x.png")\n')
        project, findings = vp.validate(self.root)
        self.assertFalse(any("linked_folder/" in rel for rel in project.files))
        self.assertFalse(project.files["src/core/linked.gd"].readable)
        self.assertEqual([item for item in findings if item.severity != "info"], [])

    def test_nested_godot_project_is_ignored_like_godot_does(self):
        self.write("addons/plugin/demo/project.godot", "config_version=5\n")
        self.write("src/core/Demo Project/project.godot", "config_version=5\n")
        self.write("src/core/Demo Project/Bad Name.gd", 'const A := preload("res://gone.png")\n')
        self.assertNoProblems()

    def test_paths_use_forward_slashes(self):
        self.write("src/entities/player/hero.png", PNG)
        item = self.assertFires("PLACE001")
        self.assertEqual(item.path, "src/entities/player/hero.png")

    def test_each_file_is_read_at_most_once(self):
        self.write("src/core/refs.gd", 'class_name Refs extends Node\nconst A := preload("res://src/main/main.gd")\n')
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("assets/sprites/player/hero.svg", SVG)
        self.write("data/dialogue/intro.json", "{}\n")
        opened = []
        real_open = open

        def counting_open(file, *args, **kwargs):
            opened.append(os.path.abspath(str(file)))
            return real_open(file, *args, **kwargs)

        vp.open = counting_open  # module-level name shadows the builtin inside the validator only
        try:
            vp.validate(self.root)
        finally:
            del vp.open
        inside = [path for path in opened if not path.endswith("project_layout.json")]
        self.assertEqual(len(inside), len(set(inside)), sorted(path for path in inside if inside.count(path) > 1))
        self.assertIn(self.path("src/core/refs.gd"), inside)


# ---------------------------------------------------------------------------
# Tokenizers and parsers (real Godot syntax)
# ---------------------------------------------------------------------------


class TokenizerTests(unittest.TestCase):
    def strings(self, text, token_re):
        return vp.tokenize(text, token_re)[0]

    def test_gdscript_comments_and_strings(self):
        source = (
            "# a \"comment\" with 'quotes' and res://x\n"
            'var a = "#not a comment"  # real comment "x"\n'
            "var b = 'single # quoted'\n"
            'var c = "escaped \\" quote # still string"\n'
            'var d = r"raw\\d+" + &"name" + ^"Node/Path"\n'
            "var e = $\"Node With Spaces\".text\n"
            'var f = """triple "quoted" # text\n'
            "second line 'it''s'\n"
            '"""\n'
            "var g = '''other\ntriple'''\n"
            'var h = ""\n'
            'var after = "found"\n'
        )
        strings, code = vp.tokenize(source, vp.GDSCRIPT_TOKEN_RE)
        self.assertEqual(
            [value for _line, value in strings],
            [
                "#not a comment",
                "single # quoted",
                'escaped \\" quote # still string',
                "raw\\d+",
                "name",
                "Node/Path",
                "Node With Spaces",
                'triple "quoted" # text\nsecond line \'it\'\'s\'\n',
                "other\ntriple",
                "",
                "found",
            ],
        )
        self.assertEqual([line for line, _value in strings], [2, 3, 4, 5, 5, 5, 6, 7, 10, 12, 13])
        self.assertNotIn("comment", code)
        self.assertEqual(code.count("\n"), source.count("\n"))  # line numbers survive

    def test_gdscript_string_may_span_lines(self):
        strings = self.strings('var a = "first\nsecond # not a comment"\nvar b = "next"\n', vp.GDSCRIPT_TOKEN_RE)
        self.assertEqual(strings, [(1, "first\nsecond # not a comment"), (3, "next")])

    def test_godot_text_format_comments_and_strings(self):
        source = (
            "; It's best edited using the editor UI\n"
            ';   [section] ; with "quotes"\n'
            'key="value ; not a comment"\n'
            'other="multi\nline \\"escaped\\" text"\n'
            "color=Color(1, 1, 1, 1) ; trailing\n"
        )
        strings = self.strings(source, vp.GODOT_TEXT_TOKEN_RE)
        self.assertEqual(strings, [(3, "value ; not a comment"), (4, 'multi\nline \\"escaped\\" text')])

    def test_shader_comments_and_includes(self):
        source = (
            "shader_type canvas_item;\n"
            '// #include "res://commented/out.gdshaderinc"\n'
            '/* block\n#include "res://also/commented.gdshaderinc"\n*/\n'
            '#include "res://assets/shaders/common.gdshaderinc"\n'
        )
        self.assertEqual(self.strings(source, vp.SHADER_TOKEN_RE), [(6, "res://assets/shaders/common.gdshaderinc")])

    def test_class_name_forms(self):
        def names(source):
            return vp.CLASS_NAME_RE.findall(vp.tokenize(source, vp.GDSCRIPT_TOKEN_RE)[1])

        self.assertEqual(names("class_name Foo\nextends Node\n"), ["Foo"])
        self.assertEqual(names("class_name Foo extends Bar\n"), ["Foo"])
        self.assertEqual(names("@tool\n@icon(\"res://icon.svg\")\nclass_name Foo extends Bar\n"), ["Foo"])
        self.assertEqual(names('@icon("res://icon.svg") class_name Foo\n'), ["Foo"])
        self.assertEqual(names("class_name   Foo2D # comment\n"), ["Foo2D"])
        self.assertEqual(names("# class_name Foo\nvar s = \"class_name Foo\"\n"), [])
        self.assertEqual(names("class Inner:\n\tvar x := obj.class_name\n"), [])
        self.assertEqual(names("func f(info):\n\treturn info.class_name if info else null\n"), [])

    def test_project_godot_parsing(self):
        entries = vp.parse_godot_config(
            project_godot(extra='\n[autoload]\n\nGameState="*res://src/autoload/game_state.gd"\n')
        )
        by_key = dict(((entry.section, entry.key), entry) for entry in entries)
        self.assertEqual(by_key[("application", "run/main_scene")].strings[0][1], "res://src/main/main.tscn")
        self.assertEqual(
            [value for _line, value in by_key[("application", "config/features")].strings],
            ["4.7", "GL Compatibility"],
        )
        self.assertEqual(by_key[("autoload", "GameState")].strings[0][1], "*res://src/autoload/game_state.gd")
        colors = by_key[("file_customization", "folder_colors")]
        self.assertEqual(len(colors.strings), 4)  # the multi-line dictionary belongs to one entry
        self.assertNotIn(("", "param"), by_key)  # the header comment is not parsed as settings

    def test_uid_declarations(self):
        self.assertEqual(vp.HEADER_UID_RE.match('[gd_scene format=3 uid="uid://abc"]\n').group(1), "uid://abc")
        self.assertEqual(
            vp.HEADER_UID_RE.match('[gd_resource type="TileSet" format=3 uid="uid://abc"]\n').group(1), "uid://abc"
        )
        self.assertEqual(
            vp.HEADER_UID_RE.match('[gd_scene load_steps=4 format=3 uid="uid://c8xk2"]\n').group(1), "uid://c8xk2"
        )
        self.assertIsNone(vp.HEADER_UID_RE.match("[gd_scene format=3]\n"))
        # an ext_resource uid further down is a reference, not a declaration
        self.assertIsNone(
            vp.HEADER_UID_RE.match('[gd_scene format=3]\n\n[ext_resource type="Script" uid="uid://xyz" path="res://a.gd" id="1"]\n')
        )
        self.assertEqual(vp.IMPORT_UID_RE.search(ICON_IMPORT).group(1), "uid://c1con0svg0abc")


# ---------------------------------------------------------------------------
# Command line: exit codes, formats, options
# ---------------------------------------------------------------------------


class CommandLineTests(ProjectCase):
    def test_exit_0_when_healthy(self):
        code, output = self.cli()
        self.assertEqual(code, 0)
        lines = output.strip().split("\n")
        self.assertTrue(lines[-2].startswith("Summary: 0 errors, 0 warnings, "), lines[-2])
        self.assertEqual(lines[-1], "RESULT: PASS - no problems found.")

    def test_exit_1_and_text_shape_when_there_is_an_error(self):
        self.write("assets/sprites/player/Player Walk.png", PNG)
        code, output = self.cli()
        self.assertEqual(code, 1)
        lines = output.split("\n")
        index = lines.index("ERROR [NAME001] assets/sprites/player/Player Walk.png")
        self.assertTrue(lines[index + 1].startswith("    what: "))
        self.assertTrue(lines[index + 2].startswith("    fix:  "))
        self.assertIn('"player_walk.png"', lines[index + 2])
        self.assertEqual(lines[index + 3], "")
        tail = output.strip().split("\n")
        self.assertTrue(tail[-2].startswith("Summary: 1 error, 0 warnings, "), tail[-2])
        self.assertTrue(tail[-1].startswith("RESULT: FAIL"), tail[-1])

    def test_a_reader_that_stops_early_does_not_cause_a_crash(self):
        # like "python3 tools/validate_project.py | head": the verdict still comes back
        class ClosedPipe(io.StringIO):
            def write(self, text):
                raise BrokenPipeError(32, "Broken pipe")

        self.write("assets/sprites/player/Player Walk.png", PNG)
        with contextlib.redirect_stdout(ClosedPipe()), contextlib.redirect_stderr(io.StringIO()) as errors:
            code = vp.main(["--root", self.root])
        self.assertEqual(code, 1)
        self.assertEqual(errors.getvalue(), "")

    def test_errors_are_listed_before_warnings(self):
        self.write("src/core/player_state.gd", "class_name player_state\nextends Node\n")
        self.write("assets/sprites/player/Player Walk.png", PNG)
        output = self.cli()[1]
        self.assertLess(output.index("ERROR [NAME001]"), output.index("WARNING [CLASS002]"))
        self.assertIn("WARNING [CLASS002] src/core/player_state.gd (line 1)", output)

    def test_strict_turns_warnings_into_failure(self):
        self.write("src/core/player_state.gd", "class_name player_state\nextends Node\n")
        code, output = self.cli()
        self.assertEqual(code, 0)
        self.assertIn("RESULT: PASS - no errors (1 warning", output)
        code, output = self.cli("--strict")
        self.assertEqual(code, 1)
        self.assertIn("RESULT: FAIL", output)

    def test_exit_2_when_the_check_cannot_run(self):
        missing = os.path.join(self.root, "does_not_exist")
        buffer = io.StringIO()
        with contextlib.redirect_stdout(buffer):
            self.assertEqual(vp.main(["--root", missing]), 2)
        self.assertIn("CANNOT RUN", buffer.getvalue())

        self.assertEqual(self.cli("--format", "nonsense")[0], 2)  # bad command line

        self.write("tools/project_layout.json", "{ this is not json")
        code, output = self.cli()
        self.assertEqual(code, 2)
        self.assertIn("tools/project_layout.json", output)

        def unknown_group(layout):
            layout["folders"][1]["allow"] = ["pictures"]

        self.edit_layout(unknown_group)
        self.assertEqual(self.cli()[0], 2)

        self.write("tools/project_layout.json", '{"naming": {"pattern": "("}}')
        self.assertEqual(self.cli()[0], 2)

        self.remove("tools/project_layout.json")
        code, output = self.cli()
        self.assertEqual(code, 2)
        self.assertIn("not the project", output)

    def test_layout_saved_with_a_bom_still_loads(self):
        with open(REAL_LAYOUT, "rb") as handle:
            self.write("tools/project_layout.json", b"\xef\xbb\xbf" + handle.read())
        self.assertEqual(self.cli()[0], 0)

    def test_internal_errors_are_exit_2_not_exit_1(self):
        def exploding_check(project):
            raise RuntimeError("boom")
            yield  # pragma: no cover

        vp.CHECK_FUNCTIONS.append(exploding_check)
        try:
            code, output = self.cli()
        finally:
            vp.CHECK_FUNCTIONS.remove(exploding_check)
        self.assertEqual(code, 2)
        self.assertIn("CANNOT RUN", output)

    def test_github_format(self):
        self.write("assets/sprites/player/Player Walk.png", PNG)
        self.write("src/core/player_state.gd", "class_name player_state\nextends Node\n")
        try:
            self.write("assets/sprites/player/100%,done.png", PNG)
        except OSError:
            self.skipTest("this system cannot create such a file name")
        code, output = self.cli("--format", "github")
        self.assertEqual(code, 1)
        lines = output.strip().split("\n")
        annotations = [line for line in lines if line.startswith("::")]
        self.assertEqual(len(annotations), 3)
        for line in annotations:
            self.assertRegex(line, r"^::(error|warning) file=[^,:]+,title=[A-Z]+[0-9]{3}::\S.*$")
        self.assertTrue(
            annotations[0].startswith("::error file=assets/sprites/player/100%25%2Cdone.png,title=NAME001::"),
            annotations[0],
        )
        self.assertTrue(
            annotations[1].startswith("::error file=assets/sprites/player/Player Walk.png,title=NAME001::"),
            annotations[1],
        )
        self.assertTrue(any(line.startswith("::warning file=src/core/player_state.gd,title=CLASS002::") for line in annotations))
        self.assertIn(" Fix: ", annotations[0])
        # nothing in the message may break the annotation syntax
        self.assertTrue(all("\n" not in line and "\r" not in line for line in annotations))
        self.assertFalse(any("100%," in line for line in annotations))  # "%" is escaped as %25
        self.assertTrue(lines[-2].startswith("Summary: 2 errors, 1 warning, "), lines[-2])
        self.assertTrue(lines[-1].startswith("RESULT: FAIL"), lines[-1])
        self.assertNotIn("    what:", output)

    def test_github_escaping(self):
        self.assertEqual(vp.github_escape("50% done\r\nnext"), "50%25 done%0D%0Anext")
        self.assertEqual(vp.github_escape("a:b,c", True), "a%3Ab%2Cc")

    def test_quiet_hides_warnings_and_notes_but_not_errors(self):
        self.write("src/core/player_state.gd", "class_name player_state\nextends Node\n")
        code, output = self.cli("--quiet")
        self.assertEqual(code, 0)
        self.assertEqual(len(output.strip().split("\n")), 2, output)  # summary + result only
        self.assertIn("1 warning", output)
        self.write("assets/sprites/player/Player Walk.png", PNG)
        code, output = self.cli("--quiet")
        self.assertEqual(code, 1)
        self.assertIn("ERROR [NAME001]", output)
        self.assertNotIn("WARNING", output)
        self.assertIn("WARNING [CLASS002]", self.cli("--quiet", "--strict")[1])

    def test_long_lists_are_capped_but_fully_counted(self):
        total = vp.MAX_SHOWN_PER_CHECK + 5
        for number in range(total):
            self.write("assets/sprites/player/Bad Name %02d.png" % number, PNG)
        code, output = self.cli()
        self.assertEqual(code, 1)
        self.assertEqual(output.count("ERROR [NAME001] assets/"), vp.MAX_SHOWN_PER_CHECK)
        self.assertIn("and 5 more", output)
        self.assertIn("Summary: %d errors" % total, output)

    def test_output_is_plain_ascii_even_for_exotic_file_names(self):
        try:
            self.write("assets/sprites/player/h\u00e9ro\u2764.png", PNG)
        except (OSError, UnicodeError):
            self.skipTest("this system cannot create such a file name")
        for args in ((), ("--format", "github")):
            code, output = self.cli(*args)
            self.assertEqual(code, 1)
            self.assertIn("NAME001", output)
            output.encode("ascii")  # raises if anything non-ASCII slipped through

    def test_every_finding_stays_on_its_own_lines(self):
        """Multi-line values and odd file names must not break the output format."""
        self.write("src/core/refs.gd", 'extends Node\nconst A := """first line\n/home/me/secret.png\tend"""\n')
        try:
            self.write("assets/sprites/player/two\nlines.png", PNG)
        except (OSError, ValueError):
            pass  # this system cannot create such a file name; the REF003 case below still counts
        code, output = self.cli()
        self.assertEqual(code, 1)
        self.assertIn("\\x0a/home/me/secret.png\\x09end", output)
        for block in output.strip().split("\n\n")[1:-1]:
            lines = block.split("\n")
            self.assertEqual(len(lines), 3, block)
            self.assertRegex(lines[0], r"^(ERROR|WARNING|INFO) \[[A-Z]+[0-9]{3}\] \S")
            self.assertTrue(lines[1].startswith("    what: ") and lines[2].startswith("    fix:  "), block)
        for line in self.cli("--format", "github")[1].strip().split("\n")[:-2]:
            self.assertTrue(line.startswith("::error file="), line)

    def test_cannot_run_is_an_annotation_in_github_format(self):
        self.write("tools/project_layout.json", "not json")
        code, output = self.cli("--format", "github")
        self.assertEqual(code, 2)
        self.assertTrue(output.startswith("::error title=validate_project::CANNOT RUN: "), output)

    def test_script_runs_as_a_program(self):
        result = subprocess.run(
            [sys.executable, SCRIPT, "--root", self.root], stdout=subprocess.PIPE, stderr=subprocess.PIPE
        )
        self.assertEqual(result.returncode, 0, result.stderr.decode("utf-8", "replace"))
        self.assertIn(b"RESULT: PASS", result.stdout)
        self.write("stuff/x.txt", "x\n")
        result = subprocess.run(
            [sys.executable, SCRIPT, "--root", self.root, "--format", "github"],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn(b"::error file=stuff,title=STRUCT001::", result.stdout)

    def test_default_root_is_the_folder_above_tools(self):
        target = os.path.join(self.root, "tools", "validate_project.py")
        shutil.copy(SCRIPT, target)
        elsewhere = tempfile.mkdtemp(prefix="validator_cwd_")
        self.addCleanup(shutil.rmtree, elsewhere, True)
        self.write("stuff/x.txt", "x\n")
        result = subprocess.run([sys.executable, target], cwd=elsewhere, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.assertEqual(result.returncode, 1)
        self.assertIn(b"ERROR [STRUCT001] stuff", result.stdout)


class SourceTests(unittest.TestCase):
    def test_validator_source_is_ascii_and_python38_compatible(self):
        import ast

        with open(SCRIPT, "r", encoding="utf-8") as handle:
            source = handle.read()
        source.encode("ascii")
        if sys.version_info >= (3, 8):
            ast.parse(source, feature_version=(3, 8))
        for banned in (".removeprefix(", ".removesuffix(", "match ", ":="):
            if banned == "match ":
                self.assertIsNone(re.search(r"^\s*match\s+\S+.*:\s*$", source, re.M))
            else:
                self.assertNotIn(banned, source)

    def test_every_registered_check_has_a_docstring_naming_its_ids(self):
        documented = set()
        for check in vp.CHECK_FUNCTIONS:
            self.assertTrue(check.__doc__, check.__name__)
            documented.update(re.findall(r"[A-Z]+[0-9]{3}", check.__doc__))
        self.assertEqual(documented, set(vp.CHECKS))


if __name__ == "__main__":
    unittest.main()
