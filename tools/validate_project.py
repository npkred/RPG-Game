#!/usr/bin/env python3
"""Project health check: finds the mistakes that break a Godot project.

It checks folder structure, file names, file placement, broken files, broken
links between files and a few project-wide settings, and explains every
problem in plain words together with how to fix it.

Usage:
    python3 tools/validate_project.py [--root PATH] [--format text|github]
                                      [--strict] [--quiet]

Exit codes:
    0  no errors
    1  at least one error (or at least one warning when --strict is given)
    2  the check could not run (broken layout file, folder is not a project)

All rules about folders, names and allowed file types come from
tools/project_layout.json. Standard library only; works on Python 3.8+.

HOW TO ADD A CHECK
    1. Add its ID, severity and a one-line title to CHECKS.
    2. Write a function  check_something(project)  that yields the result of
       finding("ID", path, what, fix)  for every problem it sees. "project" is
       a Project object: the whole file tree is already listed in
       project.files / project.dirs, and project.text_of(file) returns the
       (cached) text of a file, so a check never walks the disk itself.
    3. Append the function to CHECK_FUNCTIONS.
    4. Add tests to tools/tests/test_validate_project.py.
"""

import argparse
import bisect
import collections
import json
import os
import re
import subprocess
import sys
import traceback

# ---------------------------------------------------------------------------
# Check catalogue (IDs are referenced by the docs: never rename them)
# ---------------------------------------------------------------------------

CHECKS = collections.OrderedDict(
    [
        ("STRUCT001", ("error", "Top-level folder that is not in the layout")),
        ("STRUCT002", ("error", "Loose file in the project root")),
        ("STRUCT003", ("error", "A layout folder is missing")),
        ("NAME001", ("error", "Name is not lowercase snake_case")),
        ("NAME002", ("error", "File extension contains capital letters")),
        ("NAME003", ("error", "Two paths differ only by letter case")),
        ("NAME004", ("error", "Name is illegal or reserved on Windows")),
        ("NAME005", ("warning", "Path is too long")),
        ("PLACE001", ("error", "File type not allowed in this folder")),
        ("FILE001", ("error", "Empty (zero-byte) file")),
        ("FILE002", ("error", "File content does not match its extension")),
        ("FILE003", ("error", "Git LFS pointer instead of the real file")),
        ("FILE004", ("warning", "Large file")),
        ("FILE005", ("error", "File is too large")),
        ("FILE006", ("error", "Godot text file is not clean UTF-8")),
        ("MERGE001", ("error", "Unresolved git merge-conflict markers")),
        ("REF001", ("error", "Referenced res:// path does not exist")),
        ("REF002", ("error", "Referenced res:// path has different letter case")),
        ("REF003", ("error", "Machine-specific absolute path")),
        ("UID001", ("error", "The same uid:// is declared by two files")),
        ("UID002", ("warning", "ext_resource uid and path disagree")),
        ("SIDE001", ("error", "Orphan .import / .uid sidecar file")),
        ("SIDE002", ("info", "File has no Godot sidecar (.import / .uid helper file) yet")),
        ("CLASS001", ("error", "The same class_name is declared twice")),
        ("CLASS002", ("warning", "class_name is not PascalCase")),
        ("PROJ001", ("error", "project.godot is missing or points at a missing file")),
        ("PROJ002", ("warning", "Godot version does not match .godot-version")),
        ("GIT001", ("error", "A file that must never be committed is tracked by git")),
    ]
)

SEVERITY_ORDER = ("error", "warning", "info")
CHECK_ORDER = dict((check_id, index) for index, check_id in enumerate(CHECKS))

# ---------------------------------------------------------------------------
# Engine facts (verified against the Godot 4.7 source code)
# ---------------------------------------------------------------------------

LAYOUT_FILE = "tools/project_layout.json"
PROJECT_FILE = "project.godot"
VERSION_FILE = ".godot-version"
IGNORE_MARKER = "validator:ignore"

# Text formats Godot itself reads; they must be clean UTF-8 (FILE006).
GODOT_TEXT_EXTS = frozenset(["gd", "tscn", "tres", "godot", "gdshader", "gdshaderinc", "import", "cfg"])
# Files whose res:// paths are checked (plus project.godot).
REF_EXTS = frozenset(["gd", "tscn", "tres", "gdshader", "gdshaderinc", "cfg"])
# Files Godot imports: the editor writes "<file>.import" next to each of them.
IMPORTED_EXTS = frozenset(
    "png jpg jpeg webp svg bmp tga wav ogg mp3 ttf ttc otf otc woff woff2 fnt font csv".split()
)
# Scripts and shaders: the editor writes "<file>.uid" next to each of them.
UID_FILE_EXTS = frozenset(["gd", "gdshader", "gdshaderinc"])
# Written by Godot when it imports a translation CSV; never committed.
GENERATED_EXTS = frozenset(["translation"])
# Files that are scanned for merge-conflict markers (whole repository).
MERGE_TEXT_EXTS = frozenset(
    "gd tscn tres godot gdshader gdshaderinc import uid cfg json csv po txt svg "
    "py sh bat cmd ps1 yml yaml toml xml ini".split()
)
MERGE_TEXT_NAMES = frozenset([".gitignore", ".gitattributes", ".editorconfig", ".gdlintrc"])
# Clutter left behind by operating systems and editors. Godot neither imports
# nor exports these, so they can never break the game and are not judged.
JUNK_FILENAMES = frozenset(["Thumbs.db", "ehthumbs.db", "desktop.ini", ".DS_Store"])
JUNK_EXTS = frozenset(["tmp", "temp", "bak", "swp", "swo", "orig", "rej", "log"])
# Top-level folders the engine creates and manages itself (Android build template).
ENGINE_MANAGED_TOP_DIRS = frozenset(["android"])
# Folders whose contents stay on this computer and are never committed,
# except for the placeholder files that keep the empty folder in git.
DEFAULT_LOCAL_ONLY_DIRS = ("builds",)
LOCAL_ONLY_KEEP_FILES = frozenset([".gitkeep", ".gdignore"])
DEFAULT_NEVER_WALK = (".git", ".godot", "__pycache__", ".venv", "venv", "node_modules")

WINDOWS_RESERVED = frozenset(
    ["con", "prn", "aux", "nul"] + ["com%d" % n for n in range(1, 10)] + ["lpt%d" % n for n in range(1, 10)]
)
WINDOWS_BAD_CHARS = '<>:"|?*\\'

MAX_SHOWN_PER_CHECK = 30
MAX_TEXT_BYTES = 32 * 1024 * 1024  # text files bigger than this are not parsed
HEAD_BYTES = 4096

GROUP_LABELS = {
    "image": "picture",
    "audio": "sound",
    "font": "font",
    "shader": "shader",
    "script": "script",
    "scene": "scene",
    "resource": "Godot resource",
    "data": "data",
}

RENAME_IN_GODOT = (
    "Do it inside the Godot editor (FileSystem dock > right-click > Rename) "
    "so that everything using it is updated too."
)
MOVE_IN_GODOT = "Drag it there inside the Godot editor's FileSystem dock so that links to it are updated."

UID_RE = re.compile(r"^uid://[a-z0-9]+$")
HEADER_UID_RE = re.compile(r'\A(?:\s*;[^\n]*\n)*\s*\[(?:gd_scene|gd_resource)\b[^\n]*?\buid="(uid://[a-z0-9]+)"')
IMPORT_UID_RE = re.compile(r'^uid="(uid://[a-z0-9]+)"', re.M)
TAG_ATTR_RE = re.compile(r'(\w+)\s*=\s*"((?:[^"\\]|\\.)*)"')
CLASS_NAME_RE = re.compile(r"^(?:@\w+(?:\([^)\n]*\))?[ \t]+)*class_name[ \t]+([^\W\d]\w*)", re.M)
PASCAL_CASE_RE = re.compile(r"^[A-Z][A-Za-z0-9]*$")
VERSION_RE = re.compile(r"^(\d+)\.(\d+)")
FEATURE_VERSION_RE = re.compile(r"^(\d+)\.(\d+)$")
CONFIG_SECTION_RE = re.compile(r"^\[([^\]]*)\]\s*$")
CONFIG_KEY_RE = re.compile(r"^\s*([^=\s\[;][^=]*?)\s*=")
CONTROL_CHAR_RE = re.compile(r"[\x00-\x1f\x7f]")
MERGE_MARKER_RE = re.compile(r"^(<{7}|>{7})(?: |$)")
# C:/x, C:\\x, /home/x, /Users/x, file://x - only at the start of a value or
# after a separator, and only when a name follows. So "res://...", node paths
# such as "/root/Main" and code like  "file://" + path  never match.
ABSOLUTE_PATH_RE = re.compile(
    r"file://+[^\s\"'/]"
    r"|(?:^|(?<=[\s\"'=(,;\[]))(?:[A-Za-z]:(?:/(?!/)|\\\\)|/home/|/Users/)[^\s\"'/\\]"
)

# Tokenizers: each one matches either a comment or a string literal, so a
# quote inside a comment and a comment sign inside a string are both handled.
GDSCRIPT_TOKEN_RE = re.compile(
    r"#[^\n]*"
    r'|"""((?:[^"\\]|\\.|"(?!""))*)"""'
    r"|'''((?:[^'\\]|\\.|'(?!''))*)'''"
    r'|"([^"\\]*(?:\\.[^"\\]*)*)"'
    r"|'([^'\\]*(?:\\.[^'\\]*)*)'",
    re.S,
)
GODOT_TEXT_TOKEN_RE = re.compile(r';[^\n]*|"([^"\\]*(?:\\.[^"\\]*)*)"', re.S)
SHADER_TOKEN_RE = re.compile(r'//[^\n]*|/\*.*?\*/|"([^"\\\n]*(?:\\.[^"\\\n]*)*)"', re.S)


# ---------------------------------------------------------------------------
# Small helpers
# ---------------------------------------------------------------------------


class Finding(object):
    """One problem: which check, which file, what is wrong and how to fix it."""

    __slots__ = ("check_id", "severity", "path", "what", "fix", "line")

    def __init__(self, check_id, path, what, fix, line=None, severity=None):
        self.check_id = check_id
        self.severity = severity or CHECKS[check_id][0]
        self.path = path
        self.what = what
        self.fix = fix
        self.line = line

    def sort_key(self):
        return (SEVERITY_ORDER.index(self.severity), CHECK_ORDER[self.check_id], self.path, self.line or 0)

    def __repr__(self):
        return "Finding(%s, %s, %r, line=%r)" % (self.check_id, self.severity, self.path, self.line)


def finding(check_id, path, what, fix, line=None, severity=None):
    """Create a Finding. The severity comes from CHECKS unless given."""
    return Finding(check_id, path, what, fix, line=line, severity=severity)


def join_or(items):
    """['a', 'b', 'c'] -> 'a, b or c'"""
    items = list(items)
    if not items:
        return ""
    if len(items) == 1:
        return items[0]
    return ", ".join(items[:-1]) + " or " + items[-1]


def plural(count, word):
    return "%d %s%s" % (count, word, "" if count == 1 else "s")


def parent_of(rel):
    return rel.rpartition("/")[0]


def split_ext(name):
    """'Hero.PNG' -> ('Hero', 'PNG'); 'LICENSE' -> ('LICENSE', ''); '.gitkeep' -> ('.gitkeep', '')"""
    stem, dot, ext = name.rpartition(".")
    if not dot or not stem:
        return name, ""
    return stem, ext


def suggest_snake_case(text):
    """Best-effort conversion of any name to lowercase snake_case."""
    text = re.sub(r"([a-z0-9])([A-Z])", r"\1_\2", text.strip())
    text = re.sub(r"([A-Z]+)([A-Z][a-z])", r"\1_\2", text)
    text = re.sub(r"[^a-z0-9]+", "_", text.lower())
    return text.strip("_")


def ascii_only(text):
    """One printable ASCII line: old Windows consoles choke on anything else, and
    odd file names or multi-line values must not break the output format."""
    text = CONTROL_CHAR_RE.sub(lambda match: "\\x%02x" % ord(match.group(0)), text)
    return text.encode("ascii", "backslashreplace").decode("ascii")


# ---------------------------------------------------------------------------
# Layout (tools/project_layout.json)
# ---------------------------------------------------------------------------


class LayoutError(Exception):
    """The layout JSON is missing, unreadable or malformed."""


FolderRules = collections.namedtuple("FolderRules", "layout_path allow allow_owner godot_ignored exempt")
NO_RULES = FolderRules(None, None, None, False, False)


class Layout(object):
    """Read-only view of tools/project_layout.json with inheritance resolved."""

    def __init__(self, data):
        if not isinstance(data, dict):
            raise LayoutError("the top level must be a JSON object")
        naming = self._get(data, "naming", dict)
        try:
            self.name_re = re.compile(self._get(naming, "pattern", str))
        except re.error as exc:
            raise LayoutError("naming.pattern is not a valid regular expression: %s" % exc)
        self.naming_description = str(naming.get("description", "lowercase snake_case"))
        self.max_path_length = self._number(naming.get("max_path_length", 180), "naming.max_path_length")
        limits = data.get("limits", {})
        if not isinstance(limits, dict):
            raise LayoutError('"limits" must be an object')
        self.warn_size_mb = self._number(limits.get("warn_file_size_mb", 10), "limits.warn_file_size_mb")
        self.max_size_mb = self._number(limits.get("max_file_size_mb", 50), "limits.max_file_size_mb")

        self.groups = collections.OrderedDict()
        self.ext_groups = {}
        for group, exts in self._get(data, "extension_groups", dict).items():
            if not isinstance(exts, list):
                raise LayoutError('extension_groups["%s"] must be a list' % group)
            clean = [str(ext).lower().lstrip(".") for ext in exts]
            self.groups[group] = clean
            for ext in clean:
                self.ext_groups.setdefault(ext, []).append(group)

        self.sidecar_exts = frozenset(self._strings(data, "godot_sidecar_extensions", ["import", "uid"]))
        self.always_allowed = frozenset(self._strings(data, "always_allowed_filenames", [".gitkeep", ".gdignore"]))
        self.never_walk = frozenset(self._strings(data, "never_walk_dirs", DEFAULT_NEVER_WALK))
        self.root_allowed = self._strings(data, "root_allowed_files", [PROJECT_FILE])
        self.local_only_dirs = frozenset(self._strings(data, "local_only_dirs", DEFAULT_LOCAL_ONLY_DIRS))

        self.folders = collections.OrderedDict()
        for entry in self._get(data, "folders", list):
            if not isinstance(entry, dict) or not isinstance(entry.get("path"), str):
                raise LayoutError('every entry of "folders" needs a "path" string')
            path = entry["path"].strip("/")
            if not path or "\\" in path or ".." in path.split("/"):
                raise LayoutError('bad folder path "%s"' % entry["path"])
            allow = entry.get("allow")
            if allow is not None:
                if not isinstance(allow, list):
                    raise LayoutError('"allow" of folder "%s" must be a list' % path)
                for group in allow:
                    if group not in self.groups:
                        raise LayoutError('folder "%s" allows unknown extension group "%s"' % (path, group))
            self.folders[path] = entry
        if not self.folders:
            raise LayoutError('"folders" is empty')

        self.top_level = sorted(set(path.split("/")[0] for path in self.folders))
        self._rules = {}
        for path in sorted(self.folders, key=lambda p: p.count("/")):
            entry = self.folders[path]
            parent = self._nearest(parent_of(path))
            allow, owner = parent.allow, parent.allow_owner
            if entry.get("allow") is not None:
                allow, owner = tuple(entry["allow"]), path
            self._rules[path] = FolderRules(
                path,
                allow,
                owner,
                bool(entry.get("godot_ignored")) or parent.godot_ignored,
                bool(entry.get("exempt")) or parent.exempt,
            )

    @staticmethod
    def _get(mapping, key, kind):
        value = mapping.get(key)
        if not isinstance(value, kind):
            raise LayoutError('"%s" is missing or has the wrong type' % key)
        return value

    @staticmethod
    def _number(value, label):
        if isinstance(value, bool) or not isinstance(value, (int, float)) or value <= 0:
            raise LayoutError("%s must be a positive number" % label)
        return value

    @staticmethod
    def _strings(mapping, key, default):
        value = mapping.get(key, list(default))
        if not isinstance(value, list) or not all(isinstance(item, str) for item in value):
            raise LayoutError('"%s" must be a list of strings' % key)
        return value

    @classmethod
    def load(cls, path):
        try:
            with open(path, "r", encoding="utf-8-sig") as handle:
                data = json.load(handle)
        except OSError as exc:
            raise LayoutError("cannot read it (%s)" % exc.strerror)
        except ValueError as exc:
            raise LayoutError("it is not valid JSON (%s)" % exc)
        return cls(data)

    def _nearest(self, rel_dir):
        while rel_dir:
            rules = self._rules.get(rel_dir)
            if rules is not None:
                return rules
            rel_dir = parent_of(rel_dir)
        return NO_RULES

    def rules_for(self, rel_dir):
        """Rules that apply inside a folder (inherited from the nearest layout folder)."""
        return self._nearest(rel_dir)

    def groups_of(self, ext):
        return self.ext_groups.get(ext.lower(), [])

    def describe_groups(self, groups):
        """('script', 'scene') -> 'script (.gd) and scene (.tscn)'"""
        parts = []
        for group in groups:
            exts = ", ".join("." + ext for ext in self.groups.get(group, []))
            parts.append("%s (%s)" % (GROUP_LABELS.get(group, group), exts))
        if len(parts) > 1:
            return ", ".join(parts[:-1]) + " and " + parts[-1]
        return "".join(parts)

    def homes_for(self, groups, inside=None):
        """Folders where files of these groups belong, most specific advice first.

        "inside" is the layout folder the misplaced file sits in: when that
        folder has sub-folders accepting the type, those are the answer
        (a picture loose in assets/ belongs in one of the assets/ sub-folders).
        """
        accepting, primary = [], []
        for path, entry in self.folders.items():
            allow = entry.get("allow") or []
            if any(group in allow for group in groups):
                accepting.append(path)
                if allow[0] in groups:
                    primary.append(path)
        if inside:
            below = [path for path in accepting if path.startswith(inside + "/")]
            if below:
                return below
        return primary or accepting

    def ignored_homes(self):
        """Top-level folders Godot ignores and where the user's own non-game files may live."""
        not_for_users = set(self.local_only_dirs) | set([LAYOUT_FILE.split("/")[0]])
        return [
            path
            for path, rules in self._rules.items()
            if "/" not in path and rules.godot_ignored and path not in not_for_users
        ]

    def destination_hint(self, ext, inside=None):
        """Sentence telling a non-programmer where a file of this type belongs."""
        groups = self.groups_of(ext)
        homes = self.homes_for(groups, inside) if groups else []
        if homes:
            label = GROUP_LABELS.get(groups[0], groups[0])
            return "Move it into the matching folder under %s - that is where %s files live. %s" % (
                join_or([home + "/" for home in homes]),
                label,
                MOVE_IN_GODOT,
            )
        ignored = self.ignored_homes()
        if ignored:
            return (
                "The game does not use this kind of file here. To keep it, move it into a folder that Godot "
                "ignores (%s); otherwise delete it." % join_or([home + "/" for home in ignored])
            )
        return "The game does not use this kind of file here: move it out of the game folders or delete it."


# ---------------------------------------------------------------------------
# Project model: one walk of the file tree, every text file read at most once
# ---------------------------------------------------------------------------


class DirInfo(object):
    __slots__ = ("rel", "name", "parent", "names", "subdirs", "rules", "hidden", "exempt", "unknown_top", "local_only")

    def __init__(self, rel, parent, names, rules):
        self.rel = rel
        self.name = rel.rpartition("/")[2]
        self.parent = parent
        self.names = frozenset(names)
        self.subdirs = []
        self.rules = rules
        #: Godot does not see this folder (dot-folder, .gdignore, layout says so)
        self.hidden = False
        #: third-party content: naming / placement / content rules do not apply
        self.exempt = False
        #: inside a top-level folder that is not in the layout (STRUCT001)
        self.unknown_top = False
        #: contents never leave this computer (exported builds)
        self.local_only = False


class FileInfo(object):
    __slots__ = ("rel", "name", "parent", "size", "ext", "base_name", "sidecar_ext", "readable")

    def __init__(self, rel, name, parent, size, sidecar_exts, readable=True):
        self.rel = rel
        self.name = name
        self.parent = parent
        self.size = size
        stem, ext = split_ext(name)
        #: lowercase extension without the dot ("" when there is none)
        self.ext = ext.lower()
        self.sidecar_ext = self.ext if self.ext in sidecar_exts else ""
        #: for "hero.png.import" this is "hero.png" (the file the sidecar belongs to)
        self.base_name = stem if self.sidecar_ext else name
        #: False for broken links and links that leave the project (never opened)
        self.readable = readable

    @property
    def godot_visible(self):
        """Godot sees and uses this file."""
        return not self.parent.hidden and not self.name.startswith(".")

    @property
    def project_owned(self):
        """Godot-visible and written for this project (not a third-party addon)."""
        return self.godot_visible and not self.parent.exempt


class TextData(object):
    """Decoded content of a text file."""

    __slots__ = ("text", "head", "valid", "bom", "bad_line", "_lines")

    def __init__(self, raw):
        #: first raw bytes, for file-type detection
        self.head = raw[:HEAD_BYTES]
        self.bom = raw.startswith(b"\xef\xbb\xbf")
        #: line of the first byte that is not valid UTF-8 (None when the file is fine)
        self.bad_line = None
        try:
            text = raw.decode("utf-8")
            self.valid = True
        except UnicodeDecodeError as exc:
            text = raw.decode("utf-8", "replace")
            self.valid = False
            self.bad_line = raw.count(b"\n", 0, exc.start) + 1
        if text.startswith("\ufeff"):
            text = text[1:]
        self.text = text.replace("\r\n", "\n")
        self._lines = None

    @property
    def lines(self):
        if self._lines is None:
            self._lines = self.text.split("\n")
        return self._lines

    def line(self, number):
        """Text of a 1-based line number ('' when out of range)."""
        if 1 <= number <= len(self.lines):
            return self.lines[number - 1]
        return ""


def tokenize(text, token_re):
    """Split source text into string literals and code.

    Returns (strings, code): strings is a list of (line, value) for every
    string literal; code is the text with comments removed and every string
    literal replaced by "" (line numbers are preserved).
    """
    strings, pieces = [], []
    pos, line = 0, 1
    for match in token_re.finditer(text):
        start = match.start()
        line += text.count("\n", pos, start)
        pieces.append(text[pos:start])
        value = None
        for group in match.groups():
            if group is not None:
                value = group
                break
        newlines = match.group(0).count("\n")
        if value is not None:
            strings.append((line, value))
            pieces.append('""')
        pieces.append("\n" * newlines)
        line += newlines
        pos = match.end()
    pieces.append(text[pos:])
    return strings, "".join(pieces)


class ConfigEntry(object):
    __slots__ = ("section", "key", "line", "strings")

    def __init__(self, section, key, line):
        self.section = section
        self.key = key
        self.line = line
        self.strings = []


def parse_godot_config(text):
    """Parse a Godot ConfigFile (project.godot, *.cfg) into ConfigEntry objects.

    Only what the checks need: section, key, line and the string literals of
    the value (values may span several lines).
    """
    strings, code = tokenize(text, GODOT_TEXT_TOKEN_RE)
    entries, starts = [], []
    section, depth = "", 0
    for number, line in enumerate(code.split("\n"), 1):
        rest = line
        if depth == 0:
            stripped = line.strip()
            if not stripped:
                continue
            match = CONFIG_SECTION_RE.match(stripped)
            if match:
                section = match.group(1).strip()
                continue
            match = CONFIG_KEY_RE.match(line)
            if match:
                entries.append(ConfigEntry(section, match.group(1), number))
                starts.append(number)
                rest = line[match.end() :]
        depth += sum(rest.count(char) for char in "{[(") - sum(rest.count(char) for char in "}])")
        depth = max(depth, 0)
    for line, value in strings:
        index = bisect.bisect_right(starts, line) - 1
        if index >= 0:
            entries[index].strings.append((line, value))
    return entries


class Project(object):
    """Everything the checks need to know about the project on disk."""

    def __init__(self, root, layout):
        self.root = root
        self.layout = layout
        self.dirs = collections.OrderedDict()
        self.files = collections.OrderedDict()
        #: folders that exist but were not looked into (links, caches, engine-managed)
        self.unwalked = set()
        self._text_cache = {}
        self._head_cache = {}
        self._token_cache = {}
        self._uids = None
        self._settings = None
        self._walk()
        everything = [rel for rel in self.dirs if rel] + list(self.files)
        self.sorted_paths = sorted(everything)
        self.sorted_lower = sorted((rel.lower(), rel) for rel in everything)
        self.by_lower = collections.defaultdict(list)
        for rel in everything:
            self.by_lower[rel.lower()].append(rel)
        self.by_name = collections.defaultdict(list)
        for info in self.files.values():
            self.by_name[info.name.lower()].append(info.rel)

    # -- walking -----------------------------------------------------------

    def _walk(self):
        layout = self.layout
        real_root = os.path.realpath(self.root)
        stack = [("", None)]
        while stack:
            rel, parent = stack.pop()
            path = os.path.join(self.root, *rel.split("/")) if rel else self.root
            try:
                with os.scandir(path) as iterator:
                    entries = sorted(iterator, key=lambda entry: entry.name)
            except OSError:
                entries = []
            info = DirInfo(rel, parent, [entry.name for entry in entries], layout.rules_for(rel))
            if parent is not None:
                top_level = parent.parent is None
                info.hidden = (
                    parent.hidden
                    or info.name.startswith(".")
                    or info.rules.godot_ignored
                    or ".gdignore" in info.names
                    or PROJECT_FILE in info.names  # a nested project: Godot skips the folder
                )
                info.exempt = parent.exempt or info.rules.exempt
                info.unknown_top = parent.unknown_top or (
                    top_level and not info.name.startswith(".") and info.name not in layout.top_level
                )
                info.local_only = parent.local_only or rel in layout.local_only_dirs
                parent.subdirs.append(info.name)
            self.dirs[rel] = info
            for entry in entries:
                child = entry.name if not rel else rel + "/" + entry.name
                try:
                    is_link = entry.is_symlink()
                    if entry.is_dir(follow_symlinks=False):
                        if (
                            info.local_only
                            or entry.name in layout.never_walk
                            or (not rel and entry.name in ENGINE_MANAGED_TOP_DIRS)
                        ):
                            self.unwalked.add(child)
                        else:
                            stack.append((child, info))
                        continue
                    if is_link and entry.is_dir():
                        self.unwalked.add(child)  # linked folders are never followed
                        continue
                    if info.local_only:
                        continue  # exported builds: nothing in there is ever committed or checked
                    readable, size = True, 0
                    if is_link:
                        target = os.path.realpath(entry.path)
                        inside = target == real_root or target.startswith(real_root + os.sep)
                        readable = inside and os.path.isfile(target)
                    if readable:
                        size = entry.stat().st_size
                except OSError:
                    readable, size = False, 0
                self.files[child] = FileInfo(child, entry.name, info, size, layout.sidecar_exts, readable)

    # -- lookups (always against real directory listings, so letter case counts) --

    def has_dir(self, rel):
        return rel in self.dirs or rel in self.unwalked

    def is_unverifiable(self, rel):
        """True when the path leads into a folder that was not looked into."""
        parts = rel.split("/")
        for count in range(1, len(parts) + 1):
            prefix = "/".join(parts[:count])
            if prefix in self.unwalked:
                return True
            info = self.dirs.get(prefix)
            if info is not None and info.local_only:
                return True
        return False

    def has_prefix(self, prefix):
        index = bisect.bisect_left(self.sorted_paths, prefix)
        return index < len(self.sorted_paths) and self.sorted_paths[index].startswith(prefix)

    def prefix_ignoring_case(self, prefix):
        """A real path starting with prefix when letter case is ignored, else None."""
        low = prefix.lower()
        index = bisect.bisect_left(self.sorted_lower, (low, ""))
        if index < len(self.sorted_lower) and self.sorted_lower[index][0].startswith(low):
            return self.sorted_lower[index][1]
        return None

    def other_case(self, rel):
        """Real paths equal to rel except for letter case."""
        return [path for path in self.by_lower.get(rel.lower(), []) if path != rel]

    def lookup(self, rel, wants_dir=False):
        """Classify a project-relative path: ('ok'|'skip'|'case'|'missing', real_path)."""
        if not rel:
            return "ok", rel
        if rel.split("/")[0] == ".godot" or self.is_unverifiable(rel):
            return "skip", rel
        last = rel.rpartition("/")[2]
        has_ext = "." in last.strip(".")
        if wants_dir:
            if rel in self.dirs:
                return "ok", rel
        else:
            if rel in self.files or rel in self.dirs:
                return "ok", rel
            if not has_ext and self.has_prefix(rel):
                return "ok", rel
            if last.endswith(".translation") and last.count(".") >= 2:
                # Made by Godot from "<name>.csv" on import; never committed.
                if parent_of(rel) in self.dirs and last.rsplit(".", 2)[0] + ".csv" in self.dirs[parent_of(rel)].names:
                    return "ok", rel
        others = [path for path in self.other_case(rel) if not wants_dir or path in self.dirs]
        if others:
            return "case", others[0]
        if not wants_dir and not has_ext:
            real = self.prefix_ignoring_case(rel)
            if real:
                return "case", real[: len(rel)]
        return "missing", rel

    # -- file contents -----------------------------------------------------

    def abs_path(self, rel):
        return os.path.join(self.root, *rel.split("/"))

    def text_of(self, info):
        """TextData of a file (cached: every file is read at most once), or None."""
        if info.rel not in self._text_cache:
            data = None
            if info.readable and info.size <= MAX_TEXT_BYTES:
                try:
                    with open(self.abs_path(info.rel), "rb") as handle:
                        data = TextData(handle.read())
                except OSError:
                    data = None
            self._text_cache[info.rel] = data
        return self._text_cache[info.rel]

    def head_of(self, info):
        """First bytes of a binary file (cached)."""
        if info.rel not in self._head_cache:
            head = b""
            if info.readable:
                try:
                    with open(self.abs_path(info.rel), "rb") as handle:
                        head = handle.read(HEAD_BYTES)
                except OSError:
                    head = b""
            self._head_cache[info.rel] = head
        return self._head_cache[info.rel]

    def tokens_of(self, info):
        """(strings, code) of a script, shader, scene, resource or config file."""
        if info.rel not in self._token_cache:
            data = self.text_of(info)
            if data is None:
                result = ([], "")
            elif info.ext == "gd":
                result = tokenize(data.text, GDSCRIPT_TOKEN_RE)
            elif info.ext in ("gdshader", "gdshaderinc"):
                result = tokenize(data.text, SHADER_TOKEN_RE)
            else:
                result = tokenize(data.text, GODOT_TEXT_TOKEN_RE)
            self._token_cache[info.rel] = result
        return self._token_cache[info.rel]

    # -- derived facts -----------------------------------------------------

    @property
    def uids(self):
        """uid text -> {source file: file that declares the uid}.

        A uid is declared by the header of a .tscn/.tres (for itself), by
        "<x>.import" (for <x>) and by "<x>.uid" (for <x>). References such as
        ext_resource lines are not declarations.
        """
        if self._uids is None:
            uids = collections.defaultdict(dict)
            for info in self.files.values():
                if not info.godot_visible:
                    continue
                uid, source = None, info.rel
                if info.ext in ("tscn", "tres"):
                    data = self.text_of(info)
                    match = HEADER_UID_RE.match(data.text) if data else None
                    uid = match.group(1) if match else None
                elif info.sidecar_ext == "import":
                    data = self.text_of(info)
                    if data:
                        match = IMPORT_UID_RE.search(data.text.split("\n[deps]", 1)[0])
                        uid = match.group(1) if match else None
                    source = info.rel[: -len(".import")]
                elif info.sidecar_ext == "uid":
                    data = self.text_of(info)
                    first = data.line(1).strip() if data else ""
                    uid = first if UID_RE.match(first) else None
                    source = info.rel[: -len(".uid")]
                if uid:
                    uids[uid].setdefault(source, info.rel)
            self._uids = uids
        return self._uids

    def uid_targets(self, uid):
        """Existing files that declare this uid."""
        return sorted(source for source in self.uids.get(uid, {}) if source in self.files)

    @property
    def settings(self):
        """ConfigEntry list of project.godot ([] when missing or unreadable)."""
        if self._settings is None:
            info = self.files.get(PROJECT_FILE)
            data = self.text_of(info) if info else None
            self._settings = parse_godot_config(data.text) if data else []
        return self._settings


def is_text_file(info):
    """Files that are read as text (whole file, once) rather than sniffed."""
    return (
        info.ext in GODOT_TEXT_EXTS
        or info.ext in MERGE_TEXT_EXTS
        or info.name in MERGE_TEXT_NAMES
        or bool(info.sidecar_ext)
    )


def is_junk(info):
    """Operating-system clutter, editor backups and temporary files."""
    return (
        info.name in JUNK_FILENAMES
        or info.ext in JUNK_EXTS
        or info.name.endswith("~")
        or info.name.startswith("~$")
    )


def is_helper_file(project, info):
    """Files that are never judged on their own: dot-files, always-allowed
    helper files, clutter, engine-generated files and Godot sidecars."""
    return (
        info.name.startswith(".")
        or info.name in project.layout.always_allowed
        or is_junk(info)
        or info.ext in GENERATED_EXTS
        or bool(info.sidecar_ext)
    )


def normalize_rel(path):
    """'a//b/./c/../d' -> 'a/b/d'. Returns None when the path climbs out of the project."""
    parts = []
    for part in path.split("/"):
        if part in ("", "."):
            continue
        if part == "..":
            if not parts:
                return None
            parts.pop()
        else:
            parts.append(part)
    return "/".join(parts)


def res_to_rel(res_path):
    """'res://a/b.png::sub' -> ('a/b.png', wants_dir). (None, False) when it leaves the project."""
    body = res_path[len("res://") :]
    body = body.split("::", 1)[0]
    return normalize_rel(body), (body.endswith("/") or body == "")


# ---------------------------------------------------------------------------
# Checks: structure
# ---------------------------------------------------------------------------


def check_structure(project):
    """STRUCT001, STRUCT002, STRUCT003"""
    layout = project.layout
    root = project.dirs[""]
    top_list = join_or([name + "/" for name in layout.top_level])
    for name in sorted(root.subdirs):
        if project.dirs[name].unknown_top:
            yield finding(
                "STRUCT001",
                name,
                'The top-level folder "%s" is not part of the project\'s folder plan.' % name,
                'Move what is inside it into the existing folders (%s) and delete "%s". If the project really '
                "needs a new top-level folder, add it to %s and run: python3 tools/scaffold.py"
                % (top_list, name, LAYOUT_FILE),
            )
    for info in project.files.values():
        if info.parent is not root or info.name in layout.root_allowed:
            continue
        if is_helper_file(project, info):
            continue  # dot-files, clutter, Godot sidecars (those follow their source file)
        fix = layout.destination_hint(info.ext)
        ignored = layout.ignored_homes()
        if layout.groups_of(info.ext) and ignored:
            fix += " (If the game does not need this file, keep it in %s instead.)" % join_or(
                [home + "/" for home in ignored]
            )
        yield finding(
            "STRUCT002",
            info.rel,
            '"%s" is loose in the top folder of the project. Only these files may sit there: %s.'
            % (info.name, ", ".join(layout.root_allowed)),
            fix,
        )
    missing = [path for path in layout.folders if not project.has_dir(path)]
    missing_set = set(missing)
    for path in missing:
        if parent_of(path) in missing_set:
            continue
        below = sum(1 for other in missing if other.startswith(path + "/"))
        what = 'The folder "%s" is missing' % path
        if below:
            what += " (and so are %s inside it)" % plural(below, "folder")
        other = project.other_case(path)
        if other:
            what += '. A folder named "%s" exists: folder names must match exactly, including capital letters' % other[0]
        yield finding(
            "STRUCT003",
            path,
            what + ".",
            "Run: python3 tools/scaffold.py   (it re-creates every missing folder and deletes nothing; "
            "on Windows use: py -3 tools/scaffold.py)",
        )


# ---------------------------------------------------------------------------
# Checks: names
# ---------------------------------------------------------------------------


def check_names(project):
    """NAME001, NAME002 (only where Godot looks, never in third-party folders)"""
    layout = project.layout
    rule = layout.naming_description

    def fixed_name(stem, ext):
        new_stem = suggest_snake_case(stem)
        if not new_stem or not layout.name_re.match(new_stem):
            return None
        return new_stem + ("." + ext.lower() if ext else "")

    def rename_hint(new_name, siblings):
        if new_name is None:
            return "Rename it so that it follows the rule. " + RENAME_IN_GODOT
        hint = 'Rename it to "%s". %s' % (new_name, RENAME_IN_GODOT)
        if new_name in siblings:
            hint += ' (A "%s" already exists in this folder, so pick a different name.)' % new_name
        return hint

    for info in project.dirs.values():
        if not info.rel or info.hidden or info.exempt or info.unknown_top or info.rel in layout.folders:
            continue
        if not layout.name_re.match(info.name):
            yield finding(
                "NAME001",
                info.rel,
                'The folder name "%s" breaks the naming rule: %s.' % (info.name, rule),
                rename_hint(fixed_name(info.name, ""), info.parent.names),
            )

    for info in project.files.values():
        if not info.project_owned or info.parent.unknown_top or not info.parent.rel:
            continue
        if is_helper_file(project, info):
            continue
        stem, ext = split_ext(info.name)
        if not layout.name_re.match(stem):
            yield finding(
                "NAME001",
                info.rel,
                'The file name "%s" breaks the naming rule: %s.' % (info.name, rule),
                rename_hint(fixed_name(stem, ext), info.parent.names),
            )
        elif ext != ext.lower():
            yield finding(
                "NAME002",
                info.rel,
                'The file extension ".%s" contains capital letters. That works on Windows but breaks on '
                "other systems and in the exported game." % ext,
                rename_hint(stem + "." + ext.lower(), info.parent.names),
            )


def check_case_collisions(project):
    """NAME003 (whole repository)"""
    for low in sorted(project.by_lower):
        paths = sorted(project.by_lower[low])
        if len(paths) < 2 or len(project.by_lower.get(parent_of(low), [])) > 1:
            continue  # report only the top-most pair, not everything below it
        yield finding(
            "NAME003",
            paths[0],
            "These names differ only by capital / small letters: %s. Windows and macOS cannot keep both."
            % " and ".join('"%s"' % path for path in paths),
            "Keep one of them and rename or delete the other.",
        )


def windows_name_problem(name):
    """Why Windows refuses this file / folder name, or None."""
    for char in name:
        if char in WINDOWS_BAD_CHARS or ord(char) < 32:
            shown = char if ord(char) >= 32 else "(control character)"
            return "contains the character %s, which Windows does not allow in names" % shown
    if name != name.rstrip(". "):
        return "ends with a dot or a space, which Windows does not allow"
    device = name.split(".", 1)[0].strip().lower()
    if device in WINDOWS_RESERVED:
        return 'uses "%s", a name Windows reserves for itself' % device
    return None


def check_windows_names(project):
    """NAME004 (whole repository)"""
    for rel in project.sorted_paths:
        name = rel.rpartition("/")[2]
        problem = windows_name_problem(name)
        if problem:
            yield finding(
                "NAME004",
                rel,
                'The name "%s" %s. The project could not be downloaded or opened on Windows.' % (name, problem),
                "Rename it using only small letters, digits and underscores.",
            )


def check_path_length(project):
    """NAME005 (whole repository)"""
    limit = project.layout.max_path_length
    for info in project.files.values():
        if len(info.rel) > limit:
            yield finding(
                "NAME005",
                info.rel,
                "This path is %d characters long (limit: %d). Very long paths fail on Windows."
                % (len(info.rel), limit),
                "Shorten the file name or the names of the folders above it.",
            )


# ---------------------------------------------------------------------------
# Checks: placement
# ---------------------------------------------------------------------------


def check_placement(project):
    """PLACE001"""
    layout = project.layout
    for info in project.files.values():
        rules = info.parent.rules
        if not info.project_owned or rules.allow is None:
            continue
        if is_helper_file(project, info):
            continue
        groups = layout.groups_of(info.ext)
        if any(group in rules.allow for group in groups):
            continue
        if groups:
            kind = "a %s file (.%s)" % (GROUP_LABELS.get(groups[0], groups[0]), info.ext)
        elif info.ext:
            kind = 'a ".%s" file' % info.ext
        else:
            kind = "a file without an extension"
        folder = info.parent.rel
        if rules.allow:
            accepts = "the folder %s only accepts: %s" % (folder, layout.describe_groups(rules.allow))
        else:
            accepts = "no files may sit loose in %s (it only holds sub-folders)" % folder
        yield finding(
            "PLACE001",
            info.rel,
            '"%s" is %s, but %s.' % (info.name, kind, accepts),
            layout.destination_hint(info.ext, inside=rules.allow_owner),
        )


# ---------------------------------------------------------------------------
# Checks: file contents
# ---------------------------------------------------------------------------


def needs_content(project, info):
    """True for files Godot loads: media, scripts, scenes, resources, data, project file, sidecars."""
    if info.name.startswith(".") or info.name in project.layout.always_allowed or is_junk(info):
        return False
    return bool(project.layout.groups_of(info.ext)) or bool(info.sidecar_ext) or info.rel == PROJECT_FILE


def check_empty_files(project):
    """FILE001"""
    for info in project.files.values():
        if info.project_owned and info.readable and info.size == 0 and needs_content(project, info):
            if info.sidecar_ext:
                fix = "Delete it. Godot writes a fresh one the next time the project is opened."
            else:
                fix = "Replace it with the real file (the save, copy or download probably failed), or delete it."
            yield finding("FILE001", info.rel, "The file is empty (0 bytes), so Godot cannot load it.", fix)


SIGNATURES = (
    ("png", "a PNG picture", lambda head: head.startswith(b"\x89PNG\r\n\x1a\n")),
    ("jpeg", "a JPEG picture", lambda head: head.startswith(b"\xff\xd8\xff")),
    ("webp", "a WebP picture", lambda head: head[:4] == b"RIFF" and head[8:12] == b"WEBP"),
    ("wav", "a WAV sound", lambda head: head[:4] == b"RIFF" and head[8:12] == b"WAVE"),
    ("ogg", "an Ogg sound", lambda head: head.startswith(b"OggS")),
    ("mp3", "an MP3 sound", lambda head: head.startswith(b"ID3")),
    ("sfnt", "a TrueType / OpenType font", lambda head: head[:4] in (b"\x00\x01\x00\x00", b"OTTO", b"true", b"typ1", b"ttcf")),
    ("woff", "a WOFF font", lambda head: head.startswith(b"wOFF")),
    ("woff2", "a WOFF2 font", lambda head: head.startswith(b"wOF2")),
    ("gif", "a GIF picture", lambda head: head[:4] == b"GIF8"),
    ("bmp", "a BMP picture", lambda head: head[:2] == b"BM"),
    ("flac", "a FLAC sound", lambda head: head.startswith(b"fLaC")),
    ("zip", "a ZIP archive", lambda head: head.startswith(b"PK\x03\x04")),
    ("pdf", "a PDF document", lambda head: head.startswith(b"%PDF")),
)
EXPECTED_SIGNATURE = {
    "png": "png",
    "jpg": "jpeg",
    "jpeg": "jpeg",
    "webp": "webp",
    "wav": "wav",
    "ogg": "ogg",
    "mp3": "mp3",
    "ttf": "sfnt",
    "otf": "sfnt",
    "woff": "woff",
    "woff2": "woff2",
}
LFS_POINTER_PREFIXES = (b"version https://git-lfs.github.com/spec/", b"version https://hawser.github.com/spec/")


def sniff(head):
    """(kind, description) of what the first bytes of a file really are."""
    for kind, description, test in SIGNATURES:
        if test(head):
            return kind, description
    stripped = head.lstrip(b"\xef\xbb\xbf \t\r\n").lower()
    if stripped.startswith((b"<!doctype html", b"<html")):
        return "html", "a web page (the download probably failed)"
    if stripped.startswith((b"<svg", b"<?xml")):
        return "xml", "an SVG / XML text file"
    if head and all(byte in (9, 10, 13) or 32 <= byte < 127 for byte in bytearray(head)):
        return "text", "plain text"
    return None, "unknown data"


def looks_like_mp3(head):
    """MP3 files start with an ID3 tag or (after optional padding) an audio frame."""
    data = bytearray(head.lstrip(b"\x00"))
    for index in range(len(data) - 1):
        if data[index] == 0xFF and (data[index + 1] & 0xE0) == 0xE0:
            return True
    return False


def content_problem(ext, head, text):
    """Why the content does not match the extension, or None when it is fine."""
    if ext == "svg":
        body = text.lstrip() if text is not None else ""
        if body.startswith("<") and "<svg" in body:
            return None
        return "it is not SVG text (%s)" % sniff(head)[1]
    expected = EXPECTED_SIGNATURE.get(ext)
    if expected is None:
        return None
    kind, description = sniff(head)
    if kind == expected:
        if ext == "ogg" and b"OpusHead" in head[:64] and b"\x01vorbis" not in head[:64]:
            return "it is Ogg Opus audio, which Godot cannot import (Godot needs Ogg Vorbis)"
        return None
    if ext == "mp3" and kind is None and looks_like_mp3(head):
        return None
    return "its content is %s" % description


def check_file_content(project):
    """FILE002, FILE003"""
    for info in project.files.values():
        if not info.godot_visible or not info.readable or info.size == 0:
            continue
        checked_type = info.ext == "svg" or info.ext in EXPECTED_SIGNATURE
        if not (checked_type or info.size <= 1024):
            continue  # LFS pointers are always tiny; nothing else to look at
        if is_text_file(info):
            data = project.text_of(info)
            if data is None:
                continue
            text, head = data.text, data.head
        else:
            text, head = None, project.head_of(info)
        if head.startswith(LFS_POINTER_PREFIXES):
            yield finding(
                "FILE003",
                info.rel,
                "This is only a Git LFS placeholder (a tiny text note), not the real file, so Godot cannot use it.",
                'Install Git LFS (https://git-lfs.com), then run "git lfs install" and "git lfs pull" in the '
                "project folder. Or copy the real file here again.",
            )
            continue
        if not checked_type or not info.project_owned:
            continue
        problem = content_problem(info.ext, head, text)
        if problem:
            yield finding(
                "FILE002",
                info.rel,
                "The file is named .%s but %s. Godot will fail to import it." % (info.ext, problem),
                "Export it again from your art / audio program in the right format, or give it the extension "
                "that matches what it really is. Renaming alone never converts a file.",
            )


def check_file_sizes(project):
    """FILE004, FILE005 (whole repository)"""
    layout = project.layout
    megabyte = 1024.0 * 1024.0
    for info in project.files.values():
        size_mb = info.size / megabyte
        if size_mb > layout.max_size_mb:
            yield finding(
                "FILE005",
                info.rel,
                "The file is %.1f MB (limit: %g MB). Files this big make the project slow to download and "
                "GitHub refuses files over 100 MB." % (size_mb, layout.max_size_mb),
                "Make it smaller (for music use .ogg instead of .wav, shorten or re-compress it) or keep it "
                "outside the project.",
            )
        elif size_mb > layout.warn_size_mb:
            yield finding(
                "FILE004",
                info.rel,
                "The file is %.1f MB (more than %g MB). Big files make the project slow to download."
                % (size_mb, layout.warn_size_mb),
                "If you can, make it smaller (for music use .ogg instead of .wav, crop or re-compress pictures).",
            )


def check_text_encoding(project):
    """FILE006"""
    for info in project.files.values():
        if not info.project_owned or info.ext not in GODOT_TEXT_EXTS or info.size == 0:
            continue
        data = project.text_of(info)
        if data is None:
            continue
        fix = (
            'Save it again as "UTF-8" (without BOM) in your text editor. Files saved by the Godot editor '
            "always have the right encoding."
        )
        if not data.valid:
            yield finding(
                "FILE006",
                info.rel,
                "The file is not valid UTF-8 text (first bad character on line %d). Godot may refuse to "
                "load it." % data.bad_line,
                fix,
                line=data.bad_line,
            )
        elif data.bom:
            yield finding(
                "FILE006",
                info.rel,
                'The file starts with a hidden "byte order mark" (BOM) that some editors add. It can break '
                "Godot and the project tools.",
                fix,
            )


def check_merge_markers(project):
    """MERGE001 (whole repository, text files only)"""
    for info in project.files.values():
        if not is_text_file(info) or not info.readable or info.size == 0:
            continue
        data = project.text_of(info)
        if data is None or "<<<<<<<" not in data.text and ">>>>>>>" not in data.text:
            continue
        for number, line in enumerate(data.lines, 1):
            match = MERGE_MARKER_RE.match(line)
            if match:
                yield finding(
                    "MERGE001",
                    info.rel,
                    'Line %d still has a git merge-conflict marker ("%s"). Two versions of the file were '
                    "glued together and the file is broken until one is chosen." % (number, match.group(1)),
                    "Open the file, keep the version you want, delete the marker lines (they start with "
                    "%s, %s and %s) and save." % ("<" * 7, "=" * 7, ">" * 7),
                    line=number,
                )
                break


# ---------------------------------------------------------------------------
# Checks: references between files
# ---------------------------------------------------------------------------


def similar_file_hint(project, rel):
    """' A file named "x.png" exists at a/b/x.png.' when the name is found elsewhere."""
    name = rel.rpartition("/")[2].lower()
    matches = [path for path in project.by_name.get(name, []) if path != rel]
    if not matches or len(matches) > 3:
        return ""
    return ' A file with that name exists here: %s.' % join_or(['"res://%s"' % path for path in matches])


def reference_findings(project, info, line, shown, rel, wants_dir):
    """REF001 / REF002 for one referenced path (already made project-relative)."""
    status, real = project.lookup(rel, wants_dir)
    if status == "case":
        yield finding(
            "REF002",
            info.rel,
            'Line %d uses "%s", but the real name is "res://%s" (capital / small letters differ). This may '
            "work on Windows and macOS but breaks in the exported game." % (line, shown, real),
            'Change the path on that line to exactly "res://%s".' % real,
            line=line,
        )
    elif status == "missing":
        kind = "folder" if wants_dir else "file"
        yield finding(
            "REF001",
            info.rel,
            'Line %d uses "%s", but that %s does not exist in the project.%s'
            % (line, shown, kind, similar_file_hint(project, rel)),
            "Fix the path on that line, or put the missing %s back. Rename and move files inside the Godot "
            "editor so links are updated automatically. (If the path is only created while the game runs, "
            'add "# %s" at the end of that line.)' % (kind, IGNORE_MARKER),
            line=line,
        )


def ext_resource_findings(project, info, data, handled):
    """UID002 and path checks for [ext_resource ...] lines of a scene / resource.

    Godot loads an ext_resource through its uid when the uid is known and only
    falls back to the text path otherwise, so a stale path next to a valid uid
    is harmless (UID002 warning) while a wrong path without one is fatal.
    """
    for number, raw in enumerate(data.lines, 1):
        stripped = raw.lstrip()
        if not stripped.startswith("[ext_resource"):
            continue
        attrs = dict(TAG_ATTR_RE.findall(stripped))
        path, uid = attrs.get("path"), attrs.get("uid")
        if path is None:
            continue
        if path.startswith("res://"):
            rel = res_to_rel(path)[0]
        elif "://" not in path:
            rel = normalize_rel(info.parent.rel + "/" + path)  # relative to this file
        else:
            continue
        targets = project.uid_targets(uid) if uid else []
        if not targets and path.startswith("res://"):
            continue  # the generic res:// check below handles it
        handled.add(number)
        if IGNORE_MARKER in raw or rel is None:
            continue
        if targets:
            if rel not in targets:
                yield finding(
                    "UID002",
                    info.rel,
                    'Line %d links to "%s", but the ID on that line (%s) belongs to "res://%s". Godot will '
                    'load "res://%s".' % (number, path, uid, targets[0], targets[0]),
                    "Open this file in the Godot editor and save it again (Ctrl+S) to refresh the path. If "
                    "the wrong file shows up in the game, pick the right one again in the Inspector.",
                    line=number,
                )
        else:
            for item in reference_findings(project, info, number, path, rel, False):
                yield item


def check_references(project):
    """REF001, REF002, REF003, UID002"""
    for info in project.files.values():
        if not info.project_owned or not (info.ext in REF_EXTS or info.rel == PROJECT_FILE):
            continue
        data = project.text_of(info)
        if data is None:
            continue
        handled = set()
        if info.rel == PROJECT_FILE:
            handled.update(line for _label, _value, line in project_targets(project))
        if info.ext in ("tscn", "tres"):
            for item in ext_resource_findings(project, info, data, handled):
                yield item
        seen = set()
        for line, value in project.tokens_of(info)[0]:
            if line in handled or IGNORE_MARKER in data.line(line):
                continue
            if ABSOLUTE_PATH_RE.search(value) and (line, None) not in seen:
                seen.add((line, None))
                shown = value if len(value) <= 80 else value[:77] + "..."
                if info.name == "export_presets.cfg":
                    fix = (
                        "In Godot open Project > Export and choose an export path inside the project, for "
                        "example %s/windows/game.exe." % (sorted(project.layout.local_only_dirs) or ["builds"])[0]
                    )
                else:
                    fix = (
                        'Use a path inside the project instead (it starts with "res://"). Copy the file into '
                        "the project first if it lives somewhere else."
                    )
                yield finding(
                    "REF003",
                    info.rel,
                    'Line %d contains "%s": a location that only exists on one computer.' % (line, shown),
                    fix,
                    line=line,
                )
            if not value.startswith("res://") or (line, value) in seen:
                continue
            seen.add((line, value))
            if any(char in value for char in '%{}*?<>|"\\\n'):
                continue  # built at runtime or a search pattern: not a literal path
            rel, wants_dir = res_to_rel(value)
            if rel is None:
                continue
            for item in reference_findings(project, info, line, value, rel, wants_dir):
                yield item


def check_duplicate_uids(project):
    """UID001"""
    for uid in sorted(project.uids):
        sources = project.uids[uid]
        if len(sources) < 2:
            continue
        names = sorted(sources)
        declared_in = sorted(set(sources[name] for name in names[1:]))
        yield finding(
            "UID001",
            names[0],
            "The ID %s is used by %s different files: %s. This happens when a file is copied outside the "
            "Godot editor; Godot can then load the wrong one."
            % (uid, len(names), " and ".join('"%s"' % name for name in names)),
            'Give the copy a fresh ID. If "%s" is a scene or resource (.tscn / .tres), open it in a text '
            "editor and delete the part  uid=\"%s\"  from its first line; otherwise delete that helper file. "
            "Then open the project in Godot, which creates a new ID. (Next time, duplicate files inside the "
            "Godot editor.)" % (declared_in[0], uid),
        )


def check_sidecars(project):
    """SIDE001, SIDE002"""
    for info in project.files.values():
        if not info.project_owned or info.name.startswith("."):
            continue
        if info.sidecar_ext:
            if info.base_name not in info.parent.names:
                yield finding(
                    "SIDE001",
                    info.rel,
                    'This is a leftover Godot helper file: the file it belongs to ("%s") is not in this folder.'
                    % info.base_name,
                    'Delete it, or put "%s" back if it was removed or renamed by accident. (Move and rename '
                    "files inside the Godot editor so helper files follow along.)" % info.base_name,
                )
            continue
        wanted = None
        if info.ext in IMPORTED_EXTS:
            wanted = info.name + ".import"
        elif info.ext in UID_FILE_EXTS:
            wanted = info.name + ".uid"
        if wanted and wanted not in info.parent.names:
            yield finding(
                "SIDE002",
                info.rel,
                'Godot has not created "%s" yet.' % wanted,
                "Open the project in the Godot editor once, then commit the new .import / .uid files it creates.",
            )


# ---------------------------------------------------------------------------
# Checks: scripts
# ---------------------------------------------------------------------------


def check_class_names(project):
    """CLASS001, CLASS002"""
    declared = collections.defaultdict(list)
    for info in project.files.values():
        if info.ext != "gd" or not info.godot_visible:
            continue
        code = project.tokens_of(info)[1]
        for match in CLASS_NAME_RE.finditer(code):
            name = match.group(1)
            line = code.count("\n", 0, match.start()) + 1
            declared[name].append((info.rel, line))
            if info.project_owned and not PASCAL_CASE_RE.match(name):
                yield finding(
                    "CLASS002",
                    info.rel,
                    'Line %d: the class name "%s" is not PascalCase (every word starts with a capital letter, '
                    "no underscores), which is the Godot convention." % (line, name),
                    'Rename the class, for example to "%s", and update the places that use it.'
                    % ("".join(part[:1].upper() + part[1:] for part in re.split(r"[_\W]+", name) if part) or "MyClass"),
                    line=line,
                )
    for name in sorted(declared):
        places = sorted(declared[name])
        if len(set(rel for rel, _line in places)) < 2:
            continue
        yield finding(
            "CLASS001",
            places[0][0],
            'The class name "%s" is declared by more than one script: %s. Godot refuses to load a project '
            "with two classes of the same name." % (name, " and ".join('"%s"' % rel for rel, _line in places)),
            'Change the "class_name %s" line in one of these scripts to a different name (or delete the '
            "script if it is an accidental copy)." % name,
            line=places[0][1],
        )


# ---------------------------------------------------------------------------
# Checks: project.godot
# ---------------------------------------------------------------------------


def project_targets(project):
    """(label, value, line) for every file project.godot needs to start the game."""
    targets = []
    for entry in project.settings:
        value = entry.strings[0][1] if entry.strings else ""
        if entry.section == "application" and entry.key.split(".")[0] == "run/main_scene":
            targets.append(("main scene", value, entry.line))
        elif entry.section == "application" and entry.key == "config/icon":
            targets.append(("project icon", value, entry.line))
        elif entry.section in ("autoload", "autoload_prepend"):
            if value.startswith("*"):
                value = value[1:]
            targets.append(('autoload "%s"' % entry.key, value, entry.line))
    return targets


def check_project_file(project):
    """PROJ001, PROJ002"""
    info = project.files.get(PROJECT_FILE)
    if info is None or project.text_of(info) is None:
        other = project.other_case(PROJECT_FILE)
        what = '"%s" is missing or cannot be read. Without it Godot does not see a project here.' % PROJECT_FILE
        if other:
            what = 'The project file must be named exactly "%s", but it is named "%s".' % (PROJECT_FILE, other[0])
        yield finding(
            "PROJ001",
            PROJECT_FILE,
            what,
            "Restore the file from git (for example: git checkout -- %s) or from a backup." % PROJECT_FILE,
        )
        return

    targets = project_targets(project)
    if not any(label == "main scene" for label, _value, _line in targets):
        yield finding(
            "PROJ001",
            PROJECT_FILE,
            "No main scene is set, so the game has nothing to start with.",
            "In Godot open Project > Project Settings > Application > Run and choose the Main Scene.",
        )
    for label, value, line in targets:
        if IGNORE_MARKER in project.text_of(info).line(line):
            continue
        fix = "In Godot open Project > Project Settings and pick an existing file for the %s." % label
        if not value:
            if label == "project icon":
                continue  # the icon is optional
            yield finding("PROJ001", PROJECT_FILE, "Line %d: the %s is empty." % (line, label), fix, line=line)
        elif value.startswith("uid://"):
            declared = project.uids.get(value, {})
            if project.uid_targets(value):
                continue
            if declared:
                yield finding(
                    "PROJ001",
                    PROJECT_FILE,
                    'Line %d: the %s points at "%s" (through the ID %s), but that file is missing.'
                    % (line, label, sorted(declared)[0], value),
                    fix,
                    line=line,
                )
            else:
                yield finding(
                    "PROJ001",
                    PROJECT_FILE,
                    "Line %d: the %s is given as the ID %s, but no file in the project has that ID, so it "
                    "could not be checked." % (line, label, value),
                    "Open the project in Godot and commit the .uid / .import files it creates. If Godot "
                    "reports a missing file, pick the %s again in Project > Project Settings." % label,
                    line=line,
                    severity="warning",
                )
        elif value.startswith("res://"):
            rel, wants_dir = res_to_rel(value)
            status, real = project.lookup(rel, wants_dir) if rel is not None else ("missing", "")
            if status == "case":
                yield finding(
                    "PROJ001",
                    PROJECT_FILE,
                    'Line %d: the %s is "%s", but the real name is "res://%s" (capital / small letters '
                    "differ)." % (line, label, value, real),
                    'Change it to exactly "res://%s".' % real,
                    line=line,
                )
            elif status == "missing" or (status == "ok" and rel not in project.files):
                yield finding(
                    "PROJ001",
                    PROJECT_FILE,
                    'Line %d: the %s is "%s", but that file does not exist.%s'
                    % (line, label, value, similar_file_hint(project, rel or "")),
                    fix,
                    line=line,
                )
        else:
            yield finding(
                "PROJ001",
                PROJECT_FILE,
                'Line %d: the %s is "%s", which is not a path inside the project (it must start with '
                '"res://").' % (line, label, value),
                fix,
                line=line,
            )

    wanted = read_godot_version(project)
    if wanted is None:
        return
    for entry in project.settings:
        if entry.section != "application" or entry.key != "config/features":
            continue
        for _line, value in entry.strings:
            match = FEATURE_VERSION_RE.match(value)
            if match and (match.group(1), match.group(2)) != wanted[:2]:
                yield finding(
                    "PROJ002",
                    PROJECT_FILE,
                    "Line %d: the project was last saved with Godot %s, but %s says this project uses Godot %s."
                    % (entry.line, value, VERSION_FILE, wanted[2]),
                    "Open the project only with the Godot version written in %s. If you upgraded on purpose, "
                    "write the new version into %s." % (VERSION_FILE, VERSION_FILE),
                    line=entry.line,
                )
            if match:
                break


def read_godot_version(project):
    """(major, minor, full_text) from .godot-version, or None."""
    if VERSION_FILE not in project.files:
        return None
    try:
        with open(project.abs_path(VERSION_FILE), "r", encoding="utf-8") as handle:
            text = handle.read(200).strip()
    except (OSError, UnicodeDecodeError):
        return None
    match = VERSION_RE.match(text)
    if not match:
        return None
    return match.group(1), match.group(2), text.split()[0]


# ---------------------------------------------------------------------------
# Checks: git
# ---------------------------------------------------------------------------


def git_tracked(root, paths):
    """Tracked files below the given paths, or None when git cannot tell."""
    try:
        result = subprocess.run(
            ["git", "-C", root, "ls-files", "-z", "--"] + list(paths),
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            timeout=30,
        )
    except (OSError, subprocess.SubprocessError):
        return None
    if result.returncode != 0:
        return None
    return [item for item in result.stdout.decode("utf-8", "replace").split("\0") if item]


def check_git(project):
    """GIT001 (skipped silently when git or a repository is not available)"""
    local_only = sorted(project.layout.local_only_dirs)
    tracked = git_tracked(project.root, [".godot"] + local_only)
    if not tracked:
        return
    cache = [path for path in tracked if path.split("/")[0] == ".godot"]
    if cache:
        yield finding(
            "GIT001",
            ".godot",
            "Godot's private cache folder .godot/ is tracked by git (%s). It is different on every computer "
            "and breaks the project for others when committed." % plural(len(cache), "file"),
            "Run: git rm -r --cached .godot   then commit. (This only makes git forget the folder; nothing "
            "is deleted from your disk.)",
        )
    for path in tracked:
        top = path.split("/")[0]
        if top in local_only and path.rpartition("/")[2] not in LOCAL_ONLY_KEEP_FILES:
            yield finding(
                "GIT001",
                path,
                "This file is tracked by git, but the contents of %s/ must never be committed." % top,
                'Run: git rm --cached "%s"   then commit. (This only makes git forget the file; it stays '
                "on your disk.)" % path,
            )


# ---------------------------------------------------------------------------
# Running and reporting
# ---------------------------------------------------------------------------

CHECK_FUNCTIONS = [
    check_structure,
    check_names,
    check_case_collisions,
    check_windows_names,
    check_path_length,
    check_placement,
    check_empty_files,
    check_file_content,
    check_file_sizes,
    check_text_encoding,
    check_merge_markers,
    check_references,
    check_duplicate_uids,
    check_sidecars,
    check_class_names,
    check_project_file,
    check_git,
]


class NotAProject(Exception):
    """The folder cannot be checked at all (exit code 2)."""


def load_project(root):
    root = os.path.abspath(root)
    if not os.path.isdir(root):
        raise NotAProject('"%s" is not a folder.' % root)
    layout_path = os.path.join(root, *LAYOUT_FILE.split("/"))
    if not os.path.isfile(layout_path):
        raise NotAProject(
            'This folder is not the project: "%s" was not found in "%s". Run the check from the project, or '
            "restore that file from git." % (LAYOUT_FILE, root)
        )
    try:
        layout = Layout.load(layout_path)
    except LayoutError as exc:
        raise NotAProject(
            "%s is broken: %s. Fix that file (or restore it from git) and run the check again." % (LAYOUT_FILE, exc)
        )
    return Project(root, layout)


def validate(root):
    """Run every check. Returns (project, findings sorted for display)."""
    project = load_project(root)
    findings = []
    for check in CHECK_FUNCTIONS:
        findings.extend(check(project))
    findings.sort(key=Finding.sort_key)
    return project, findings


def count_by_severity(findings):
    counts = dict((severity, 0) for severity in SEVERITY_ORDER)
    for item in findings:
        counts[item.severity] += 1
    return counts


def location(item):
    return "%s (line %d)" % (item.path, item.line) if item.line else item.path


def github_escape(text, is_property=False):
    text = text.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
    if is_property:
        text = text.replace(":", "%3A").replace(",", "%2C")
    return text


def render(findings, project, output_format="text", strict=False, quiet=False):
    """All output lines (plain ASCII) for a finished run."""
    counts = count_by_severity(findings)
    lines = []
    show_warnings = strict or not quiet
    shown = [
        item
        for item in findings
        if item.severity == "error" or (item.severity == "warning" and show_warnings)
    ]

    if output_format == "github":
        for item in shown:
            lines.append(
                "::%s file=%s,title=%s::%s"
                % (
                    item.severity,
                    github_escape(item.path, True),
                    item.check_id,
                    github_escape("%s: %s Fix: %s" % (location(item), item.what, item.fix)),
                )
            )
    else:
        if not quiet:
            lines.append("Project check (tools/validate_project.py)")
            lines.append("")
        per_check = collections.Counter()
        hidden = collections.Counter()
        for item in shown:
            per_check[item.check_id] += 1
            if per_check[item.check_id] > MAX_SHOWN_PER_CHECK:
                hidden[(item.severity, item.check_id)] += 1
                continue
            lines.append("%s [%s] %s" % (item.severity.upper(), item.check_id, location(item)))
            lines.append("    what: " + item.what)
            lines.append("    fix:  " + item.fix)
            lines.append("")
        for (severity, check_id), count in sorted(hidden.items()):
            lines.append(
                "%s [%s] ... and %d more of the same kind (not listed; fix the ones above and run again)"
                % (severity.upper(), check_id, count)
            )
            lines.append("")
        if not quiet:
            notes = collections.OrderedDict()
            for item in findings:
                if item.severity == "info":
                    notes.setdefault(item.check_id, []).append(item)
            for check_id, items in notes.items():
                lines.append("INFO [%s] %s, for example %s" % (check_id, plural(len(items), "file"), items[0].path))
                lines.append("    what: %s. Nothing is broken." % CHECKS[check_id][1])
                lines.append("    fix:  " + items[0].fix)
                lines.append("")

    lines.append(
        "Summary: %s, %s, %d info - checked %s in %s."
        % (
            plural(counts["error"], "error"),
            plural(counts["warning"], "warning"),
            counts["info"],
            plural(len(project.files), "file"),
            plural(len(project.dirs), "folder"),
        )
    )
    if counts["error"]:
        verdict = "RESULT: FAIL - fix the %s listed above, then run this check again." % plural(counts["error"], "error")
    elif counts["warning"] and strict:
        verdict = "RESULT: FAIL - no errors, but %s must be fixed too (strict mode)." % plural(
            counts["warning"], "warning"
        )
    elif counts["warning"]:
        verdict = "RESULT: PASS - no errors (%s to look at when you have time)." % plural(counts["warning"], "warning")
    else:
        verdict = "RESULT: PASS - no problems found."
    lines.append(verdict)
    return [ascii_only(line) for line in lines]


def exit_code_for(findings, strict=False):
    counts = count_by_severity(findings)
    if counts["error"] or (strict and counts["warning"]):
        return 1
    return 0


def build_parser():
    parser = argparse.ArgumentParser(
        prog="validate_project.py",
        description="Check the project's folders, file names, files and links for mistakes that break Godot.",
    )
    parser.add_argument("--root", default=None, help="project folder to check (default: the folder above tools/)")
    parser.add_argument("--format", choices=("text", "github"), default="text", help="output style (default: text)")
    parser.add_argument("--strict", action="store_true", help="treat warnings as failures")
    parser.add_argument("--quiet", action="store_true", help="only print problems that fail the check and the result")
    return parser


def main(argv=None):
    args = build_parser().parse_args(argv)
    root = args.root or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    try:
        project, findings = validate(root)
    except Exception as exc:
        # Exit code 2, never 1: a check that could not run must not look like "problems found".
        if isinstance(exc, NotAProject):
            message = str(exc)
        else:
            traceback.print_exc()
            message = "internal error in the validator (%s: %s). Please report it." % (type(exc).__name__, exc)
        if args.format == "github":
            print(ascii_only("::error title=validate_project::" + github_escape("CANNOT RUN: " + message)))
        print(ascii_only("CANNOT RUN: " + message))
        return 2
    try:
        for line in render(findings, project, args.format, args.strict, args.quiet):
            print(line)
        sys.stdout.flush()
    except BrokenPipeError:
        # Whoever was reading stopped early (for example "... | head"). That is not an error of
        # the project: stay quiet, and still report the real verdict through the exit code.
        try:
            os.dup2(os.open(os.devnull, os.O_WRONLY), sys.stdout.fileno())
        except (OSError, ValueError, AttributeError):
            pass
    return exit_code_for(findings, args.strict)


if __name__ == "__main__":
    sys.exit(main())
