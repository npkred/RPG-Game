"""Self-tests for tools/scaffold.py.

Run from the project folder:

    python3 -m unittest discover -s tools/tests -p "test_*.py"

Standard library only. Every test works in its own temporary folder; the real
project is never modified (only tools/project_layout.json is read).
"""

import copy
import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent.parent
SCRIPT = TOOLS_DIR / "scaffold.py"
REAL_LAYOUT = TOOLS_DIR / "project_layout.json"

if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import scaffold  # noqa: E402  (needs the sys.path line above)

DOC = "docs/PROJECT_STRUCTURE.md"
LAYOUT = "tools/project_layout.json"

LEAF_FOLDERS = [
    "addons",
    "assets/sprites/player",
    "assets/audio",
    "src",
    "raw_assets/sprites",
    "docs",
    "builds",
]
PARENT_FOLDERS = ["assets", "assets/sprites", "raw_assets"]
ALL_FOLDERS = sorted(LEAF_FOLDERS + PARENT_FOLDERS)
GDIGNORE_FOLDERS = ["raw_assets", "docs", "builds"]


def base_layout():
    """A small but complete layout: exempt, ignored, inherited and leaf folders."""
    return {
        "schema_version": 1,
        "_comment": ["test layout"],
        "naming": {
            "pattern": "^[a-z0-9][a-z0-9_]*$",
            "description": "lowercase snake_case",
            "max_path_length": 180,
        },
        "limits": {"warn_file_size_mb": 10, "max_file_size_mb": 50},
        "extension_groups": {
            "image": ["png", "svg"],
            "audio": ["wav", "ogg"],
            "script": ["gd"],
            "scene": ["tscn"],
        },
        "godot_sidecar_extensions": ["import", "uid"],
        "always_allowed_filenames": [".gitkeep", ".gdignore", "README.md"],
        "root_allowed_files": ["project.godot", "icon.svg"],
        "folders": [
            {"path": "addons", "purpose": "Plugins. Not ours.", "exempt": True},
            {"path": "assets", "purpose": "Media. No loose files.", "allow": []},
            {"path": "assets/sprites", "purpose": "Sprites.", "allow": ["image"]},
            {"path": "assets/sprites/player", "purpose": "The hero.", "examples": ["player_walk.png"]},
            {"path": "assets/audio", "purpose": "Sound.", "allow": ["audio"], "examples": ["theme.ogg"]},
            {"path": "src", "purpose": "Scenes and scripts.", "allow": ["script", "scene"]},
            {"path": "raw_assets", "purpose": "Working files.", "godot_ignored": True},
            {"path": "raw_assets/sprites", "purpose": "Sprite sources.", "examples": ["Player.aseprite"]},
            {"path": "docs", "purpose": "Documentation.", "godot_ignored": True},
            {"path": "builds", "purpose": "Exported builds.", "godot_ignored": True},
        ],
    }


def folder_entry(layout, path):
    for entry in layout["folders"]:
        if entry.get("path") == path:
            return entry
    raise KeyError(path)


class ProjectCase(unittest.TestCase):
    """Gives every test an empty temporary project folder."""

    def setUp(self):
        self._tmp = tempfile.mkdtemp(prefix="scaffold_test_")
        self.addCleanup(shutil.rmtree, self._tmp, True)
        self.root = Path(self._tmp) / "project"
        (self.root / "tools").mkdir(parents=True)

    def write_layout(self, layout=None, root=None):
        root = self.root if root is None else root
        layout = base_layout() if layout is None else layout
        text = layout if isinstance(layout, str) else json.dumps(layout, indent=2)
        (root / "tools").mkdir(parents=True, exist_ok=True)
        (root / "tools" / "project_layout.json").write_text(text, encoding="utf-8")

    def run_tool(self, *args, root=None):
        """Run scaffold.main() in-process. Returns (exit_code, stdout, stderr)."""
        out, err = io.StringIO(), io.StringIO()
        argv = ["--root", str(self.root if root is None else root)] + list(args)
        code = scaffold.main(argv, out=out, err=err)
        return code, out.getvalue(), err.getvalue()

    def snapshot(self, root=None):
        """Every folder (value None) and file (value bytes) below the root."""
        root = self.root if root is None else root
        result = {}
        for current, dirs, files in os.walk(str(root)):
            for name in dirs:
                result[(Path(current) / name).relative_to(root).as_posix()] = None
            for name in files:
                path = Path(current) / name
                result[path.relative_to(root).as_posix()] = path.read_bytes()
        return result

    def mtimes(self):
        result = {}
        for current, _dirs, files in os.walk(str(self.root)):
            for name in files:
                path = Path(current) / name
                result[path.relative_to(self.root).as_posix()] = path.stat().st_mtime_ns
        return result

    def path(self, rel):
        return self.root / rel

    def assert_ascii(self, text):
        self.assertTrue(all(ord(ch) < 128 for ch in text), "non-ASCII console output: %r" % text)


class FreshRunTests(ProjectCase):
    def setUp(self):
        super().setUp()
        self.write_layout()
        self.code, self.out, self.err = self.run_tool()

    def test_exit_code_and_summary(self):
        self.assertEqual(self.code, 0, self.out + self.err)
        self.assertEqual(self.err, "")
        self.assertIn("10 layout folders", self.out)
        self.assert_ascii(self.out)

    def test_every_layout_folder_exists(self):
        for rel in ALL_FOLDERS:
            self.assertTrue(self.path(rel).is_dir(), rel)

    def test_gitkeep_in_leaf_folders_only(self):
        for rel in LEAF_FOLDERS:
            self.assertTrue(self.path(rel + "/.gitkeep").is_file(), rel)
        for rel in PARENT_FOLDERS:
            self.assertFalse(self.path(rel + "/.gitkeep").exists(), rel)

    def test_gdignore_only_where_godot_ignored_is_set(self):
        for rel in ALL_FOLDERS:
            expected = rel in GDIGNORE_FOLDERS
            self.assertEqual(self.path(rel + "/.gdignore").is_file(), expected, rel)

    def test_marker_files_are_empty(self):
        for rel, content in self.snapshot().items():
            if rel.endswith("/.gitkeep") or rel.endswith("/.gdignore"):
                self.assertEqual(content, b"", rel)

    def test_nothing_unexpected_is_created(self):
        expected = set(ALL_FOLDERS) | {"tools", LAYOUT, DOC}
        expected |= {rel + "/.gitkeep" for rel in LEAF_FOLDERS}
        expected |= {rel + "/.gdignore" for rel in GDIGNORE_FOLDERS}
        self.assertEqual(set(self.snapshot()), expected)

    def test_doc_is_written_from_the_layout(self):
        expected = scaffold.render_doc(scaffold.load_layout(self.root)).encode("utf-8")
        self.assertEqual(self.path(DOC).read_bytes(), expected)

    def test_layout_file_is_not_modified(self):
        self.assertEqual(json.loads(self.path(LAYOUT).read_text(encoding="utf-8")), base_layout())


class IdempotencyTests(ProjectCase):
    def test_second_run_changes_nothing(self):
        self.write_layout()
        self.assertEqual(self.run_tool()[0], 0)
        before, before_times = self.snapshot(), self.mtimes()
        code, out, err = self.run_tool()
        self.assertEqual(code, 0, out + err)
        self.assertIn("nothing to do", out)
        self.assertNotIn("created", out)
        self.assertEqual(self.snapshot(), before)
        self.assertEqual(self.mtimes(), before_times)

    def test_third_run_after_repair_is_also_stable(self):
        self.write_layout()
        self.run_tool()
        reference = self.snapshot()
        shutil.rmtree(str(self.path("assets")))
        self.path("builds/.gdignore").unlink()
        self.path(DOC).unlink()
        code, out, _err = self.run_tool()
        self.assertEqual(code, 0, out)
        self.assertEqual(self.snapshot(), reference)
        self.assertEqual(self.run_tool("--check")[0], 0)


class CheckTests(ProjectCase):
    def setUp(self):
        super().setUp()
        self.write_layout()

    def scaffolded(self):
        code, out, err = self.run_tool()
        self.assertEqual(code, 0, out + err)

    def assert_check_fails(self, *fragments):
        before = self.snapshot()
        code, out, err = self.run_tool("--check")
        self.assertEqual(code, 1, out + err)
        for fragment in fragments:
            self.assertIn(fragment, out)
        self.assertIn("python3 tools/scaffold.py", out)
        self.assert_ascii(out + err)
        self.assertEqual(self.snapshot(), before, "--check must not change anything")
        return out

    def test_check_passes_after_a_run(self):
        self.scaffolded()
        before = self.snapshot()
        code, out, err = self.run_tool("--check")
        self.assertEqual((code, err), (0, ""), out)
        self.assertIn("OK", out)
        self.assertEqual(self.snapshot(), before)

    def test_check_on_an_empty_project_reports_and_creates_nothing(self):
        out = self.assert_check_fails("missing folder: assets/sprites/player/", "missing file: " + DOC)
        self.assertFalse(self.path("assets").exists())
        self.assertFalse(self.path("docs").exists())
        # Marker files of folders that do not exist yet are implied, not listed.
        self.assertNotIn(".gitkeep", out)

    def test_check_fails_after_deleting_a_folder(self):
        self.scaffolded()
        shutil.rmtree(str(self.path("assets/sprites")))
        out = self.assert_check_fails("missing folder: assets/sprites/", "missing folder: assets/sprites/player/")
        self.assertIn("2 problems", out)

    def test_check_fails_after_deleting_a_gitkeep(self):
        self.scaffolded()
        self.path("assets/sprites/player/.gitkeep").unlink()
        out = self.assert_check_fails("missing file: assets/sprites/player/.gitkeep")
        self.assertIn("1 problem ", out)

    def test_check_fails_after_deleting_a_gdignore(self):
        self.scaffolded()
        self.path("raw_assets/.gdignore").unlink()
        self.assert_check_fails("missing file: raw_assets/.gdignore")

    def test_check_fails_after_editing_the_doc(self):
        self.scaffolded()
        with open(str(self.path(DOC)), "a", encoding="utf-8", newline="\n") as handle:
            handle.write("my own note\n")
        self.assert_check_fails("out of date: " + DOC)

    def test_check_fails_after_deleting_the_doc(self):
        self.scaffolded()
        self.path(DOC).unlink()
        self.assert_check_fails("missing file: " + DOC)

    def test_check_fails_when_the_layout_gains_a_folder(self):
        self.scaffolded()
        layout = base_layout()
        layout["folders"].append({"path": "assets/sprites/enemies", "purpose": "Enemies."})
        self.write_layout(layout)
        self.assert_check_fails("missing folder: assets/sprites/enemies/", "out of date: " + DOC)

    def test_every_failure_is_repaired_by_a_plain_run(self):
        self.scaffolded()
        reference = self.snapshot()
        shutil.rmtree(str(self.path("assets/sprites")))
        self.path("addons/.gitkeep").unlink()
        self.path("docs/.gdignore").unlink()
        self.path(DOC).write_text("edited by hand\n", encoding="utf-8")
        self.assertEqual(self.run_tool("--check")[0], 1)
        code, out, _err = self.run_tool()
        self.assertEqual(code, 0, out)
        self.assertIn("created folder  assets/sprites/", out)
        self.assertIn("created file    addons/.gitkeep", out)
        self.assertIn("updated file    " + DOC, out)
        self.assertEqual(self.snapshot(), reference)
        self.assertEqual(self.run_tool("--check")[0], 0)

    def test_doc_saved_with_windows_line_endings_is_still_up_to_date(self):
        self.scaffolded()
        crlf = self.path(DOC).read_bytes().replace(b"\n", b"\r\n")
        self.path(DOC).write_bytes(crlf)
        self.assertEqual(self.run_tool("--check")[0], 0)
        self.assertEqual(self.run_tool()[0], 0)
        self.assertEqual(self.path(DOC).read_bytes(), crlf)

    def test_stray_gdignore_in_a_godot_visible_folder_is_reported(self):
        self.scaffolded()
        self.path("assets/sprites/.gdignore").write_bytes(b"")
        out = self.assert_check_fails("assets/sprites/.gdignore", "by hand")
        self.assertIn("stray file", out)
        code, out, _err = self.run_tool()
        self.assertEqual(code, 1, out)
        self.assertTrue(self.path("assets/sprites/.gdignore").is_file(), "scaffold must never delete")

    def test_gdignore_below_an_ignored_folder_is_harmless(self):
        self.scaffolded()
        self.path("raw_assets/sprites/.gdignore").write_bytes(b"")
        self.assertEqual(self.run_tool("--check")[0], 0)

    def test_check_does_not_need_marker_files_in_user_folders(self):
        self.scaffolded()
        self.path("assets/sprites/player/forest").mkdir()
        self.path("my_own_top_level_folder").mkdir()
        self.assertEqual(self.run_tool("--check")[0], 0)


class UserFilesTests(ProjectCase):
    USER_FILES = {
        "project.godot": b"; engine file\n",
        "notes at the top.txt": b"loose file\n",
        "assets/sprites/player/hero.png": b"\x89PNG fake",
        "assets/sprites/player/forest/Tree Big.PNG": b"badly named but mine",
        "assets/sprites/player/.gitkeep": b"keep me exactly like this\n",
        "raw_assets/.gdignore": b"# my comment\n",
        "src/main/main.gd": b"extends Node\n",
        "docs/design_notes.md": b"# Notes\r\nwith CRLF\r\n",
        "builds/windows/game.exe": b"MZ\x00\x01",
        "my_stuff/readme.txt": b"not in the layout\n",
        "tools/other_tool.py": b"print('hi')\n",
    }

    def setUp(self):
        super().setUp()
        self.write_layout()
        for rel, content in self.USER_FILES.items():
            target = self.path(rel)
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(content)

    def assert_user_files_intact(self):
        for rel, content in self.USER_FILES.items():
            self.assertTrue(self.path(rel).is_file(), rel)
            self.assertEqual(self.path(rel).read_bytes(), content, rel)

    def test_user_files_survive_runs_and_checks(self):
        times = {rel: self.path(rel).stat().st_mtime_ns for rel in self.USER_FILES}
        for args in ((), (), ("--check",)):
            code, out, err = self.run_tool(*args)
            self.assertEqual(code, 0, out + err)
            self.assert_user_files_intact()
        self.assertEqual({rel: self.path(rel).stat().st_mtime_ns for rel in self.USER_FILES}, times)
        self.assertTrue(self.path("src/.gitkeep").is_file())
        self.assertTrue(self.path("src/main").is_dir())

    def test_user_files_survive_a_repair_run(self):
        self.run_tool()
        shutil.rmtree(str(self.path("addons")))
        self.path(DOC).write_text("stale\n", encoding="utf-8")
        self.assertEqual(self.run_tool()[0], 0)
        self.assert_user_files_intact()

    def test_the_generated_doc_is_the_only_file_ever_overwritten(self):
        self.path(DOC).write_bytes(b"old generated text\n")
        before = self.snapshot()
        self.assertEqual(self.run_tool()[0], 0)
        after = self.snapshot()
        changed = [rel for rel in before if before[rel] != after.get(rel)]
        self.assertEqual(changed, [DOC])
        self.assertTrue(set(before) <= set(after), "nothing may be deleted")

    def test_a_file_in_the_way_of_a_folder_is_left_alone(self):
        shutil.rmtree(str(self.path("assets")))
        self.path("assets").write_bytes(b"I am a file called assets")
        for args in ((), ("--check",)):
            code, out, err = self.run_tool(*args)
            self.assertEqual(code, 1, out + err)
            self.assertIn('"assets" must be a folder', out)
            self.assertIn("by hand", out)
            self.assertEqual(self.path("assets").read_bytes(), b"I am a file called assets")
        # Everything that is not blocked was still created by the plain run.
        self.assertTrue(self.path("addons/.gitkeep").is_file())
        self.assertTrue(self.path(DOC).is_file())

    def test_a_folder_in_the_way_of_a_marker_file_is_left_alone(self):
        self.path("builds/.gitkeep").mkdir(parents=True)
        self.path("builds/.gitkeep/inner.txt").write_bytes(b"x")
        code, out, _err = self.run_tool()
        self.assertEqual(code, 1, out)
        self.assertIn("builds/.gitkeep", out)
        self.assertEqual(self.path("builds/.gitkeep/inner.txt").read_bytes(), b"x")

    def test_a_folder_in_the_way_of_the_doc_is_left_alone(self):
        self.path(DOC).mkdir(parents=True)
        code, out, _err = self.run_tool()
        self.assertEqual(code, 1, out)
        self.assertIn(DOC, out)
        self.assertTrue(self.path(DOC).is_dir())

    def test_a_file_that_appears_at_the_last_moment_is_not_overwritten(self):
        # The plan says "create src/.gitkeep"; someone creates it before we do.
        shutil.rmtree(str(self.path("src")))
        self.path("src").mkdir()
        layout = scaffold.load_layout(self.root)
        doc_bytes = scaffold.render_doc(layout).encode("utf-8")
        plan = scaffold.build_plan(self.root, layout, doc_bytes)
        self.assertIn("src/.gitkeep", plan.repair_files)
        self.path("src/.gitkeep").write_bytes(b"written in between")
        code = scaffold._run_apply(io.StringIO(), self.root, layout, plan, doc_bytes, None)
        self.assertEqual(code, 0)
        self.assertEqual(self.path("src/.gitkeep").read_bytes(), b"written in between")

    def test_a_folder_with_wrong_capital_letters_is_reported_not_duplicated(self):
        shutil.rmtree(str(self.path("src")))
        self.path("Src").mkdir()
        self.path("Src/keep.gd").write_bytes(b"extends Node\n")
        for args in ((), ("--check",)):
            code, out, err = self.run_tool(*args)
            self.assertEqual(code, 1, out + err)
            self.assertIn('"Src/" must be named "src/"', out)
            self.assertEqual(sorted(n for n in os.listdir(str(self.root)) if n.lower() == "src"), ["Src"])
            self.assertEqual(self.path("Src/keep.gd").read_bytes(), b"extends Node\n")


def _set(path, key, value):
    def mutate(layout):
        folder_entry(layout, path)[key] = value

    return mutate


def _rename(path, new_path):
    return _set(path, "path", new_path)


def _drop_top(key):
    def mutate(layout):
        del layout[key]

    return mutate


def _set_top(key, value):
    def mutate(layout):
        layout[key] = value

    return mutate


def _drop_folder(path):
    def mutate(layout):
        layout["folders"].remove(folder_entry(layout, path))

    return mutate


def _drop_key(path, key):
    def mutate(layout):
        del folder_entry(layout, path)[key]

    return mutate


def _append_folder(entry):
    def mutate(layout):
        layout["folders"].append(entry)

    return mutate


# name -> (change applied to base_layout(), text that must appear in the message)
INVALID_LAYOUTS = {
    "missing schema_version": (_drop_top("schema_version"), '"schema_version" is missing'),
    "missing naming": (_drop_top("naming"), '"naming" is missing'),
    "missing extension_groups": (_drop_top("extension_groups"), '"extension_groups" is missing'),
    "missing root_allowed_files": (_drop_top("root_allowed_files"), '"root_allowed_files" is missing'),
    "missing folders": (_drop_top("folders"), '"folders" is missing'),
    "unsupported schema_version": (_set_top("schema_version", 2), "schema_version"),
    "schema_version as text": (_set_top("schema_version", "1"), "schema_version"),
    "naming is not an object": (_set_top("naming", "snake_case"), '"naming" must be an object'),
    "naming without pattern": (_set_top("naming", {"description": "x"}), '"pattern" is missing'),
    "naming pattern is a broken regex": (_set_top("naming", {"pattern": "[a-z"}), "regular expression"),
    "bad max_path_length": (_set_top("naming", {"pattern": "^[a-z_]+$", "max_path_length": "long"}), "max_path_length"),
    "bad limits": (_set_top("limits", {"warn_file_size_mb": "big"}), "warn_file_size_mb"),
    "extension_groups is a list": (_set_top("extension_groups", ["png"]), '"extension_groups" must be an object'),
    "extension group is not a list": (_set_top("extension_groups", {"image": "png"}), "list of file extensions"),
    "extension written with a dot": (_set_top("extension_groups", {"image": [".png"]}), "without the dot"),
    "extension written in capitals": (_set_top("extension_groups", {"image": ["PNG"]}), "lowercase"),
    "root_allowed_files is text": (_set_top("root_allowed_files", "project.godot"), '"root_allowed_files" must be a list'),
    "always_allowed_filenames is text": (_set_top("always_allowed_filenames", ".gitkeep"), "always_allowed_filenames"),
    "folders is an object": (_set_top("folders", {"path": "assets"}), '"folders" must be a list'),
    "folders is empty": (_set_top("folders", []), '"folders" must be a list'),
    "folder entry is text": (_append_folder("assets/extra"), "entry 11 must be an object"),
    "folder without path": (_drop_key("src", "path"), '"path" is missing'),
    "folder path is a number": (_rename("src", 5), '"path" must be text'),
    "folder path is empty": (_rename("src", ""), '"path" must be text'),
    "folder without purpose": (_drop_key("src", "purpose"), '"purpose" is missing'),
    "folder with empty purpose": (_set("src", "purpose", "   "), '"purpose" must be a sentence'),
    "duplicate folder path": (
        _append_folder({"path": "assets/sprites", "purpose": "Again."}),
        'the folder "assets/sprites" is listed twice',
    ),
    "child whose parent is not listed": (
        _append_folder({"path": "assets/ui/hud", "purpose": "HUD art."}),
        'its parent folder "assets/ui" is not',
    ),
    "parent removed from under a child": (_drop_folder("assets/sprites"), 'parent folder "assets/sprites" is not'),
    "unknown extension group": (_set("src", "allow", ["script", "movies"]), 'unknown file-type group "movies"'),
    "allow is text": (_set("src", "allow", "script"), '"allow" must be a list'),
    "allow holds a number": (_set("src", "allow", [1]), '"allow" must be a list'),
    "absolute path": (_rename("src", "/src"), "absolute path"),
    "absolute Windows path": (_rename("src", "C:/game/src"), "absolute path"),
    "res:// path": (_rename("src", "res://src"), "absolute path"),
    "backslash path": (_rename("assets/sprites/player", "assets\\sprites\\player"), "backslash"),
    "Windows path with backslashes": (_rename("src", "C:\\game\\src"), "backslash"),
    "dot-dot path": (_rename("src", "../src"), 'contains ".."; every part of a folder path must be a real'),
    "dot-dot in the middle": (_rename("assets/audio", "assets/../audio"), 'contains ".."; every part'),
    "dot path": (_rename("src", "./src"), 'contains "."; every part'),
    "trailing slash": (_rename("src", "src/"), "trailing slash"),
    "double slash": (_rename("assets/audio", "assets//audio"), '"//"'),
    "space around the path": (_rename("src", " src"), "space at the start or the end"),
    "capital letters in a folder name": (_rename("src", "Src"), "naming rule"),
    "space in a folder name": (_rename("assets/audio", "assets/my audio"), "naming rule"),
    "hyphen in a folder name": (_rename("assets/audio", "assets/sound-effects"), "naming rule"),
    "dot in a folder name": (_rename("assets/audio", "assets/audio.old"), "naming rule"),
    "leading underscore in a folder name": (_rename("src", "_src"), "naming rule"),
    "non-ASCII folder name": (_rename("assets/audio", "assets/caf\u00e9"), "naming rule"),
    "Windows reserved folder name": (_rename("src", "con"), "Windows reserves"),
    "Windows reserved name deeper down": (_rename("assets/audio", "assets/aux"), "Windows reserves"),
    "misspelled key": (_set("src", "alow", ["script"]), 'unknown key "alow"'),
    "godot_ignored as text": (_set("docs", "godot_ignored", "true"), '"godot_ignored" must be true or false'),
    "exempt as a number": (_set("addons", "exempt", 1), '"exempt" must be true or false'),
    "godot_ignored switched off below an ignored folder": (
        _set("raw_assets/sprites", "godot_ignored", False),
        '"godot_ignored": false',
    ),
    "Godot-visible top-level folder without allow": (_drop_key("src", "allow"), 'has no "allow" list'),
    "no docs folder": (_drop_folder("docs"), 'must list a "docs" folder'),
    "examples is text": (_set("assets/audio", "examples", "theme.ogg"), '"examples" must be a list'),
    "example with a folder in it": (_set("assets/audio", "examples", ["music/theme.ogg"]), "plain file name"),
    "example that breaks the naming rule": (
        _set("assets/sprites/player", "examples", ["Hero Walk.png"]),
        'the example "Hero Walk.png"',
    ),
    "example of a type the folder rejects": (
        _set("assets/sprites/player", "examples", ["hero.gd"]),
        "does not accept",
    ),
    "example without an extension": (_set("assets/audio", "examples", ["theme"]), "needs a file extension"),
    "example in a folder that takes no loose files": (_set("assets", "examples", ["loose.png"]), "does not accept"),
}

# name -> (raw file text, text that must appear in the message)
INVALID_LAYOUT_TEXTS = {
    "empty file": ("", "not valid JSON"),
    "not JSON at all": ("folders: assets, src\n", "not valid JSON"),
    "trailing comma": ('{"schema_version": 1,}', "not valid JSON"),
    "truncated file": (json.dumps(base_layout())[:-20], "not valid JSON"),
    "top level is a list": ("[1, 2, 3]", "one JSON object"),
    "top level is text": ('"hello"', "one JSON object"),
    "key written twice": (
        json.dumps(base_layout()).replace('"purpose": "Sprites."', '"purpose": "Sprites.", "purpose": "Again."'),
        'the key "purpose" is written twice',
    ),
}


class InvalidLayoutTests(ProjectCase):
    def assert_rejected(self, expected_fragment, *args):
        before = self.snapshot()
        code, out, err = self.run_tool(*args)
        self.assertEqual(code, 2, "expected exit 2\nstdout: %s\nstderr: %s" % (out, err))
        self.assertEqual(out, "")
        self.assertIn(expected_fragment, err)
        self.assertIn(LAYOUT, err)
        self.assertIn("Nothing was changed", err)
        self.assert_ascii(err)
        self.assertEqual(self.snapshot(), before, "a broken layout must not change the disk")

    def test_base_layout_itself_is_valid(self):
        self.write_layout()
        self.assertEqual(self.run_tool("--check")[0], 1)
        self.assertEqual(self.run_tool()[0], 0)

    def test_every_broken_layout_exits_2_and_touches_nothing(self):
        for name, (mutate, fragment) in sorted(INVALID_LAYOUTS.items()):
            with self.subTest(case=name):
                layout = base_layout()
                mutate(layout)
                self.write_layout(layout)
                self.assert_rejected(fragment)
                self.assert_rejected(fragment, "--check")

    def test_every_unreadable_layout_exits_2_and_touches_nothing(self):
        for name, (text, fragment) in sorted(INVALID_LAYOUT_TEXTS.items()):
            with self.subTest(case=name):
                self.write_layout(text)
                self.assert_rejected(fragment)
                self.assert_rejected(fragment, "--check")

    def test_missing_layout_file(self):
        self.assert_rejected("does not exist")
        self.assert_rejected("does not exist", "--check")

    def test_layout_that_is_not_utf8(self):
        self.path(LAYOUT).write_bytes(b'{"purpose": "caf\xe9"}')
        self.assert_rejected("UTF-8")

    def test_missing_root_folder(self):
        missing = Path(self._tmp) / "no_such_project"
        code, out, err = self.run_tool(root=missing)
        self.assertEqual(code, 2)
        self.assertEqual(out, "")
        self.assertIn("does not exist", err)
        self.assertFalse(missing.exists())

    def test_all_problems_are_listed_at_once(self):
        layout = base_layout()
        _rename("src", "Src")(layout)
        _set("assets/audio", "allow", ["movies"])(layout)
        layout["folders"].append({"path": "assets/sprites", "purpose": "Again."})
        self.write_layout(layout)
        _code, _out, err = self.run_tool()
        self.assertIn("3 problems", err)
        for fragment in ("naming rule", '"movies"', "listed twice"):
            self.assertIn(fragment, err)

    def test_broken_layout_never_damages_an_existing_project(self):
        self.write_layout()
        self.assertEqual(self.run_tool()[0], 0)
        self.write_layout('{"schema_version": 1,')
        self.assert_rejected("not valid JSON")

    def test_unknown_command_line_option_exits_2(self):
        self.write_layout()
        stderr, sys.stderr = sys.stderr, io.StringIO()
        try:
            with self.assertRaises(SystemExit) as caught:
                scaffold.main(["--root", str(self.root), "--delete-everything"])
        finally:
            sys.stderr = stderr
        self.assertEqual(caught.exception.code, 2)
        self.assertEqual(set(self.snapshot()), {"tools", LAYOUT})


class TolerantLayoutTests(ProjectCase):
    def assert_accepted(self, layout):
        self.write_layout(layout)
        code, out, err = self.run_tool()
        self.assertEqual(code, 0, out + err)
        self.assertEqual(self.run_tool("--check")[0], 0)

    def test_folder_order_in_the_file_does_not_matter(self):
        layout = base_layout()
        layout["folders"].reverse()
        self.assert_accepted(layout)
        self.assertTrue(self.path("assets/sprites/player/.gitkeep").is_file())
        self.assertFalse(self.path("assets/sprites/.gitkeep").exists())

    def test_comment_keys_and_extra_top_level_keys_are_ignored(self):
        layout = base_layout()
        layout["never_walk_dirs"] = [".git"]
        layout["something_new"] = {"a": 1}
        folder_entry(layout, "src")["_comment"] = "scripts live here"
        self.assert_accepted(layout)

    def test_optional_top_level_keys_may_be_left_out(self):
        layout = base_layout()
        for key in ("limits", "godot_sidecar_extensions", "always_allowed_filenames", "_comment"):
            del layout[key]
        del layout["naming"]["description"]
        del layout["naming"]["max_path_length"]
        self.assert_accepted(layout)

    def test_layout_saved_with_a_byte_order_mark(self):
        self.path(LAYOUT).write_bytes(b"\xef\xbb\xbf" + json.dumps(base_layout()).encode("utf-8"))
        self.assertEqual(self.run_tool()[0], 0)

    def test_ignored_and_exempt_folders_need_no_allow_and_take_any_example(self):
        layout = base_layout()
        layout["folders"].append({"path": "addons/some_plugin", "purpose": "A plugin.", "examples": ["Plugin.CFG"]})
        self.assert_accepted(layout)

    def test_always_allowed_file_names_are_valid_examples(self):
        layout = base_layout()
        folder_entry(layout, "assets")["examples"] = ["README.md"]
        self.assert_accepted(layout)

    def test_non_ascii_purpose_is_written_to_the_doc_but_console_stays_ascii(self):
        layout = base_layout()
        folder_entry(layout, "src")["purpose"] = "Sc\u00e8nes et scripts."
        self.write_layout(json.dumps(layout, ensure_ascii=False))
        code, out, err = self.run_tool()
        self.assertEqual(code, 0, out + err)
        self.assert_ascii(out + err)
        self.assertIn("Sc\u00e8nes et scripts.", self.path(DOC).read_text(encoding="utf-8"))


class DocTests(ProjectCase):
    def setUp(self):
        super().setUp()
        self.write_layout()
        self.assertEqual(self.run_tool()[0], 0)
        self.doc_bytes = self.path(DOC).read_bytes()
        self.doc = self.doc_bytes.decode("utf-8")

    def tree_lines(self):
        lines = self.doc.split("\n")
        start = lines.index("```text")
        return lines[start + 1 : lines.index("```", start)]

    def table_row(self, folder):
        rows = [line for line in self.doc.split("\n") if line.startswith("| `%s/` |" % folder)]
        self.assertEqual(len(rows), 1, folder)
        return [cell.strip() for cell in rows[0].strip("|").split(" | ")]

    def test_byte_identical_across_runs_and_project_folders(self):
        other = Path(self._tmp) / "a_completely_different_name"
        self.write_layout(root=other)
        self.assertEqual(self.run_tool(root=other)[0], 0)
        self.assertEqual((other / DOC).read_bytes(), self.doc_bytes)
        self.path(DOC).unlink()
        self.assertEqual(self.run_tool()[0], 0)
        self.assertEqual(self.path(DOC).read_bytes(), self.doc_bytes)
        layout = scaffold.load_layout(self.root)
        self.assertEqual(scaffold.render_doc(layout), scaffold.render_doc(scaffold.load_layout(other)))

    def test_lf_newlines_one_trailing_newline_and_plain_ascii(self):
        self.assertNotIn(b"\r", self.doc_bytes)
        self.assertTrue(self.doc_bytes.endswith(b"\n"))
        self.assertFalse(self.doc_bytes.endswith(b"\n\n"))
        self.assertTrue(all(byte < 128 for byte in self.doc_bytes))
        self.assertFalse([line for line in self.doc.split("\n") if line != line.rstrip()])

    def test_marked_as_auto_generated_with_the_regenerate_command(self):
        head = "\n".join(self.doc.split("\n")[:12])
        self.assertIn("AUTO-GENERATED", head)
        self.assertIn("DO NOT EDIT", head)
        self.assertIn("python3 tools/scaffold.py", head)
        self.assertIn("tools/project_layout.json", head)

    def test_has_no_dates_times_or_machine_paths(self):
        self.assertNotIn(str(self.root), self.doc)
        self.assertNotIn(self.root.as_posix(), self.doc)
        self.assertNotIn(self._tmp, self.doc)
        self.assertNotRegex(self.doc, r"\b20\d\d-\d\d-\d\d\b")
        self.assertNotRegex(self.doc, r"\b\d\d:\d\d(:\d\d)?\b")

    def test_tree_lists_every_folder_with_ascii_connectors(self):
        tree = self.tree_lines()
        self.assertEqual(tree[0], "(project folder)")
        self.assertEqual(len(tree) - 1, len(ALL_FOLDERS))
        names = [line.split("-- ", 1)[1].split("/")[0] for line in tree[1:]]
        self.assertEqual(
            names,
            ["addons", "assets", "sprites", "player", "audio", "src", "raw_assets", "sprites", "docs", "builds"],
        )
        self.assertEqual(tree[1], "|-- addons/          Plugins.")
        self.assertEqual(tree[2], "|-- assets/          Media.")
        self.assertEqual(tree[3], "|   |-- sprites/     Sprites.")
        self.assertEqual(tree[4], "|   |   `-- player/  The hero.")
        self.assertEqual(tree[5], "|   `-- audio/       Sound.")
        self.assertEqual(tree[-1], "`-- builds/          Exported builds.")

    def test_one_section_and_one_table_row_per_folder(self):
        for top in ("addons", "assets", "src", "raw_assets", "docs", "builds"):
            self.assertIn("\n### %s/\n" % top, self.doc)
        self.assertNotIn("### assets/sprites/", self.doc)
        for folder in ALL_FOLDERS:
            self.table_row(folder)

    def test_allowed_types_are_resolved_and_spelled_out(self):
        self.assertEqual(self.table_row("assets/sprites")[2], "`.png .svg`")
        self.assertEqual(self.table_row("assets/sprites/player")[2], "`.png .svg`")  # inherited
        self.assertEqual(self.table_row("assets/audio")[2], "`.wav .ogg`")
        self.assertEqual(self.table_row("src")[2], "`.gd .tscn`")
        self.assertEqual(self.table_row("assets")[2], "no loose files (use the sub-folders)")
        self.assertEqual(self.table_row("addons")[2], "third-party plugin files")
        self.assertEqual(self.table_row("raw_assets")[2], "anything (Godot ignores this folder)")
        self.assertEqual(self.table_row("raw_assets/sprites")[2], "anything (Godot ignores this folder)")  # inherited
        self.assertEqual(self.table_row("docs")[2], "anything (Godot ignores this folder)")

    def test_purposes_and_examples_are_shown(self):
        row = self.table_row("assets/sprites/player")
        self.assertEqual(row[1], "The hero.")
        self.assertEqual(row[3], "`player_walk.png`")
        self.assertEqual(self.table_row("addons")[1], "Plugins. Not ours.")
        self.assertEqual(self.table_row("src")[3], "-")

    def test_naming_rule_has_good_and_bad_examples(self):
        self.assertIn("## Naming rule", self.doc)
        self.assertIn("**lowercase snake_case**", self.doc)
        self.assertIn("Good names: `player_walk.png`", self.doc)
        for bad in ("`Player_Walk.png`", "`player walk.png`", "`player-walk.png`", "`player_walk.PNG`"):
            self.assertIn("| %s |" % bad, self.doc)
        self.assertIn("`^[a-z0-9][a-z0-9_]*$`", self.doc)
        self.assertIn("under 180 characters", self.doc)

    def test_name_examples_always_agree_with_the_layout_pattern(self):
        layout = base_layout()
        layout["naming"]["pattern"] = "^[a-z0-9_-]+$"  # this project would allow hyphens
        self.write_layout(layout)
        self.assertEqual(self.run_tool()[0], 0)
        doc = self.path(DOC).read_text(encoding="utf-8")
        self.assertNotIn("| `player-walk.png` |", doc)
        self.assertNotIn("| `_player_walk.png` |", doc)
        self.assertIn("| `Player_Walk.png` |", doc)

    def test_root_allowlist_and_how_to_add_a_folder(self):
        self.assertIn("## Files allowed in the project folder itself", self.doc)
        self.assertIn("\n- `project.godot`\n- `icon.svg`\n", self.doc)
        self.assertIn("## How to add a new folder", self.doc)
        self.assertIn('{ "path": "assets/sprites/my_new_folder"', self.doc)
        self.assertIn('"examples": ["my_file.png"]', self.doc)
        self.assertIn("| `image` | `.png .svg` |", self.doc)
        self.assertIn("`.gitkeep`, `.gdignore`, `README.md`", self.doc)
        self.assertIn("`<file>.import`", self.doc)
        self.assertIn("`<file>.uid`", self.doc)

    def test_table_breaking_characters_in_a_purpose_are_escaped(self):
        layout = base_layout()
        folder_entry(layout, "src")["purpose"] = "Scenes | scripts   and <tags>.\nSecond line."
        self.write_layout(layout)
        self.assertEqual(self.run_tool()[0], 0)
        doc = self.path(DOC).read_text(encoding="utf-8")
        self.assertIn("| `src/` | Scenes \\| scripts and &lt;tags>. Second line. | `.gd .tscn` | - |", doc)

    def test_first_sentence(self):
        cases = {
            "Short sound effects (prefer .wav). One sub-folder per source.": "Short sound effects (prefer .wav).",
            "Shader code (.gdshader) and materials (.tres).": "Shader code (.gdshader) and materials (.tres).",
            "No full stop": "No full stop",
            "The hero: walk, jump.  Second   sentence.": "The hero: walk, jump.",
        }
        for text, expected in cases.items():
            self.assertEqual(scaffold.first_sentence(text), expected)


class RealLayoutTests(ProjectCase):
    """The layout committed in this repository must work with this tool."""

    def setUp(self):
        super().setUp()
        if not REAL_LAYOUT.is_file():
            self.skipTest("tools/project_layout.json not found next to scaffold.py")
        shutil.copyfile(str(REAL_LAYOUT), str(self.path(LAYOUT)))

    def test_real_layout_scaffolds_cleanly(self):
        code, out, err = self.run_tool()
        self.assertEqual(code, 0, out + err)
        self.assert_ascii(out)
        layout = scaffold.load_layout(self.root)
        self.assertGreater(len(layout.folders), 10)
        for folder in layout.folders:
            target = self.path(folder.path)
            self.assertTrue(target.is_dir(), folder.path)
            self.assertEqual((target / ".gitkeep").is_file(), folder.is_leaf, folder.path)
            self.assertEqual((target / ".gdignore").is_file(), bool(folder.own_godot_ignored), folder.path)
        before = self.snapshot()
        self.assertEqual(self.run_tool("--check")[0], 0)
        self.assertEqual(self.run_tool()[0], 0)
        self.assertEqual(self.snapshot(), before)

    def test_real_layout_doc_mentions_every_folder(self):
        self.assertEqual(self.run_tool()[0], 0)
        doc = self.path(DOC).read_text(encoding="utf-8")
        for folder in scaffold.load_layout(self.root).folders:
            self.assertIn("| `%s/` |" % folder.path, doc)

    def test_builds_placeholders_exist_for_the_gitignore_exceptions(self):
        self.assertEqual(self.run_tool()[0], 0)
        paths = [folder.path for folder in scaffold.load_layout(self.root).folders]
        if "builds" in paths:
            self.assertTrue(self.path("builds/.gdignore").is_file())
            inside = [path for path in paths if path == "builds" or path.startswith("builds/")]
            leaves = [path for path in inside if not any(other.startswith(path + "/") for other in inside)]
            self.assertTrue(leaves)
            for leaf in leaves:
                self.assertTrue(self.path(leaf + "/.gitkeep").is_file(), leaf)


class CommandLineTests(ProjectCase):
    """Runs the script the way a person, a git hook or CI runs it."""

    def cli(self, *args, cwd=None):
        env = dict(os.environ)
        env.pop("PYTHONIOENCODING", None)
        env.pop("PYTHONUTF8", None)
        result = subprocess.run(
            [sys.executable, str(SCRIPT)] + list(args),
            cwd=str(cwd or self._tmp),
            env=env,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        for stream in (result.stdout, result.stderr):
            self.assertTrue(all(byte < 128 for byte in stream), "non-ASCII console output: %r" % stream)
        return result.returncode, result.stdout.decode("ascii"), result.stderr.decode("ascii")

    def test_run_then_check(self):
        self.write_layout()
        code, out, err = self.cli("--check", "--root", str(self.root))
        self.assertEqual(code, 1, out + err)
        self.assertIn("missing folder: src/", out)
        code, out, err = self.cli("--root", str(self.root))
        self.assertEqual((code, err), (0, ""), out)
        code, out, err = self.cli("--root", str(self.root), "--check")
        self.assertEqual((code, err), (0, ""), out)

    def test_relative_root(self):
        self.write_layout()
        code, out, err = self.cli("--root", "project", cwd=self._tmp)
        self.assertEqual(code, 0, out + err)
        self.assertTrue(self.path("src/.gitkeep").is_file())

    def test_broken_layout_exits_2_with_ascii_message(self):
        layout = base_layout()
        _rename("assets/audio", "assets/caf\u00e9")(layout)
        self.write_layout(json.dumps(layout, ensure_ascii=False))
        code, out, err = self.cli("--root", str(self.root))
        self.assertEqual(code, 2, out + err)
        self.assertEqual(out, "")
        self.assertIn("naming rule", err)
        self.assertIn("caf\\xe9", err)

    def test_default_root_is_the_folder_that_contains_tools(self):
        self.write_layout()
        shutil.copyfile(str(SCRIPT), str(self.path("tools/scaffold.py")))
        elsewhere = Path(self._tmp) / "elsewhere"
        elsewhere.mkdir()
        result = subprocess.run(
            [sys.executable, str(self.path("tools/scaffold.py"))],
            cwd=str(elsewhere),
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertTrue(self.path("assets/sprites/player/.gitkeep").is_file())
        self.assertEqual(os.listdir(str(elsewhere)), [])


class LayoutModelTests(unittest.TestCase):
    def parse(self, layout=None):
        return scaffold.parse_layout(json.dumps(base_layout() if layout is None else layout))

    def test_inheritance_is_resolved(self):
        layout = self.parse()
        player = layout.by_path["assets/sprites/player"]
        self.assertEqual(player.allow, ["image"])
        self.assertEqual(layout.extensions_for(player), ["png", "svg"])
        self.assertEqual(layout.by_path["assets"].allow, [])
        self.assertTrue(layout.by_path["raw_assets/sprites"].godot_ignored)
        self.assertIsNone(layout.by_path["raw_assets/sprites"].own_godot_ignored)
        self.assertTrue(layout.by_path["addons"].exempt)
        self.assertFalse(layout.by_path["src"].exempt)

    def test_marker_files(self):
        layout = self.parse()
        self.assertEqual(layout.by_path["assets"].marker_files(), [])
        self.assertEqual(layout.by_path["src"].marker_files(), [".gitkeep"])
        self.assertEqual(layout.by_path["raw_assets"].marker_files(), [".gdignore"])
        self.assertEqual(layout.by_path["raw_assets/sprites"].marker_files(), [".gitkeep"])
        self.assertEqual(layout.by_path["builds"].marker_files(), [".gitkeep", ".gdignore"])

    def test_tree_order_puts_parents_before_children(self):
        shuffled = base_layout()
        shuffled["folders"].reverse()
        for layout in (self.parse(), self.parse(shuffled)):
            seen = set()
            for folder in layout.tree_order:
                if folder.parent is not None:
                    self.assertIn(folder.parent, seen)
                seen.add(folder.path)
            self.assertEqual(len(seen), len(ALL_FOLDERS))

    def test_parse_does_not_modify_its_input(self):
        layout = base_layout()
        reference = copy.deepcopy(layout)
        self.parse(layout)
        self.assertEqual(layout, reference)

    def test_layout_error_carries_every_problem(self):
        layout = base_layout()
        del layout["naming"]
        del layout["folders"]
        with self.assertRaises(scaffold.LayoutError) as caught:
            self.parse(layout)
        self.assertEqual(len(caught.exception.problems), 2)


if __name__ == "__main__":
    unittest.main()
