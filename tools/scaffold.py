#!/usr/bin/env python3
"""Create the project's folder structure from tools/project_layout.json.

Usage (run from the project folder):

    python3 tools/scaffold.py             create whatever is missing and refresh
                                          docs/PROJECT_STRUCTURE.md
    python3 tools/scaffold.py --check     change nothing; list what is missing
                                          or out of date
    python3 tools/scaffold.py --root DIR  work on the project in DIR

Folder policy (tools/project_layout.json is the single source of truth):

  * every folder listed in the layout exists;
  * a layout folder with no child layout folder (a "leaf") holds an empty
    .gitkeep, because git cannot store an empty folder;
  * a folder marked "godot_ignored": true holds an empty .gdignore, so Godot
    skips it completely (no import, not shown in the editor, not exported);
  * docs/PROJECT_STRUCTURE.md is generated from the layout.

This tool never deletes or renames anything, and the only file it ever
overwrites is docs/PROJECT_STRUCTURE.md, which it owns.

Exit codes:
    0  everything is in place
    1  something is missing, out of date or in the way
    2  tools/project_layout.json is missing or broken (nothing is touched)

Standard library only, Python 3.8+, plain ASCII console output.
"""

import argparse
import json
import os
import re
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional, Sequence, Tuple

LAYOUT_REL = "tools/project_layout.json"
DOC_DIR = "docs"
DOC_NAME = "PROJECT_STRUCTURE.md"
DOC_REL = DOC_DIR + "/" + DOC_NAME
GITKEEP = ".gitkeep"
GDIGNORE = ".gdignore"
BASE_COMMAND = "python3 tools/scaffold.py"
SUPPORTED_SCHEMA_VERSION = 1

EXIT_OK = 0
EXIT_PROBLEMS = 1
EXIT_BAD_LAYOUT = 2

REQUIRED_TOP_KEYS = ("schema_version", "naming", "extension_groups", "root_allowed_files", "folders")
FOLDER_KEYS = ("path", "purpose", "allow", "examples", "godot_ignored", "exempt")

# Names Windows refuses to create, whatever the letter case or extension.
WINDOWS_RESERVED_NAMES = frozenset(
    ["con", "prn", "aux", "nul"] + ["com%d" % n for n in range(10)] + ["lpt%d" % n for n in range(10)]
)

MARKER_REASONS = {
    GITKEEP: "an empty placeholder that makes git keep the folder",
    GDIGNORE: "tells Godot to skip this folder",
}


# ---------------------------------------------------------------------------
# Layout model
# ---------------------------------------------------------------------------


class LayoutError(Exception):
    """tools/project_layout.json is missing or broken."""

    def __init__(self, problems: Sequence[str]) -> None:
        super().__init__("; ".join(problems))
        self.problems = list(problems)


class _DuplicateKey(Exception):
    def __init__(self, key: str, where: str) -> None:
        super().__init__(key)
        self.key = key
        self.where = where


class Folder(object):
    """One entry of the layout's "folders" list, with inherited rules resolved."""

    def __init__(self, path: str, purpose: str) -> None:
        self.path = path
        self.name = path.rsplit("/", 1)[-1]
        self.parent = path.rsplit("/", 1)[0] if "/" in path else None  # type: Optional[str]
        self.purpose = purpose
        self.examples = []  # type: List[str]
        self.own_allow = None  # type: Optional[List[str]]
        self.own_godot_ignored = None  # type: Optional[bool]
        self.own_exempt = None  # type: Optional[bool]
        self.children = []  # type: List[str]
        # Resolved from the folder itself or its nearest layout ancestor:
        self.allow = None  # type: Optional[List[str]]
        self.godot_ignored = False
        self.exempt = False

    @property
    def is_leaf(self) -> bool:
        return not self.children

    def marker_files(self) -> List[str]:
        """Marker files the folder policy requires directly inside this folder."""
        names = []
        if self.is_leaf:
            names.append(GITKEEP)
        if self.own_godot_ignored:
            names.append(GDIGNORE)
        return names


class Layout(object):
    def __init__(self) -> None:
        self.name_re = re.compile("")  # type: Any
        self.name_pattern = ""
        self.naming_description = ""
        self.max_path_length = None  # type: Optional[float]
        self.warn_file_size_mb = None  # type: Optional[float]
        self.max_file_size_mb = None  # type: Optional[float]
        self.extension_groups = {}  # type: Dict[str, List[str]]
        self.sidecar_extensions = []  # type: List[str]
        self.always_allowed = []  # type: List[str]
        self.root_allowed_files = []  # type: List[str]
        self.folders = []  # type: List[Folder]  (order of the JSON file)
        self.by_path = {}  # type: Dict[str, Folder]
        self.top_level = []  # type: List[str]
        self.tree_order = []  # type: List[Folder]  (parents before children)

    def extensions_for(self, folder: Folder) -> List[str]:
        """Extensions (no dot) allowed directly in a Godot-visible folder."""
        result = []  # type: List[str]
        for group in folder.allow or []:
            for ext in self.extension_groups.get(group, []):
                if ext not in result:
                    result.append(ext)
        return result


def _is_int(value: Any) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def _is_number(value: Any) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def _is_str_list(value: Any) -> bool:
    return isinstance(value, list) and all(isinstance(item, str) and item.strip() for item in value)


def _reject_duplicate_keys(pairs: List[Tuple[str, Any]]) -> Dict[str, Any]:
    result = {}  # type: Dict[str, Any]
    for key, value in pairs:
        if key in result:
            where = ""
            for other_key, other_value in pairs:
                if other_key == "path" and isinstance(other_value, str):
                    where = ' in the entry for "%s"' % other_value
                    break
            raise _DuplicateKey(key, where)
        result[key] = value
    return result


def _path_problem(path: str, name_re: Any, naming_description: str) -> Optional[str]:
    """Return what is wrong with a folder path from the layout, or None."""
    if path != path.strip():
        return "has a space at the start or the end; remove it"
    if "\\" in path:
        return 'contains a backslash; write folder paths with forward slashes, like "assets/sprites"'
    if path.startswith("/") or re.match(r"^[A-Za-z]:", path) or "://" in path:
        return (
            "is an absolute path; folder paths must be relative to the project folder, "
            'like "assets/sprites"'
        )
    if path.endswith("/"):
        return 'ends with "/"; remove the trailing slash'
    for segment in path.split("/"):
        if segment == "":
            return 'contains "//" (an empty folder name); remove the extra slash'
        if segment in (".", ".."):
            return 'contains "%s"; every part of a folder path must be a real folder name' % segment
        if not name_re.fullmatch(segment):
            return 'has the folder name "%s", which breaks the naming rule: %s' % (
                segment,
                naming_description,
            )
        if segment.lower() in WINDOWS_RESERVED_NAMES:
            return (
                'has the folder name "%s", which Windows reserves for itself and cannot create; '
                "pick another name" % segment
            )
    return None


def parse_layout(text: str) -> Layout:
    """Turn the text of project_layout.json into a Layout, or raise LayoutError."""
    try:
        raw = json.loads(text, object_pairs_hook=_reject_duplicate_keys)
    except _DuplicateKey as dup:
        raise LayoutError(
            [
                'the key "%s" is written twice inside the same { } block%s; keep only one of them'
                % (dup.key, dup.where)
            ]
        )
    except ValueError as exc:
        detail = str(exc)
        if isinstance(exc, json.JSONDecodeError):
            detail = "line %d, column %d: %s" % (exc.lineno, exc.colno, exc.msg)
        raise LayoutError(
            [
                "the file is not valid JSON (%s). Common causes: a missing or extra comma, "
                "a missing quote or a missing bracket near that line" % detail
            ]
        )
    if not isinstance(raw, dict):
        raise LayoutError(["the file must contain one JSON object: { ... }"])

    problems = []  # type: List[str]
    layout = Layout()

    # ---- top-level keys ---------------------------------------------------
    for key in REQUIRED_TOP_KEYS:
        if key not in raw:
            problems.append('the required key "%s" is missing' % key)

    if "schema_version" in raw and not (
        _is_int(raw["schema_version"]) and raw["schema_version"] == SUPPORTED_SCHEMA_VERSION
    ):
        problems.append(
            '"schema_version" is %s, but this scaffold.py only understands version %d'
            % (json.dumps(raw["schema_version"]), SUPPORTED_SCHEMA_VERSION)
        )

    if "naming" in raw:
        naming = raw["naming"]
        if not isinstance(naming, dict):
            problems.append('"naming" must be an object: { "pattern": "...", ... }')
        elif not isinstance(naming.get("pattern"), str) or not naming["pattern"]:
            problems.append('the required key "naming" > "pattern" is missing (it must be a text value)')
        else:
            try:
                layout.name_re = re.compile(naming["pattern"])
                layout.name_pattern = naming["pattern"]
            except re.error as exc:
                problems.append('"naming" > "pattern" is not a valid regular expression (%s)' % exc)
            description = naming.get("description")
            if description is not None and not isinstance(description, str):
                problems.append('"naming" > "description" must be text')
            elif description:
                layout.naming_description = " ".join(description.split())
            else:
                layout.naming_description = "text that matches the pattern %s" % naming["pattern"]
            max_len = naming.get("max_path_length")
            if max_len is not None and not (_is_int(max_len) and max_len > 0):
                problems.append('"naming" > "max_path_length" must be a whole number above 0')
            else:
                layout.max_path_length = max_len

    if "limits" in raw:
        limits = raw["limits"]
        if not isinstance(limits, dict):
            problems.append('"limits" must be an object: { "warn_file_size_mb": 10, ... }')
        else:
            for key in ("warn_file_size_mb", "max_file_size_mb"):
                value = limits.get(key)
                if value is not None and not (_is_number(value) and value > 0):
                    problems.append('"limits" > "%s" must be a number above 0' % key)
                else:
                    setattr(layout, key, value)

    if "extension_groups" in raw:
        groups = raw["extension_groups"]
        if not isinstance(groups, dict) or not groups:
            problems.append('"extension_groups" must be an object like { "image": ["png", "svg"] }')
        else:
            for group, extensions in groups.items():
                if not _is_str_list(extensions) or not extensions:
                    problems.append(
                        '"extension_groups" > "%s" must be a list of file extensions, like ["png", "svg"]'
                        % group
                    )
                    continue
                bad = [e for e in extensions if not re.fullmatch(r"[a-z0-9][a-z0-9_]*", e)]
                if bad:
                    problems.append(
                        '"extension_groups" > "%s": write extensions in lowercase without the dot '
                        '(for example "png"); fix: %s' % (group, ", ".join(json.dumps(e) for e in bad))
                    )
                    continue
                layout.extension_groups[group] = list(extensions)

    for key, attr in (
        ("root_allowed_files", "root_allowed_files"),
        ("always_allowed_filenames", "always_allowed"),
        ("godot_sidecar_extensions", "sidecar_extensions"),
    ):
        if key not in raw:
            continue
        if not _is_str_list(raw[key]):
            problems.append('"%s" must be a list of text values, like ["a", "b"]' % key)
        else:
            setattr(layout, attr, list(raw[key]))

    if "folders" in raw and (not isinstance(raw["folders"], list) or not raw["folders"]):
        problems.append('"folders" must be a list with at least one folder entry')

    if problems:
        raise LayoutError(problems)

    # ---- each folder entry ------------------------------------------------
    first_seen = {}  # type: Dict[str, int]
    for index, entry in enumerate(raw["folders"]):
        number = index + 1
        label = '"folders" entry %d' % number
        if not isinstance(entry, dict):
            problems.append('%s must be an object: { "path": "...", "purpose": "..." }' % label)
            continue
        path = entry.get("path")
        if isinstance(path, str) and path:
            label = '%s ("%s")' % (label, path)

        unknown = [k for k in entry if k not in FOLDER_KEYS and not k.startswith("_")]
        if unknown:
            problems.append(
                "%s has an unknown key %s (a typo?). Known keys: %s. Keys that start with "
                '"_" are treated as comments'
                % (label, ", ".join(json.dumps(k) for k in unknown), ", ".join(FOLDER_KEYS))
            )

        if "path" not in entry:
            problems.append('%s: the required key "path" is missing' % label)
        elif not isinstance(path, str) or not path:
            problems.append('%s: "path" must be text, like "assets/sprites"' % label)
            path = None
        else:
            what = _path_problem(path, layout.name_re, layout.naming_description)
            if what:
                problems.append('%s: the path "%s" %s' % (label, path, what))
                path = None

        purpose = entry.get("purpose")
        if "purpose" not in entry:
            problems.append(
                '%s: the required key "purpose" is missing (one sentence saying what goes in the folder)'
                % label
            )
        elif not isinstance(purpose, str) or not purpose.strip():
            problems.append('%s: "purpose" must be a sentence saying what goes in the folder' % label)

        allow = entry.get("allow")
        if "allow" in entry:
            if not isinstance(allow, list) or not all(isinstance(g, str) for g in allow):
                problems.append(
                    '%s: "allow" must be a list of file-type groups, like ["image", "resource"]' % label
                )
                allow = None
            else:
                for group in allow:
                    if group not in layout.extension_groups:
                        problems.append(
                            '%s: "allow" names the unknown file-type group "%s". Known groups: %s'
                            % (label, group, ", ".join(layout.extension_groups))
                        )

        examples = entry.get("examples")
        if "examples" in entry:
            if not _is_str_list(examples):
                problems.append('%s: "examples" must be a list of file names, like ["hero.png"]' % label)
                examples = None
            else:
                for example in examples:
                    if "/" in example or "\\" in example:
                        problems.append(
                            '%s: the example "%s" must be a plain file name without a folder' % (label, example)
                        )

        for key in ("godot_ignored", "exempt"):
            if key in entry and not isinstance(entry[key], bool):
                problems.append('%s: "%s" must be true or false (without quotes)' % (label, key))

        if path is None:
            continue
        if path in first_seen:
            problems.append(
                'the folder "%s" is listed twice ("folders" entries %d and %d); remove one of them'
                % (path, first_seen[path], number)
            )
            continue
        first_seen[path] = number

        folder = Folder(path, " ".join(purpose.split()) if isinstance(purpose, str) else "")
        folder.examples = list(examples) if isinstance(examples, list) else []
        if isinstance(allow, list):
            folder.own_allow = []
            for group in allow:
                if group not in folder.own_allow:
                    folder.own_allow.append(group)
        if isinstance(entry.get("godot_ignored"), bool):
            folder.own_godot_ignored = entry["godot_ignored"]
        if isinstance(entry.get("exempt"), bool):
            folder.own_exempt = entry["exempt"]
        layout.folders.append(folder)
        layout.by_path[path] = folder

    for folder in layout.folders:
        if folder.parent is None:
            layout.top_level.append(folder.path)
        elif folder.parent in layout.by_path:
            layout.by_path[folder.parent].children.append(folder.path)
        else:
            problems.append(
                'the folder "%s" is listed, but its parent folder "%s" is not; add an entry for "%s" too'
                % (folder.path, folder.parent, folder.parent)
            )

    if problems:
        raise LayoutError(problems)

    # ---- inherited rules (parents are resolved before their children) -----
    pending = list(reversed(layout.top_level))
    while pending:
        folder = layout.by_path[pending.pop()]
        layout.tree_order.append(folder)
        pending.extend(reversed(folder.children))
        parent = layout.by_path[folder.parent] if folder.parent else None

        for key, own_attr in (("godot_ignored", "own_godot_ignored"), ("exempt", "own_exempt")):
            inherited = bool(parent and getattr(parent, key))
            own = getattr(folder, own_attr)
            if inherited and own is False:
                problems.append(
                    'the folder "%s" says "%s": false, but its parent "%s" has it switched on and '
                    'everything below inherits that; remove "%s" from "%s"'
                    % (folder.path, key, folder.parent, key, folder.path)
                )
            setattr(folder, key, inherited or bool(own))

        if folder.own_allow is not None:
            folder.allow = folder.own_allow
        elif parent is not None:
            folder.allow = parent.allow
        if folder.allow is None and parent is None and not (folder.godot_ignored or folder.exempt):
            problems.append(
                'the folder "%s" has no "allow" list and no parent folder to inherit one from; add '
                '"allow": [...] with the file-type groups it accepts (or "godot_ignored": true if '
                "Godot should skip the folder)" % folder.path
            )

    for folder in layout.tree_order:
        if folder.godot_ignored or folder.exempt or folder.allow is None:
            continue
        allowed = layout.extensions_for(folder)
        for example in folder.examples:
            if example in layout.always_allowed:
                continue
            stem, dot, ext = example.rpartition(".")
            if not dot or not stem:
                problems.append(
                    'the example "%s" for the folder "%s" needs a file extension, like "name.png"'
                    % (example, folder.path)
                )
            elif not layout.name_re.fullmatch(stem):
                problems.append(
                    'the example "%s" for the folder "%s" breaks the naming rule: %s'
                    % (example, folder.path, layout.naming_description)
                )
            elif ext not in allowed:
                problems.append(
                    'the example "%s" for the folder "%s" is a file type that folder does not accept '
                    "(it accepts: %s)"
                    % (example, folder.path, " ".join("." + e for e in allowed) or "no loose files")
                )

    if DOC_DIR not in layout.by_path:
        problems.append(
            'the layout must list a "%s" folder, because %s is generated there' % (DOC_DIR, DOC_REL)
        )

    if problems:
        raise LayoutError(problems)
    return layout


def load_layout(root: Path) -> Layout:
    """Read and validate <root>/tools/project_layout.json."""
    layout_file = root / "tools" / "project_layout.json"
    if not layout_file.is_file():
        raise LayoutError(
            [
                "the file does not exist. Run this command from the project folder (the one that "
                "holds project.godot), or pass the project folder with --root"
            ]
        )
    try:
        data = layout_file.read_bytes()
    except OSError as exc:
        raise LayoutError(["the file cannot be read (%s)" % (exc.strerror or exc)])
    try:
        # "utf-8-sig" also accepts the invisible BOM some Windows editors add.
        text = data.decode("utf-8-sig")
    except UnicodeDecodeError:
        raise LayoutError(["the file is not saved as UTF-8 text; re-save it with UTF-8 encoding"])
    return parse_layout(text)


# ---------------------------------------------------------------------------
# docs/PROJECT_STRUCTURE.md
# ---------------------------------------------------------------------------

_SENTENCE_BREAK = re.compile(r"(?<=[.!?])\s+(?=[A-Z0-9(\"'])")

GOOD_NAME_EXAMPLES = ("player_walk.png", "dungeon_01_entrance.tscn", "heart_container.png", "menu_select.wav")
BAD_NAME_EXAMPLES = (
    ("Player_Walk.png", "capital letters"),
    ("player walk.png", "a space"),
    ("player-walk.png", "a hyphen instead of an underscore"),
    ("player.walk.png", "an extra dot in the name"),
    ("_player_walk.png", "starts with an underscore"),
)
BAD_NAME_FIX = "player_walk.png"


def first_sentence(text: str) -> str:
    return _SENTENCE_BREAK.split(" ".join(text.split()), 1)[0]


def _cell(text: str) -> str:
    """Make free text safe inside a Markdown table cell / paragraph."""
    return " ".join(text.split()).replace("|", "\\|").replace("<", "&lt;")


def _code(text: str) -> str:
    return "`" + text.replace("`", "'") + "`"


def _number(value: Any) -> str:
    if isinstance(value, float) and value.is_integer():
        value = int(value)
    return str(value)


def _dotted(extensions: Sequence[str]) -> str:
    return " ".join("." + ext for ext in extensions)


def allowed_text(layout: Layout, folder: Folder) -> str:
    """Human wording for "which file types may sit directly in this folder"."""
    if folder.godot_ignored:
        return "anything (Godot ignores this folder)"
    if folder.exempt:
        return "third-party plugin files"
    extensions = layout.extensions_for(folder)
    if not extensions:
        if folder.children:
            return "no loose files (use the sub-folders)"
        return "no files"
    return _code(_dotted(extensions))


def _tree_block(layout: Layout) -> List[str]:
    rows = []  # type: List[Tuple[str, str]]
    stack = [(path, "", index == len(layout.top_level) - 1) for index, path in enumerate(layout.top_level)]
    stack.reverse()
    while stack:
        path, prefix, is_last = stack.pop()
        folder = layout.by_path[path]
        rows.append((prefix + ("`-- " if is_last else "|-- ") + folder.name + "/", first_sentence(folder.purpose)))
        child_prefix = prefix + ("    " if is_last else "|   ")
        children = [
            (child, child_prefix, index == len(folder.children) - 1)
            for index, child in enumerate(folder.children)
        ]
        stack.extend(reversed(children))
    width = max(len(label) for label, _ in rows) + 2
    lines = ["(project folder)"]
    for label, note in rows:
        lines.append((label.ljust(width) + note.replace("```", "'''")).rstrip())
    return lines


def _subtree(layout: Layout, top: Folder) -> List[Folder]:
    prefix = top.path + "/"
    return [f for f in layout.tree_order if f.path == top.path or f.path.startswith(prefix)]


def _topmost(layout: Layout, attr: str) -> List[str]:
    """Top-most layout folders that have the inherited flag `attr` set."""
    result = []
    for folder in layout.tree_order:
        parent = layout.by_path[folder.parent] if folder.parent else None
        if getattr(folder, attr) and not (parent and getattr(parent, attr)):
            result.append(folder.path)
    return result


def _example_entry(layout: Layout) -> str:
    """A ready-to-copy JSON line for the "how to add a folder" section."""
    new_name = "my_new_folder"
    purpose = "One short sentence saying what goes in this folder."
    if layout.name_re.fullmatch(new_name):
        for folder in layout.tree_order:
            extensions = layout.extensions_for(folder)
            path = folder.path + "/" + new_name
            if folder.godot_ignored or folder.exempt or not folder.children or not extensions:
                continue
            if path in layout.by_path:
                continue
            return '{ "path": "%s", "purpose": "%s", "examples": ["my_file.%s"] },' % (
                path,
                purpose,
                extensions[0],
            )
    group = next(iter(layout.extension_groups), "")
    return '{ "path": "parent_folder/new_folder", "purpose": "%s", "allow": ["%s"] },' % (purpose, group)


def render_doc(layout: Layout) -> str:
    """Build docs/PROJECT_STRUCTURE.md. Same layout in -> same text out."""
    out = []  # type: List[str]
    add = out.append
    ignored_tops = _topmost(layout, "godot_ignored")
    exempt_tops = _topmost(layout, "exempt")

    add("<!--")
    add("  AUTO-GENERATED FILE - DO NOT EDIT BY HAND.")
    add("  Generated by tools/scaffold.py from tools/project_layout.json.")
    add("  To change it: edit tools/project_layout.json, then run:  " + BASE_COMMAND)
    add("-->")
    add("")
    add("# Project structure")
    add("")
    add("> **AUTO-GENERATED - do not edit this file by hand.** Anything typed here is")
    add("> overwritten the next time the file is generated. To change this page, edit")
    add("> `%s` and then run `%s`." % (LAYOUT_REL, BASE_COMMAND))
    add("")
    add('This page is the map of the project. Every kind of game file has one "safe')
    add('spot": a folder made for it. Keeping files in their safe spots, named the way')
    add("this page describes, is what keeps the game importing, running and exporting")
    add("without surprises.")
    add("")
    add("## How to use this page")
    add("")
    add("1. **Find the folder.** Look through the folder tree below for the kind of")
    add("   file you have (for example: a sprite sheet for an enemy).")
    add("2. **Check the details.** Each top-level folder has its own section further")
    add("   down, with a table: what goes in each folder, which file types it accepts")
    add("   and example file names.")
    add('3. **Name the file correctly.** See "Naming rule" near the end of this page.')
    add("4. **Put the file in that folder.**")
    add("5. **Check your work.** Run `python3 tools/validate_project.py` from the")
    add("   project folder. It reports anything that is misnamed or in the wrong")
    add("   place, and says how to fix it.")
    add("")
    add("On Windows, if the command `python3` is not found, type `python` or `py -3`")
    add("instead (for example `py -3 tools/scaffold.py`).")
    add("")
    add("## Folder tree")
    add("")
    add("```text")
    out.extend(_tree_block(layout))
    add("```")
    add("")
    add("The project has %d folders in its layout." % len(layout.folders))
    add("")
    add("## Folder by folder")
    add("")
    add('"Allowed file types" lists what may sit directly in a folder. A folder that')
    add("does not set its own list accepts the same types as the folder above it.")
    add("")

    for top_path in layout.top_level:
        top = layout.by_path[top_path]
        add("### %s/" % top.path)
        add("")
        if top.godot_ignored:
            add("**Godot ignores this folder.** It holds a hidden `.gdignore` file, so nothing")
            add("in it is imported, shown in the Godot editor or exported with the game. Any")
            add("file type is fine here and the naming rule is not enforced.")
            add("")
        elif top.exempt:
            add("**The rules on this page are not enforced inside this folder.** Its files")
            add("come from other people and must keep the names they were shipped with.")
            add("")
        add("| Folder | What goes here | Allowed file types | Example file names |")
        add("|---|---|---|---|")
        for folder in _subtree(layout, top):
            examples = ", ".join(_code(e) for e in folder.examples) or "-"
            add(
                "| %s | %s | %s | %s |"
                % (_code(folder.path + "/"), _cell(folder.purpose), allowed_text(layout, folder), examples)
            )
        add("")

    add("## Rules that apply in every folder")
    add("")
    add('- **Names** follow the "Naming rule" below.')
    sidecars = []
    if "import" in layout.sidecar_extensions:
        sidecars.append("`<file>.import` next to every asset it imports")
    if "uid" in layout.sidecar_extensions:
        sidecars.append("`<file>.uid` next to every script and shader")
    for ext in layout.sidecar_extensions:
        if ext not in ("import", "uid"):
            sidecars.append("`<file>.%s`" % ext)
    if sidecars:
        add("- **Godot's helper files stay next to their file.** Godot creates")
        add("  %s." % " and ".join(sidecars))
        add("  They are allowed wherever their file is allowed. Commit them to git, and")
        add("  never move, rename or delete one on its own. To move or rename a file, do")
        add("  it inside the Godot editor so the helper file moves with it.")
    if layout.always_allowed:
        add("- **Allowed in every folder:** %s." % ", ".join(_code(n) for n in layout.always_allowed))
    add("- **`.gitkeep`** is an empty placeholder. Git cannot store an empty folder, so")
    add("  this file keeps the folder in the project. Leave it where it is, even after")
    add("  the folder has real files in it.")
    add("- **`.gdignore`** tells Godot to skip a folder completely. Never delete one,")
    add("  and never copy one into another folder: Godot would stop seeing every file")
    add("  in that folder.")
    add("- **Your own sub-folders are welcome.** You may create sub-folders inside any")
    add("  folder listed on this page. They follow the same rules as the listed folder")
    add("  they sit in.")
    if layout.warn_file_size_mb is not None and layout.max_file_size_mb is not None:
        add(
            "- **File size:** a file larger than %s MB produces a warning, and a file larger"
            % _number(layout.warn_file_size_mb)
        )
        add("  than %s MB is rejected." % _number(layout.max_file_size_mb))
    add("")

    add("## Naming rule")
    add("")
    add("Every file and folder name must be **%s**." % _cell(layout.naming_description))
    add("File extensions must be lowercase too (`.png`, not `.PNG`).")
    add("")
    add("Why so strict? Windows treats `Player.png` and `player.png` as the same file,")
    add("but an exported game does not. A name that works on your PC can fail in the")
    add("exported game. All-lowercase names remove that whole kind of problem.")
    add("")
    good = [n for n in GOOD_NAME_EXAMPLES if layout.name_re.fullmatch(n.rpartition(".")[0])]
    bad = [(n, why) for n, why in BAD_NAME_EXAMPLES if not layout.name_re.fullmatch(n.rpartition(".")[0])]
    fix = BAD_NAME_FIX if layout.name_re.fullmatch(BAD_NAME_FIX.rpartition(".")[0]) else ""
    if good:
        add("Good names: %s" % ", ".join(_code(n) for n in good))
        add("")
    add("| Bad name | What is wrong | Use instead |")
    add("|---|---|---|")
    for name, why in bad:
        add("| %s | %s | %s |" % (_code(name), why, _code(fix) if fix else "-"))
    add("| `player_walk.PNG` | capital letters in the file extension | `player_walk.png` |")
    add("")
    add("Folder names follow the same rule.")
    not_enforced = []
    if exempt_tops:
        not_enforced.append("third-party folders (%s)" % ", ".join(_code(p + "/") for p in exempt_tops))
    if ignored_tops:
        not_enforced.append("folders that Godot ignores (%s)" % ", ".join(_code(p + "/") for p in ignored_tops))
    if not_enforced:
        add("The naming rule is not enforced inside %s." % " or inside ".join(not_enforced))
    if layout.max_path_length is not None:
        add("")
        add(
            "Also keep the whole path (folders plus file name) under %s characters. Longer"
            % _number(layout.max_path_length)
        )
        add("paths produce a warning, because very long paths can fail on Windows.")
    add("")
    add("For the technically minded: a name, without its file extension, must match the")
    add("pattern %s." % _code(layout.name_pattern))
    add("")

    add("## Files allowed in the project folder itself")
    add("")
    add("Only these files may sit loose at the top of the project, next to")
    add("`project.godot`. Everything else belongs in one of the folders above.")
    add("")
    for name in layout.root_allowed_files:
        add("- %s" % _code(name))
    add("")
    add("Files whose name starts with a dot (such as `.gitignore`) are settings files")
    add("and are fine there too. Do not create new folders at the top of the project by")
    add("hand: add them to the layout as described next.")
    add("")

    add("## How to add a new folder")
    add("")
    add("You can always create your own sub-folder inside a listed folder. Add a folder")
    add("to the layout itself when it deserves its own description on this page, needs")
    add("its own list of allowed file types, or sits at the top of the project.")
    add("")
    add("1. Open `%s` in a text editor." % LAYOUT_REL)
    add('2. In the `"folders"` list, add a line for the new folder next to the related')
    add("   folders. For example:")
    add("")
    add("   ```json")
    add("   " + _example_entry(layout))
    add("   ```")
    add("")
    add("3. Run `%s`. It creates the folder and rewrites this page." % BASE_COMMAND)
    add("4. Commit the changes.")
    add("")
    add("What the parts of a folder entry mean:")
    add("")
    add("| Part | Required | Meaning |")
    add("|---|---|---|")
    entry_parts = (
        (
            "path",
            "yes",
            "Where the folder is, written with forward slashes. Names follow the naming rule, "
            "and the parent folder must be listed too.",
        ),
        (
            "purpose",
            "yes",
            "One or two plain sentences saying what goes in the folder. They appear on this page.",
        ),
        (
            "allow",
            "no",
            "The file-type groups the folder accepts (see the table below). Leave it out to accept "
            "the same types as the parent folder. An empty list `[]` means: no loose files, "
            "sub-folders only.",
        ),
        ("examples", "no", "Example file names shown on this page."),
        ("godot_ignored", "no", "Set to `true` to make Godot skip the folder and everything in it."),
        ("exempt", "no", "Set to `true` only for third-party files that must keep their own names."),
    )
    for part, required, meaning in entry_parts:
        add("| %s | %s | %s |" % (_code(part), required, meaning))
    add("")
    add("File-type groups that can be used in `allow`:")
    add("")
    add("| Group | File types |")
    add("|---|---|")
    for group, extensions in layout.extension_groups.items():
        add("| %s | %s |" % (_code(group), _code(_dotted(extensions))))
    add("")
    add("If the layout file has a mistake in it, `%s` changes nothing and" % BASE_COMMAND)
    add("says what to fix. To check that every folder is still in place without changing")
    add("anything, run `%s --check`." % BASE_COMMAND)
    return "\n".join(out) + "\n"


# ---------------------------------------------------------------------------
# Comparing the layout with what is on disk
# ---------------------------------------------------------------------------


class Plan(object):
    """What differs between the layout and the project folder."""

    def __init__(self) -> None:
        self.new_dirs = []  # type: List[str]  layout folders to create, parents first
        self.new_dir_files = []  # type: List[str]  marker files inside folders in new_dirs
        self.repair_files = []  # type: List[str]  marker files missing from existing folders
        self.doc_state = "ok"  # "ok" | "missing" | "stale" | "blocked"
        self.manual = []  # type: List[str]  problems only a person can fix

    @property
    def clean(self) -> bool:
        return not (self.new_dirs or self.repair_files or self.manual) and self.doc_state == "ok"


class _Listing(object):
    """Directory listings with the exact names stored on disk (case matters)."""

    def __init__(self) -> None:
        self._cache = {}  # type: Dict[str, List[str]]

    def find(self, directory: Path, name: str) -> Tuple[str, str]:
        """Return ("exact", name), ("case", name_on_disk) or ("missing", "")."""
        key = str(directory)
        if key not in self._cache:
            try:
                self._cache[key] = sorted(os.listdir(key))
            except OSError:
                self._cache[key] = []
        names = self._cache[key]
        if name in names:
            return "exact", name
        for other in names:
            if other.lower() == name.lower():
                return "case", other
        return "missing", ""


def _join(parent: Optional[str], name: str) -> str:
    return parent + "/" + name if parent else name


def build_plan(root: Path, layout: Layout, doc_bytes: bytes) -> Plan:
    """Compare the layout with the disk. Reads only; changes nothing."""
    plan = Plan()
    listing = _Listing()
    state = {}  # type: Dict[str, str]  folder path -> "ok" | "new" | "blocked"

    for folder in layout.tree_order:
        parent_state = state[folder.parent] if folder.parent else "ok"
        if parent_state == "blocked":
            state[folder.path] = "blocked"
            continue
        if parent_state == "new":
            state[folder.path] = "new"
            plan.new_dirs.append(folder.path)
            continue
        parent_dir = root / folder.parent if folder.parent else root
        found, actual = listing.find(parent_dir, folder.name)
        if found == "missing":
            state[folder.path] = "new"
            plan.new_dirs.append(folder.path)
        elif found == "case":
            state[folder.path] = "blocked"
            plan.manual.append(
                'wrong capital letters: the folder "%s/" must be named "%s/" exactly. Rename it by hand '
                "(letter case matters in the exported game)." % (_join(folder.parent, actual), folder.path)
            )
        elif not (root / folder.path).is_dir():
            state[folder.path] = "blocked"
            plan.manual.append(
                'in the way: "%s" must be a folder, but a file with that name exists. Move or rename '
                "that file by hand." % folder.path
            )
        else:
            state[folder.path] = "ok"

    for folder in layout.tree_order:
        folder_state = state[folder.path]
        if folder_state == "blocked":
            continue
        for marker in folder.marker_files():
            rel = folder.path + "/" + marker
            if folder_state == "new":
                plan.new_dir_files.append(rel)
                continue
            found, actual = listing.find(root / folder.path, marker)
            if found == "missing":
                plan.repair_files.append(rel)
            elif found == "case":
                plan.manual.append(
                    'wrong capital letters: the file "%s/%s" must be named "%s" exactly. Rename it by hand.'
                    % (folder.path, actual, marker)
                )
            elif not (root / rel).is_file():
                plan.manual.append(
                    'in the way: "%s" must be an empty file, but a folder with that name exists. Move or '
                    "rename that folder by hand." % rel
                )
        if folder_state == "ok" and not folder.godot_ignored:
            found, actual = listing.find(root / folder.path, GDIGNORE)
            if found != "missing":
                plan.manual.append(
                    'stray file: "%s/%s" makes Godot skip the whole "%s/" folder, so nothing in it would '
                    "load in the game. Delete that file by hand (or, if Godot really should ignore this "
                    'folder, add "godot_ignored": true to its entry in %s).'
                    % (folder.path, actual, folder.path, LAYOUT_REL)
                )

    docs_state = state[DOC_DIR]
    if docs_state == "blocked":
        plan.doc_state = "blocked"
    elif docs_state == "new":
        plan.doc_state = "missing"
    else:
        found, actual = listing.find(root / DOC_DIR, DOC_NAME)
        doc_file = root / DOC_DIR / DOC_NAME
        if found == "missing":
            plan.doc_state = "missing"
        elif found == "case":
            plan.doc_state = "blocked"
            plan.manual.append(
                'wrong capital letters: the file "%s/%s" must be named "%s" exactly. Rename it by hand.'
                % (DOC_DIR, actual, DOC_NAME)
            )
        elif not doc_file.is_file():
            plan.doc_state = "blocked"
            plan.manual.append(
                'in the way: "%s" must be a file, but a folder with that name exists. Move or rename '
                "that folder by hand." % DOC_REL
            )
        else:
            try:
                current = doc_file.read_bytes()
            except OSError as exc:
                plan.doc_state = "blocked"
                plan.manual.append('cannot read "%s" (%s).' % (DOC_REL, exc.strerror or exc))
            else:
                # A copy saved with Windows line endings still counts as up to date.
                if current.replace(b"\r\n", b"\n") != doc_bytes:
                    plan.doc_state = "stale"
    return plan


# ---------------------------------------------------------------------------
# Command line
# ---------------------------------------------------------------------------


def _say(stream: Any, text: str = "") -> None:
    """Print plain ASCII only: Windows consoles choke on anything else."""
    stream.write(text.encode("ascii", "backslashreplace").decode("ascii") + "\n")


def _plural(count: int, word: str) -> str:
    return "%d %s%s" % (count, word, "" if count == 1 else "s")


def _fix_command(root_arg: Optional[str]) -> str:
    if root_arg is None:
        return BASE_COMMAND
    shown = root_arg.replace("\\", "/")
    return '%s --root "%s"' % (BASE_COMMAND, shown)


def _report_layout_error(err: Any, error: LayoutError, root_arg: Optional[str]) -> int:
    _say(err, "scaffold: cannot continue, %s has %s:" % (LAYOUT_REL, _plural(len(error.problems), "problem")))
    _say(err)
    for problem in error.problems:
        _say(err, "  - %s." % problem.rstrip("."))
    _say(err)
    _say(err, "Nothing was changed. Fix %s, then run:  %s" % (LAYOUT_REL, _fix_command(root_arg)))
    return EXIT_BAD_LAYOUT


def _run_check(out: Any, layout: Layout, plan: Plan, root_arg: Optional[str]) -> int:
    if plan.clean:
        _say(
            out,
            "scaffold --check: OK. All %s, their %s / %s files and %s are in place and up to date."
            % (_plural(len(layout.folders), "layout folder"), GITKEEP, GDIGNORE, DOC_REL),
        )
        return EXIT_OK

    auto = []  # type: List[str]
    for path in plan.new_dirs:
        auto.append("missing folder: %s/" % path)
    for rel in plan.repair_files:
        auto.append("missing file: %s (%s)" % (rel, MARKER_REASONS[rel.rsplit("/", 1)[-1]]))
    if plan.doc_state == "missing":
        auto.append("missing file: %s (the generated folder guide)" % DOC_REL)
    elif plan.doc_state == "stale":
        auto.append(
            "out of date: %s no longer matches %s (the layout changed, or the file was edited by hand)"
            % (DOC_REL, LAYOUT_REL)
        )

    _say(out, "scaffold --check: %s found." % _plural(len(auto) + len(plan.manual), "problem"))
    _say(out)
    for line in auto:
        _say(out, "  - %s" % line)
    for line in plan.manual:
        _say(out, "  - %s" % line)
    _say(out)
    command = _fix_command(root_arg)
    if auto:
        _say(out, "How to fix: run this command from the project folder, then commit the result:")
        _say(out)
        _say(out, "    %s" % command)
        if plan.manual:
            _say(out)
            _say(out, "Lines that say \"by hand\" need you to do what they describe first.")
    else:
        _say(out, "How to fix: do what each line above describes, then check again with:")
        _say(out)
        _say(out, "    %s --check" % command)
    return EXIT_PROBLEMS


def _run_apply(out: Any, root: Path, layout: Layout, plan: Plan, doc_bytes: bytes, root_arg: Optional[str]) -> int:
    failures = []  # type: List[str]
    failed_dirs = []  # type: List[str]
    made_dirs = 0
    made_files = 0

    def under_failed(rel: str) -> bool:
        return any(rel == bad or rel.startswith(bad + "/") for bad in failed_dirs)

    for path in plan.new_dirs:
        if under_failed(path):
            continue
        try:
            os.makedirs(str(root / path), exist_ok=True)
        except OSError as exc:
            failed_dirs.append(path)
            failures.append('could not create the folder "%s/" (%s).' % (path, exc.strerror or exc))
            continue
        made_dirs += 1
        _say(out, "  created folder  %s/" % path)

    for rel, announce in [(r, False) for r in plan.new_dir_files] + [(r, True) for r in plan.repair_files]:
        if under_failed(rel):
            continue
        try:
            # "x" = create only; an existing file is never opened for writing.
            with open(str(root / rel), "x"):
                pass
        except FileExistsError:
            continue
        except OSError as exc:
            failures.append('could not create the file "%s" (%s).' % (rel, exc.strerror or exc))
            continue
        made_files += 1
        if announce:
            _say(out, "  created file    %s" % rel)

    doc_written = False
    if plan.doc_state in ("missing", "stale") and not under_failed(DOC_DIR):
        try:
            with open(str(root / DOC_DIR / DOC_NAME), "wb") as handle:
                handle.write(doc_bytes)
        except OSError as exc:
            failures.append('could not write "%s" (%s).' % (DOC_REL, exc.strerror or exc))
        else:
            doc_written = True
            verb = "created file" if plan.doc_state == "missing" else "updated file"
            _say(out, "  %s    %s" % (verb, DOC_REL))

    total = _plural(len(layout.folders), "layout folder")
    problems = plan.manual + failures
    if problems:
        _say(out)
        count = "1 thing needs" if len(problems) == 1 else "%d things need" % len(problems)
        _say(out, "scaffold: %s your attention:" % count)
        _say(out)
        for line in problems:
            _say(out, "  - %s" % line)
        _say(out)
        _say(out, "scaffold never deletes, renames or overwrites your files, so these are yours to fix.")
        _say(out, "Afterwards run:  %s" % _fix_command(root_arg))
        return EXIT_PROBLEMS

    if not (made_dirs or made_files or doc_written):
        _say(out, "scaffold: nothing to do. All %s and %s are already in place." % (total, DOC_REL))
        return EXIT_OK

    done = []
    if made_dirs:
        done.append("created %s" % _plural(made_dirs, "folder"))
    if made_files:
        done.append("created %s" % _plural(made_files, "placeholder file") + " (%s / %s)" % (GITKEEP, GDIGNORE))
    if doc_written:
        done.append("wrote %s" % DOC_REL)
    _say(out, "scaffold: done, %s. All %s are in place." % (", ".join(done), total))
    return EXIT_OK


def main(argv: Optional[Sequence[str]] = None, out: Any = None, err: Any = None) -> int:
    out = sys.stdout if out is None else out
    err = sys.stderr if err is None else err
    parser = argparse.ArgumentParser(
        prog="scaffold.py",
        description=(
            "Create the folders listed in tools/project_layout.json (with their .gitkeep / "
            ".gdignore files) and regenerate docs/PROJECT_STRUCTURE.md. Never deletes anything."
        ),
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="change nothing; exit with code 1 and list what is missing or out of date",
    )
    parser.add_argument(
        "--root",
        metavar="PATH",
        default=None,
        help="project folder to work on (default: the folder that contains tools/)",
    )
    args = parser.parse_args(argv)

    if args.root is None:
        root = Path(__file__).resolve().parent.parent
    else:
        root = Path(args.root).expanduser().resolve()
        if not root.is_dir():
            _say(err, 'scaffold: cannot continue, the project folder "%s" does not exist.' % root.as_posix())
            _say(err, "Nothing was changed. Check the path given after --root.")
            return EXIT_BAD_LAYOUT

    try:
        layout = load_layout(root)
    except LayoutError as error:
        return _report_layout_error(err, error, args.root)

    doc_bytes = render_doc(layout).encode("utf-8")
    plan = build_plan(root, layout, doc_bytes)
    if args.check:
        return _run_check(out, layout, plan, args.root)
    return _run_apply(out, root, layout, plan, doc_bytes, args.root)


if __name__ == "__main__":
    sys.exit(main())
