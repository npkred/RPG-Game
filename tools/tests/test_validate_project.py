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
import struct
import subprocess
import sys
import tempfile
import time
import unittest
import zlib

TOOLS_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

import validate_project as vp  # noqa: E402  (needs the sys.path line above)

REAL_LAYOUT = os.path.join(TOOLS_DIR, "project_layout.json")
SCRIPT = os.path.join(TOOLS_DIR, "validate_project.py")

# --- sample file contents ---------------------------------------------------



def png_chunk(kind, payload):
    return struct.pack(">I", len(payload)) + kind + payload + struct.pack(">I", zlib.crc32(kind + payload) & 0xFFFFFFFF)


# A complete 1x1 RGBA picture: signature, IHDR, IDAT, IEND.
PNG = (
    b"\x89PNG\r\n\x1a\n"
    + png_chunk(b"IHDR", struct.pack(">IIBBBBB", 1, 1, 8, 6, 0, 0, 0))
    + png_chunk(b"IDAT", zlib.compress(b"\x00\x00\x00\x00\x00"))
    + png_chunk(b"IEND", b"")
)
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


# A scene exactly as the Godot 4.7 editor saves it (no load_steps, unique_id on nodes), with
# everything that could fool a careless reader: sub-resources that use each other, values that
# span lines, and a text that itself contains tags, ids and a ";".
EDITOR_SCENE = """[gd_scene format=3 uid="uid://b6x8v0h3k2m1n"]

[ext_resource type="Script" uid="uid://c0player0script" path="res://src/entities/player/player.gd" id="1_k3j2h"]
[ext_resource type="Texture2D" uid="uid://d1player0sheet0" path="res://assets/sprites/player/player_walk.png" id="2_m4n5p"]
[ext_resource type="PackedScene" uid="uid://e2hitbox0scene0" path="res://src/components/hitbox.tscn" id="3_q6r7s"]

[sub_resource type="AtlasTexture" id="AtlasTexture_a1b2c"]
atlas = ExtResource("2_m4n5p")
region = Rect2(0, 0, 16, 16)

[sub_resource type="AtlasTexture" id="AtlasTexture_d3e4f"]
atlas = ExtResource("2_m4n5p")
region = Rect2(16, 0, 16, 16)

[sub_resource type="SpriteFrames" id="SpriteFrames_g5h6i"]
animations = [{
"frames": [{
"duration": 1.0,
"texture": SubResource("AtlasTexture_a1b2c")
}, {
"duration": 1.0,
"texture": SubResource("AtlasTexture_d3e4f")
}],
"loop": true,
"name": &"walk",
"speed": 8.0
}]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_j7k8l"]
size = Vector2(12, 14)

[sub_resource type="Animation" id="Animation_m9n0o"]
resource_name = "hit"
length = 0.3
tracks/0/type = "value"
tracks/0/path = NodePath("Sprite:modulate")
tracks/0/keys = {
"times": PackedFloat32Array(0, 0.3),
"transitions": PackedFloat32Array(1, 1),
"update": 0,
"values": [Color(1, 1, 1, 1), Color(1, 0, 0, 1)]
}

[sub_resource type="AnimationLibrary" id="AnimationLibrary_p1q2r"]
_data = {
&"hit": SubResource("Animation_m9n0o")
}

[node name="Player" type="CharacterBody2D" unique_id=1873245521 groups=["player", "saveable [1]"]]
script = ExtResource("1_k3j2h")
metadata/note = "Text that looks like code: ExtResource(\\"9_zzzzz\\") and SubResource(\\"nope\\")
[sub_resource type=\\"Fake\\" id=\\"RectangleShape2D_j7k8l\\"]
[ext_resource path=\\"res://assets/sprites/player/player_walk.png\\" id=\\"1_k3j2h\\"]
; not a comment either"

[node name="Sprite" type="AnimatedSprite2D" parent="." unique_id=552731984]
sprite_frames = SubResource("SpriteFrames_g5h6i")
animation = &"walk"

[node name="Shape" type="CollisionShape2D" parent="." unique_id=99817263]
shape = SubResource("RectangleShape2D_j7k8l")

[node name="AnimationPlayer" type="AnimationPlayer" parent="." unique_id=71625341]
libraries = {
&"": SubResource("AnimationLibrary_p1q2r")
}

[node name="Hitbox" parent="." unique_id=1552637 instance=ExtResource("3_q6r7s")]

[node name="Label" type="Label" parent="." unique_id=26354]
text = "[b]HP[/b] ; 3/3 \\"quoted\\""

[connection signal="area_entered" from="Hitbox" to="." method="_on_hitbox_area_entered"]
[connection signal="animation_finished" from="AnimationPlayer" to="." method="_on_animation_finished" binds= [ExtResource("2_m4n5p")]]
"""
# A resource as Godot 4.0 - 4.5 saved it (load_steps, script_class).
EDITOR_RESOURCE = """[gd_resource type="Resource" script_class="ItemData" load_steps=3 format=3 uid="uid://c5item0bow0000"]

[ext_resource type="Script" uid="uid://f3item0data0gd" path="res://src/resources/item_data.gd" id="1_abcde"]
[ext_resource type="Texture2D" uid="uid://d1player0sheet0" path="res://assets/sprites/player/player_walk.png" id="2_fghij"]

[resource]
script = ExtResource("1_abcde")
display_name = "Bow"
icon = ExtResource("2_fghij")
description = "Shoots arrows.
Needs: SubResource(\\"quiver\\")"
"""
# A scene saved by Godot 3 (ids are plain numbers, the same number for both kinds): Godot 4 still loads it.
GODOT3_SCENE = """[gd_scene load_steps=3 format=2]

[ext_resource path="res://src/entities/player/player.gd" type="Script" id=1]

[sub_resource type="RectangleShape2D" id=1]
extents = Vector2( 6, 7 )

[node name="Chest" type="Area2D"]
script = ExtResource( 1 )

[node name="Shape" type="CollisionShape2D" parent="."]
shape = SubResource( 1 )
"""


def png_import(uid, source):
    name = source.rsplit("/", 1)[-1]
    return (
        '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\nuid="%s"\n'
        'path="res://.godot/imported/%s-0123456789abcdef.ctex"\n\n[deps]\n\n'
        'source_file="res://%s"\ndest_files=["res://.godot/imported/%s-0123456789abcdef.ctex"]\n\n[params]\n\n'
        "compress/mode=0\n" % (uid, name, source, name)
    )


UID_ALPHABET = "abcdefghijklmnopqrstuvwxy012345678"  # the 34 characters Godot uses (never "z" or "9")


def fake_uid(name):
    """An ID in Godot's own alphabet that is different for every name."""
    number = zlib.crc32(name.encode("utf-8")) * 2654435761 % (34**12)
    text = ""
    for _ in range(12):
        text += UID_ALPHABET[number % 34]
        number //= 34
    return "uid://c" + text


def import_sidecar(importer, kind, source, save_ext, params=""):
    """Text of "<source>.import" in the order the editor writes it (editor_file_system.cpp)."""
    name = source.rsplit("/", 1)[-1]
    dest = "res://.godot/imported/%s-0123456789abcdef0123456789abcdef.%s" % (name, save_ext)
    return (
        '[remap]\n\nimporter="%s"\ntype="%s"\nuid="%s"\npath="%s"\nmetadata={\n"vram_texture": false\n}\n\n'
        '[deps]\n\nsource_file="res://%s"\ndest_files=["%s"]\n\n[params]\n\n%s'
        % (importer, kind, fake_uid(source), dest, source, dest, params)
    )


def ext_line(kind, path, ident):
    return '[ext_resource type="%s" uid="%s" path="res://%s" id="%s"]' % (kind, fake_uid(path), path, ident)


def editor_made_game():
    """{path: content} of a small game exactly as the Godot 4.7 editor leaves it on disk.

    Formats follow the engine source (resource_format_text.cpp, editor_file_system.cpp,
    project_settings.cpp, the export plugins): scenes with sub-resources and "unique_id", sidecars
    for every imported type, a tile set, a theme, shader materials, a sound randomizer, a
    translation table with the files Godot generates from it, the audio bus layout, export presets
    with the editor's default deploy scripts, a plugin, autoloads and input actions.
    """
    files = {}

    def script(rel, text):
        files[rel] = text
        files[rel + ".uid"] = fake_uid(rel) + "\n"

    def resource(rel, kind, lines, extra=""):
        files[rel] = '[gd_resource type="%s"%s format=3 uid="%s"]\n\n%s\n' % (kind, extra, fake_uid(rel), "\n".join(lines))

    def scene(rel, lines):
        files[rel] = '[gd_scene format=3 uid="%s"]\n\n%s\n' % (fake_uid(rel), "\n".join(lines))

    for rel in (
        "assets/sprites/player/player_walk.png",
        "assets/sprites/items/heart.png",
        "assets/tilesets/overworld/overworld_grass_top.png",
        "assets/ui/menus/title_logo.png",
        "assets/ui/menus/title_logo_de.png",
        "assets/shaders/noise.png",
        "assets/branding/boot_splash.png",
    ):
        files[rel] = PNG
        params = 'compress/mode=0\nroughness/src_normal=""\n'
        files[rel + ".import"] = import_sidecar("texture", "CompressedTexture2D", rel, "ctex", params)
    files["icon.svg.import"] = import_sidecar("texture", "CompressedTexture2D", "icon.svg", "ctex", "svg/scale=1.0\n")
    sounds = (
        ("assets/audio/sfx/player/player_step_01.wav", WAV, "wav", "AudioStreamWAV", "sample"),
        ("assets/audio/sfx/player/player_step_02.wav", WAV, "wav", "AudioStreamWAV", "sample"),
        ("assets/audio/music/overworld_theme.ogg", OGG_VORBIS, "oggvorbisstr", "AudioStreamOggVorbis", "oggvorbisstr"),
        ("assets/audio/music/boss_theme.mp3", MP3_RAW, "mp3", "AudioStreamMP3", "mp3str"),
        ("assets/fonts/pixel_main.ttf", TTF, "font_data_dynamic", "FontFile", "fontdata"),
    )
    for rel, content, importer, kind, save_ext in sounds:
        files[rel] = content
        files[rel + ".import"] = import_sidecar(importer, kind, rel, save_ext, "Rendering=null\nfallbacks=[]\nlanguage_support={}\n")
    files["assets/fonts/OFL.txt"] = "This Font Software is licensed under the SIL Open Font License, Version 1.1.\n"
    files["assets/sprites/items/LICENSE"] = "CC0 1.0 Universal\n"
    files["assets/video/intro.ogv"] = b"OggS\x00\x02" + b"\x00" * 22 + b"\x80theora" + b"\x00" * 64
    files["assets/video/intro.ogv.uid"] = fake_uid("assets/video/intro.ogv") + "\n"

    resource(
        "assets/audio/sfx/player/player_step.tres",
        "AudioStreamRandomizer",
        [
            ext_line("AudioStream", "assets/audio/sfx/player/player_step_01.wav", "1_stp01"),
            ext_line("AudioStream", "assets/audio/sfx/player/player_step_02.wav", "2_stp02"),
            "",
            "[resource]",
            "streams_count = 2",
            'stream_0/stream = ExtResource("1_stp01")',
            'stream_1/stream = ExtResource("2_stp02")',
        ],
    )
    resource(
        "default_bus_layout.tres",
        "AudioBusLayout",
        [
            '[sub_resource type="AudioEffectLimiter" id="AudioEffectLimiter_j3pel"]',
            'resource_name = "Limiter"',
            "",
            "[resource]",
            'bus/0/effect/0/effect = SubResource("AudioEffectLimiter_j3pel")',
            'bus/1/name = &"Music"',
            'bus/1/send = &"Master"',
        ],
    )
    resource(
        "assets/tilesets/overworld/overworld_top.tres",
        "TileSet",
        [
            ext_line("Texture2D", "assets/tilesets/overworld/overworld_grass_top.png", "1_grs5t"),
            ext_line("PackedScene", "src/entities/enemies/slime.tscn", "2_slm3e"),
            "",
            '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_w8x1c"]',
            'texture = ExtResource("1_grs5t")',
            "0:0/0 = 0",
            "0:0/0/physics_layer_0/polygon_0/points = PackedVector2Array(-8, -8, 8, -8, 8, 8, -8, 8)",
            "1:0/animation_columns = 2",
            '0:1/0/custom_data_0 = "water; deep"',
            "",
            '[sub_resource type="TileSetScenesCollectionSource" id="TileSetScenesCollectionSource_p9q2r"]',
            'scenes/1/scene = ExtResource("2_slm3e")',
            "",
            "[resource]",
            'terrain_set_0/terrain_0/name = "Grass"',
            'sources/0 = SubResource("TileSetAtlasSource_w8x1c")',
            'sources/1 = SubResource("TileSetScenesCollectionSource_p9q2r")',
        ],
    )
    resource(
        "assets/ui/menus/main_theme.tres",
        "Theme",
        [
            ext_line("FontFile", "assets/fonts/pixel_main.ttf", "1_fnt0a"),
            "",
            '[sub_resource type="StyleBoxFlat" id="StyleBoxFlat_m2n8q"]',
            "bg_color = Color(0.1, 0.1, 0.15, 1)",
            "",
            "[resource]",
            'default_font = ExtResource("1_fnt0a")',
            'Button/styles/normal = SubResource("StyleBoxFlat_m2n8q")',
        ],
    )
    script(
        "assets/shaders/common.gdshaderinc",
        "// Shared helpers.\nfloat luma(vec3 c) {\n\treturn dot(c, vec3(0.299, 0.587, 0.114));\n}\n",
    )
    script(
        "assets/shaders/hit_flash.gdshader",
        'shader_type canvas_item;\n\n#include "res://assets/shaders/common.gdshaderinc"\n#include "common.gdshaderinc"\n\n'
        '/* see res://docs/not_a_real_path.md\n   "quoted text in a comment" */\n'
        "uniform float amount : hint_range(0.0, 1.0) = 0.0;\nglobal uniform float wind_strength;\n\n"
        "void fragment() {\n\tvec4 tex = texture(TEXTURE, UV); // a / b\n\tCOLOR = mix(tex, vec4(1.0), amount * luma(tex.rgb));\n}\n",
    )
    resource(
        "assets/shaders/hit_flash_material.tres",
        "ShaderMaterial",
        [
            ext_line("Shader", "assets/shaders/hit_flash.gdshader", "1_shd0r"),
            ext_line("Texture2D", "assets/shaders/noise.png", "2_noi5e"),
            "",
            "[resource]",
            'shader = ExtResource("1_shd0r")',
            'shader_parameter/noise = ExtResource("2_noi5e")',
        ],
    )
    resource(  # the shader code is kept inside the material
        "assets/shaders/outline_material.tres",
        "ShaderMaterial",
        [
            '[sub_resource type="Shader" id="Shader_k2j4h"]',
            'code = "shader_type canvas_item;',
            "",
            "// outline; width in pixels",
            "void fragment() {",
            "\tCOLOR = texture(TEXTURE, UV);",
            '}"',
            "",
            "[resource]",
            'shader = SubResource("Shader_k2j4h")',
        ],
    )

    script(
        "src/resources/item_data.gd",
        'class_name ItemData\nextends Resource\n\n@export var display_name: String = ""\n@export var icon: Texture2D\n'
        '@export_file("*.tscn") var pickup_scene: String = ""\n@export_dir var sound_folder: String = ""\n',
    )
    script(
        "src/autoload/game_state.gd",
        'extends Node\n## Global game state (autoload "GameState").\n\n'
        'const SAVE_PATH := "user://savegame.json"\nconst ROOM_PATTERN := "res://src/world/%s/%s.tscn"\n\nvar hearts: int = 3\n\n\n'
        "func load_item(id: String) -> ItemData:\n"
        '\tvar path := "res://data/items/%s.tres" % id\n'
        "\tif not ResourceLoader.exists(path):\n"
        '\t\tpush_warning("No item at res://data/items/ called " + id)\n'
        "\t\treturn null\n"
        "\treturn load(path) as ItemData\n\n\n"
        "func dialogue(id: String) -> Dictionary:\n"
        '\tvar file := FileAccess.open("res://data/dialogue/" + id + ".json", FileAccess.READ)\n'
        "\treturn JSON.parse_string(file.get_as_text()) as Dictionary\n\n\n"
        "func save() -> void:\n"
        "\tvar file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)\n"
        '\tfile.store_string(JSON.stringify({"hearts": hearts}))\n'
        '\tget_viewport().get_texture().get_image().save_png("user://screenshots/shot_%d.png" % Time.get_ticks_msec())\n',
    )
    script("src/autoload/debug_tools.gd", "class_name DebugTools\nextends Node\n")  # in the autoload list, "Global Variable" off
    script(
        "src/autoload/audio_manager.gd",
        'extends Node\n\nconst STEP: AudioStream = preload("res://assets/audio/sfx/player/player_step.tres")\n'
        'const THEME := preload("%s")\n' % fake_uid("assets/audio/music/overworld_theme.ogg"),
    )
    scene(
        "src/autoload/audio_manager.tscn",
        [
            ext_line("Script", "src/autoload/audio_manager.gd", "1_aud10"),
            ext_line("AudioStream", "assets/audio/music/boss_theme.mp3", "2_b0ss1"),
            "",
            '[node name="AudioManager" type="Node" unique_id=1023948576]',
            'script = ExtResource("1_aud10")',
            "",
            '[node name="Music" type="AudioStreamPlayer" parent="." unique_id=448291034]',
            'stream = ExtResource("2_b0ss1")',
            'bus = &"Music"',
        ],
    )
    script(
        "src/entities/player/player.gd",
        "class_name Player\nextends CharacterBody2D\n\nsignal died\n\n"
        'const HIT_COLOR := Color("#ff4040")  # the "#" inside the text is no comment\n'
        "const NAMES: Array[String] = ['it''s', \"a \\\"quoted\\\" word\", 'res:// is the game folder']\n\n"
        '@onready var hud: Node = get_node(^"/root/Main/Hud")\n@onready var shape: CollisionShape2D = %Shape\n\n\n'
        "#region movement\nfunc _physics_process(_delta: float) -> void:\n"
        '\tvelocity = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down") * 80.0\n\tmove_and_slide()\n#endregion\n\n\n'
        "func _on_hitbox_area_entered(_area: Area2D) -> void:\n"
        '\tprint("""Ouch!\n\tA text over two lines with "quotes" and res://assets/sprites/player/player_walk.png\n\t""")\n'
        '\tprint_rich("[img]res://assets/sprites/items/heart.png[/img] [color=red]-1[/color]")\n'
        '\tvar regex := RegEx.create_from_string(r"^res://(\\w+)/")\n'
        '\tprint(regex, "res://", "res://src/world/" + "caves")\n\tdied.emit()\n',
    )
    scene(
        "src/entities/player/player.tscn",
        [
            ext_line("Script", "src/entities/player/player.gd", "1_k3j2h"),
            ext_line("Texture2D", "assets/sprites/player/player_walk.png", "2_m4n5p"),
            ext_line("Material", "assets/shaders/hit_flash_material.tres", "3_t8u9v"),
            ext_line("AudioStream", "assets/audio/sfx/player/player_step.tres", "4_w1x2y"),
            "",
            '[sub_resource type="AtlasTexture" id="AtlasTexture_a1b2c"]',
            'atlas = ExtResource("2_m4n5p")',
            "region = Rect2(0, 0, 16, 16)",
            "",
            '[sub_resource type="SpriteFrames" id="SpriteFrames_g5h6i"]',
            "animations = [{",
            '"frames": [{',
            '"duration": 1.0,',
            '"texture": SubResource("AtlasTexture_a1b2c")',
            "}],",
            '"loop": true,',
            '"name": &"walk",',
            '"speed": 8.0',
            "}]",
            "",
            '[sub_resource type="Animation" id="Animation_m9n0o"]',
            'resource_name = "hit"',
            'tracks/0/type = "audio"',
            'tracks/0/path = NodePath("Steps")',
            "tracks/0/keys = {",
            '"clips": [{',
            '"end_offset": 0.0,',
            '"stream": ExtResource("4_w1x2y")',
            "}],",
            '"times": PackedFloat32Array(0)',
            "}",
            "",
            '[sub_resource type="AnimationLibrary" id="AnimationLibrary_p1q2r"]',
            "_data = {",
            '&"hit": SubResource("Animation_m9n0o")',
            "}",
            "",
            '[sub_resource type="GDScript" id="GDScript_b7n3k"]',
            'script/source = "extends Node',
            "",
            "# a built-in script: its whole text is one value",
            "func _ready() -> void:",
            '\tprint(load(\\"res://assets/sprites/items/heart.png\\"), \\"[sub_resource] is only text here\\")',
            '"',
            "",
            '[node name="Player" type="CharacterBody2D" unique_id=1873245521 groups=["player", "saveable"]]',
            'script = ExtResource("1_k3j2h")',
            'metadata/_custom_type_script = "%s"' % fake_uid("src/entities/player/player.gd"),
            "",
            '[node name="Sprite" type="AnimatedSprite2D" parent="." unique_id=552731984]',
            'material = ExtResource("3_t8u9v")',
            'sprite_frames = SubResource("SpriteFrames_g5h6i")',
            "",
            '[node name="AnimationPlayer" type="AnimationPlayer" parent="." unique_id=71625341]',
            "libraries = {",
            '&"": SubResource("AnimationLibrary_p1q2r")',
            "}",
            "",
            '[node name="Helper" type="Node" parent="." unique_id=6677881]',
            'script = SubResource("GDScript_b7n3k")',
            "",
            '[connection signal="animation_finished" from="AnimationPlayer" to="." method="_on_animation_finished"]',
        ],
    )
    script("src/entities/enemies/slime.gd", "class_name Slime\nextends CharacterBody2D\n")
    scene(
        "src/entities/enemies/slime.tscn",
        [
            ext_line("Script", "src/entities/enemies/slime.gd", "1_sl1me"),
            "",
            '[node name="Slime" type="CharacterBody2D" unique_id=9911223 groups=["enemies"]]',
            'script = ExtResource("1_sl1me")',
        ],
    )
    script(
        "src/ui/menus/main_menu.gd",
        'extends Control\n\n@export_file("*.tscn") var first_room: String = '
        '"res://src/world/overworld/overworld_a1_top.tscn"\n',
    )
    scene(
        "src/ui/menus/main_menu.tscn",
        [
            ext_line("Script", "src/ui/menus/main_menu.gd", "1_menu1"),
            ext_line("Theme", "assets/ui/menus/main_theme.tres", "2_thm02"),
            ext_line("VideoStream", "assets/video/intro.ogv", "3_vid03"),
            "",
            '[node name="MainMenu" type="Control" unique_id=2000001]',
            'theme = ExtResource("2_thm02")',
            'script = ExtResource("1_menu1")',
            'first_room = "%s"' % fake_uid("src/world/overworld/overworld_a1_top.tscn"),
            "",
            '[node name="Intro" type="VideoStreamPlayer" parent="." unique_id=2000002]',
            'stream = ExtResource("3_vid03")',
            "",
            '[node name="Help" type="RichTextLabel" parent="." unique_id=2000003]',
            'text = "[img]res://assets/sprites/items/heart.png[/img] x 3',
            "[url=https://example.com]help[/url]",
            'Saves are kept in user://savegame.json"',
            "",
            '[connection signal="pressed" from="Help" to="." method="_on_start_pressed"]',
        ],
    )
    scene(
        "src/world/overworld/overworld_a1_top.tscn",
        [
            ext_line("TileSet", "assets/tilesets/overworld/overworld_top.tres", "1_t1les"),
            ext_line("PackedScene", "src/entities/player/player.tscn", "2_pl4yr"),
            "",
            '[node name="OverworldA1" type="Node2D" unique_id=3000001]',
            "",
            '[node name="Ground" type="TileMapLayer" parent="." unique_id=3000004]',
            'tile_map_data = PackedByteArray("AAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAACAAAAAAABAAAAAAADAAAAAAAAAAEAAAA=")',
            'tile_set = ExtResource("1_t1les")',
            "",
            '[node name="Player" parent="." unique_id=3000005 instance=ExtResource("2_pl4yr")]',
            "position = Vector2(48, 64)",
            "",
            '[node name="Sprite" parent="Player" index="0" unique_id=552731984]',
            "flip_h = true",
            "",
            '[node name="Slime" parent="." unique_id=3000007 instance_placeholder="res://src/entities/enemies/slime.tscn"]',
            "",
            '[node name="Exit" type="Marker2D" parent="." unique_id=3000011]',
            'metadata/target_room = "res://src/main/main.tscn"',
            "",
            '[editable path="Player"]',
        ],
    )
    files["src/main/main.gd.uid"] = fake_uid("src/main/main.gd") + "\n"

    resource(
        "data/items/item_bow.tres",
        "Resource",
        [
            ext_line("Script", "src/resources/item_data.gd", "1_abcde"),
            ext_line("Texture2D", "assets/sprites/items/heart.png", "2_fghij"),
            "",
            "[resource]",
            'script = ExtResource("1_abcde")',
            'display_name = "Bow"',
            'icon = ExtResource("2_fghij")',
            'pickup_scene = "%s"' % fake_uid("src/entities/enemies/slime.tscn"),
            'sound_folder = "res://assets/audio/sfx/items"',
            'metadata/_custom_type_script = "%s"' % fake_uid("src/resources/item_data.gd"),
        ],
        extra=' script_class="ItemData"',
    )
    files["data/dialogue/old_man_intro.json"] = (
        '{\n\t"speaker": "Old man",\n\t"lines": ["Take this.", "It is dangerous; \\"really\\"."],\n\t"next": null\n}\n'
    )
    table = "data/localization/strings.csv"
    made = ", ".join('"res://data/localization/strings.%s.translation"' % locale for locale in ("en", "de"))
    files[table] = 'keys,en,de\nMENU_START,Start,Start\nMENU_QUIT,"Quit, really",Beenden\n'
    files[table + ".import"] = (
        '[remap]\n\nimporter="csv_translation"\ntype="Translation"\nuid="%s"\n\n[deps]\n\nfiles=[%s]\n\n'
        'source_file="res://%s"\ndest_files=[%s]\n\n[params]\n\ncompress=1\ndelimiter=0\n' % (fake_uid(table), made, table, made)
    )
    files["data/localization/strings.en.translation"] = b"RSRC" + b"\x00" * 32
    files["data/localization/strings.de.translation"] = b"RSCC" + b"\x00" * 32
    files["data/localization/fr.po"] = (
        'msgid ""\nmsgstr ""\n"Language: fr\\n"\n\n'
        '#: res://src/ui/menus/main_menu.tscn\nmsgid "MENU_START"\nmsgstr "Commencer"\n'
    )
    script("tests/test_game_state.gd", "extends Node\n\n\nfunc _ready() -> void:\n\tassert(GameState.hearts == 3)\n")
    files["tests/fixtures/sample_save.json"] = '{"hearts": 2}\n'

    # A third-party plugin: nothing in it follows the project's rules, and nothing has to.
    addon = "addons/dialogue_helper/"
    files[addon + "plugin.cfg"] = '[plugin]\n\nname="Dialogue Helper"\ndescription="Shows dialogue; third-party."\nscript="plugin.gd"\n'
    files[addon + "plugin.gd"] = "@tool\nextends EditorPlugin\n"
    files[addon + "DialogueManager.gd"] = (
        'extends Node\n\nconst Balloon = preload("res://addons/dialogue_helper/Views/Example Balloon.tscn")\n'
        'const MISSING = "res://addons/dialogue_helper/optional/not_shipped.tres"\n'
    )
    files[addon + "DialogueManager.gd.uid"] = fake_uid(addon + "DialogueManager.gd") + "\n"
    files[addon + "Views/Example Balloon.tscn"] = (
        '[gd_scene load_steps=2 format=3]\n\n'
        '[ext_resource type="Texture2D" path="res://addons/dialogue_helper/Assets/Icon.PNG" id="1"]\n\n'
        '[node name="Balloon" type="CanvasLayer"]\n'
    )
    files[addon + "Assets/Icon.PNG"] = PNG
    files[addon + "Assets/Icon.PNG.import"] = import_sidecar("texture", "CompressedTexture2D", addon + "Assets/Icon.PNG", "ctex")
    files[addon + "LICENSE"] = "MIT License\n"
    files[addon + "docs/.gdignore"] = ""
    files[addon + "docs/Manual Page.html"] = "<html></html>\n"
    files[addon + "bin/helper.gdextension"] = (
        '[configuration]\n\nentry_symbol = "helper_init"\n\n[libraries]\n\n'
        'windows.x86_64 = "res://addons/dialogue_helper/bin/libhelper.dll"\n'
    )
    files[addon + "bin/helper.gdextension.uid"] = fake_uid(addon + "bin/helper.gdextension") + "\n"
    files[addon + "bin/libhelper.dll"] = b"MZ\x90\x00" + b"\x00" * 64

    # Outside the game (Godot never looks), and clutter that is never committed.
    files["raw_assets/sprites/Player Walk v2.aseprite"] = b"\x00\x01\x02\x03\xe0\xa5" + b"\x00" * 32
    files["raw_assets/audio/Boss Theme (master).flac"] = b"fLaC" + b"\x00" * 32
    files["docs/design/Game Design Notes.md"] = "# Notes\n\nSaves go to C:\\Users\\me\\AppData on Windows.\n"
    files[".godot/editor/project_metadata.cfg"] = '[recent_files]\n\nscenes=["res://src/old/removed_long_ago.tscn"]\n'
    files[".godot/imported/player_walk.png-abc.ctex"] = b"GST2" + b"\x00" * 16
    files["Thumbs.db"] = b"\xd0\xcf\x11\xe0" + b"\x00" * 16
    files["assets/sprites/.DS_Store"] = b"\x00\x00\x00\x01Bud1"
    files["builds/windows/rpg_game.exe"] = b"MZ" + b"\x00" * 64

    key = (
        'Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,'
        '"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,'
        '"keycode":0,"physical_keycode":65,"key_label":0,"unicode":97,"location":0,"echo":false,"script":null)'
    )
    files["project.godot"] = project_godot(
        main_scene='"%s"' % fake_uid("src/ui/menus/main_menu.tscn"),
        extra="\n".join(
            [
                "",
                "[autoload]",
                "",
                'GameState="*%s"' % fake_uid("src/autoload/game_state.gd"),
                'AudioManager="*%s"' % fake_uid("src/autoload/audio_manager.tscn"),
                'DialogueHelper="*res://addons/dialogue_helper/DialogueManager.gd"',
                'debug_tools="res://src/autoload/debug_tools.gd"',
                "",
                "[display]",
                "",
                'mouse_cursor/custom_image="%s"' % fake_uid("assets/sprites/items/heart.png"),
                "",
                "[editor_plugins]",
                "",
                'enabled=PackedStringArray("res://addons/dialogue_helper/plugin.cfg")',
                "",
                "[global_group]",
                "",
                'enemies="Everything that can hurt the player; see docs"',
                "",
                "[gui]",
                "",
                'theme/custom="%s"' % fake_uid("assets/ui/menus/main_theme.tres"),
                "",
                "[input]",
                "",
                "move_left={",
                '"deadzone": 0.2,',
                '"events": [%s' % key,
                ', Object(InputEventJoypadMotion,"resource_local_to_scene":false,"resource_name":"","device":-1,'
                '"axis":0,"axis_value":-1.0,"script":null)',
                "]",
                "}",
                "",
                "[internationalization]",
                "",
                'locale/translations=PackedStringArray("res://data/localization/strings.en.translation", '
                '"res://data/localization/strings.de.translation", "res://data/localization/fr.po")',
                "locale/translation_remaps={",
                '"res://assets/ui/menus/title_logo.png": PackedStringArray("res://assets/ui/menus/title_logo_de.png:de")',
                "}",
                'locale/translations_pot_files=PackedStringArray("res://src/main/main.tscn", "res://src/ui/menus/main_menu.tscn")',
                "",
                "[layer_names]",
                "",
                '2d_physics/layer_1="world"',
                "",
                "[shader_globals]",
                "",
                "wind_strength={",
                '"type": "float",',
                '"value": 0.5',
                "}",
                "",
            ]
        ),
    ).replace('config/name="Test Game"', 'config/name="Test Game"\nboot_splash/image="%s"' % fake_uid("assets/branding/boot_splash.png"))
    files["export_presets.cfg"] = (
        '[preset.0]\n\nname="Windows Desktop"\nplatform="Windows Desktop"\nrunnable=true\nexport_filter="all_resources"\n'
        'include_filter="*.json"\nexclude_filter="tests/*"\nexport_path="builds/windows/rpg_game.exe"\n'
        "patches=PackedStringArray()\nscript_export_mode=2\n\n[preset.0.options]\n\n"
        'custom_template/debug=""\napplication/icon="res://assets/branding/boot_splash.png"\n'
        "ssh_remote_deploy/run_script=\"Expand-Archive -LiteralPath '{temp_dir}\\\\{archive_name}' -DestinationPath '{temp_dir}'\n"
        "$action = New-ScheduledTaskAction -Execute '{temp_dir}\\\\{exe_name}' -Argument '{cmd_args}'\n"
        'while (Get-ScheduledTask -TaskName godot_remote_debug | ? State -eq running) { Start-Sleep -Milliseconds 100 }"\n\n'
        '[preset.1]\n\nname="Linux"\nplatform="Linux"\nexport_path="builds/linux/rpg_game.x86_64"\n\n[preset.1.options]\n\n'
        'ssh_remote_deploy/run_script="#!/usr/bin/env bash\nexport DISPLAY=:0\n'
        'unzip -o -q \\"{temp_dir}/{archive_name}\\" -d \\"{temp_dir}\\"\n\\"{temp_dir}/{exe_name}\\" {cmd_args}"\n'
    )
    return files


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
            "STRUCT001": "error", "STRUCT002": "error", "STRUCT003": "warning",
            "NAME001": "error", "NAME002": "error", "NAME003": "error", "NAME004": "error", "NAME005": "warning",
            "PLACE001": "error",
            "FILE001": "error", "FILE002": "error", "FILE003": "error", "FILE004": "warning",
            "FILE005": "error", "FILE006": "error", "FILE007": "error", "FILE008": "error", "FILE009": "error",
            "MERGE001": "error",
            "REF001": "error", "REF002": "error", "REF003": "error", "REF004": "error",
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

    def test_small_game_as_the_godot_editor_leaves_it_has_nothing_to_report(self):
        """The false-alarm net: a healthy project must give no error, no warning and no note."""
        files = editor_made_game()
        ids = re.findall(r'^\[gd_(?:scene|resource)[^\n]* uid="(uid://[a-z0-9]+)"', "\n".join(
            text for text in files.values() if isinstance(text, str)), re.M)
        self.assertEqual(len(ids), len(set(ids)), "the sample game itself must not reuse an ID")
        for rel, content in files.items():
            self.write(rel, content)
        self.assertEqual([(item.check_id, item.path, item.what) for item in self.findings()], [])
        for args in ((), ("--strict",), ("--quiet",), ("--format", "github")):
            code, output = self.cli(*args)
            self.assertEqual(code, 0, output)
        self.assertIn("RESULT: PASS", self.cli()[1])
        # The same game on a computer where git turned every line ending into the Windows form ...
        for rel, content in files.items():
            if isinstance(content, str):
                self.write(rel, content.replace("\n", "\r\n").encode("utf-8"))
        self.assertEqual([(item.check_id, item.path, item.what) for item in self.findings()], [])
        # ... and freshly downloaded: nothing of what Godot generates is there yet.
        for rel in (".godot", "data/localization/strings.en.translation", "data/localization/strings.de.translation",
                    "builds/windows/rpg_game.exe", "Thumbs.db"):  # fmt: skip
            self.remove(rel)
        self.assertEqual([(item.check_id, item.path, item.what) for item in self.findings()], [])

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


class MalformedLayoutTests(ProjectCase):
    def assert_cannot_run(self, change, fragment):
        self.edit_layout(change)
        code, output = self.cli()
        self.assertEqual(code, 2, output)
        self.assertIn("CANNOT RUN: tools/project_layout.json is broken", output)
        self.assertIn(fragment, output)
        self.assertNotIn("internal error", output)

    def test_allow_must_hold_group_names(self):
        def nested_list(layout):
            layout["folders"].append({"path": "assets/video", "purpose": "x", "allow": [["image"]]})

        def number(layout):
            layout["folders"].append({"path": "assets/video", "purpose": "x", "allow": [3]})

        self.assert_cannot_run(nested_list, '"allow" of folder "assets/video"')
        self.assert_cannot_run(number, '"allow" of folder "assets/video"')

    def test_limits_must_be_real_positive_numbers(self):
        for bad in (float("nan"), float("inf"), 0, -1, "10", True):
            for key in ("warn_file_size_mb", "max_file_size_mb"):
                self.assert_cannot_run(lambda layout, key=key, bad=bad: layout["limits"].update({key: bad}), key)
        self.assert_cannot_run(lambda layout: layout["naming"].update({"max_path_length": float("nan")}), "max_path_length")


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
        self.write(".venv/lib/site.py", "x\n")
        self.write(".godot/imported/a.ctex", b"\x00")
        self.write("android/build/.gdignore", "")
        self.write("android/build/src/Main Activity.java", "x\n")
        self.write("tools/__pycache__/x.pyc", b"\x00")  # inside a folder Godot ignores
        self.write("addons/plugin/node_modules/thing/package.json", "{}\n")  # third-party
        self.assertSilent("STRUCT001")
        self.assertNoProblems()

    def test_tool_folders_without_a_dot_are_reported_where_godot_looks(self):
        self.write("node_modules/thing/Logo Big.PNG", b"not a png")
        self.write("node_modules/thing/package.json", "{}\n")
        self.write("venv/lib/site.py", "x\n")
        self.write("src/core/__pycache__/x.pyc", b"\x00")
        self.assertEqual(sorted(item.path for item in self.found("STRUCT001")), ["node_modules", "venv"])
        item = self.assertFires("STRUCT001", "venv")
        self.assertIn("does not start with a dot", item.what)
        self.assertIn(".venv", item.fix)
        self.assertEqual([item.path for item in self.found("PLACE001")], ["src/core/__pycache__"])
        self.assertSilent("NAME001")  # what is inside is still not judged file by file
        self.assertSilent("NAME002")
        self.assertEqual(self.cli()[0], 1)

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

    def test_struct003_is_a_warning_for_a_missing_layout_folder(self):
        self.remove("assets/sprites/player")
        item = self.assertFires("STRUCT003", "assets/sprites/player", severity="warning")
        self.assertIn("python3 tools/scaffold.py", item.fix)
        self.assertIn("py -3 tools/scaffold.py", item.fix)  # the form that works on Windows
        # the other way out: the folder was removed on purpose
        self.assertIn("tools/project_layout.json", item.fix)
        self.assertIn("Renaming or removing a folder", item.fix)
        # a missing folder cannot break the game, so it never stops a commit
        code, output = self.cli()
        self.assertEqual(code, 0, output)
        self.assertIn("WARNING [STRUCT003] assets/sprites/player", output)
        self.assertNotIn("STRUCT003", self.cli("--quiet")[1])
        self.assertIn("::warning file=assets/sprites/player,title=STRUCT003::", self.cli("--format", "github")[1])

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
        self.write("raw_assets/sprites/WIP Stuff/.gdignore", "")
        self.write("raw_assets/sprites/WIP Stuff/Sketch 1.png", PNG)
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
        self.assertIn("assets/sprites/, assets/tilesets/, assets/backgrounds/, assets/ui/ or assets/branding/", item.fix)
        self.assertIn("picture", item.what)

    def test_place001_script_in_assets_points_at_src(self):
        self.write("assets/sprites/player/player.gd", "extends Node\n")
        item = self.assertFires("PLACE001", "assets/sprites/player/player.gd")
        self.assertIn("under src/", item.fix)
        self.assertIn("script", item.fix)

    def test_place001_loose_file_in_assets_points_at_its_sub_folders(self):
        self.write("assets/hero.png", PNG)
        self.write("assets/boss_battle.ogg", OGG_VORBIS)
        self.write("assets/audio/voice/old_man_hello.ogg", OGG_VORBIS)  # an own sub-folder for sound is fine
        picture = self.assertFires("PLACE001", "assets/hero.png")
        self.assertIn("assets/sprites/", picture.fix)
        self.assertIn("loose", picture.what)
        sound = self.assertFires("PLACE001", "assets/boss_battle.ogg")
        self.assertIn("assets/audio/", sound.fix)
        self.assertSilent("PLACE001", "assets/audio/voice/old_man_hello.ogg")

    def test_place001_new_folder_directly_in_assets_says_how_to_list_it(self):
        self.write("assets/portraits/old_man.png", PNG)
        self.write("assets/portraits/npcs/witch.png", PNG)
        self.write("assets/portraits/notes.psd", b"8BPS\x00\x01")
        for rel in ("assets/portraits/old_man.png", "assets/portraits/npcs/witch.png"):
            item = self.assertFires("PLACE001", rel)
            self.assertIn('its folder "assets/portraits" is not in the project\'s folder plan yet', item.what)
            self.assertNotIn("only holds sub-folders", item.what)
            self.assertIn('add an entry for "assets/portraits" with an "allow" list', item.fix)
            self.assertIn("tools/project_layout.json", item.fix)
            self.assertIn("python3 tools/scaffold.py", item.fix)
            self.assertIn("py -3 tools/scaffold.py", item.fix)
            self.assertIn('"How to add a new folder" in docs/PROJECT_STRUCTURE.md', item.fix)
            self.assertIn("assets/sprites/", item.fix)  # the other way out: a folder that exists already
        # listing the folder does not help a kind of file the game cannot use at all
        self.assertIn("raw_assets/", self.assertFires("PLACE001", "assets/portraits/notes.psd").fix)

        def list_the_folder(layout):
            layout["folders"].append({"path": "assets/portraits", "purpose": "Faces.", "allow": ["image"]})

        self.edit_layout(list_the_folder)  # the advice works
        self.assertSilent("PLACE001", "assets/portraits/old_man.png")
        self.assertSilent("PLACE001", "assets/portraits/npcs/witch.png")

    def test_the_guide_section_named_in_the_advice_exists(self):
        guide = os.path.join(os.path.dirname(TOOLS_DIR), "docs", "PROJECT_STRUCTURE.md")
        if not os.path.isfile(guide):
            self.skipTest("the generated guide is not part of this copy")
        with open(guide, "r", encoding="utf-8") as handle:
            text = handle.read()
        self.assertEqual(vp.STRUCTURE_GUIDE, "docs/PROJECT_STRUCTURE.md")
        self.assertIn("\n## How to add a new folder\n", text)
        self.assertIn("\n## Renaming or removing a folder\n", text)

    def test_place001_names_only_the_folders_meant_for_the_type(self):
        self.write("src/main/level.json", "{}\n")
        self.write("src/main/theme.ogg", OGG_VORBIS)
        self.write("src/main/intro.ogv", b"OggS\x00\x02" + b"\x00" * 40)
        self.write("assets/hero.png", PNG)
        self.write("assets/sprites/player/strings.po", 'msgid ""\nmsgstr ""\n')
        # .json is welcome in data/, merely tolerated in data/localization/ and tests/
        self.assertIn("under data/ - that is where data files live", self.assertFires("PLACE001", "src/main/level.json").fix)
        # a folder is not named next to the folder that contains it (assets/audio/music/ ...)
        self.assertIn("under assets/audio/ - that is where sound files live", self.assertFires("PLACE001", "src/main/theme.ogg").fix)
        self.assertIn("under assets/video/ - that is where video files live", self.assertFires("PLACE001", "src/main/intro.ogv").fix)
        picture = self.assertFires("PLACE001", "assets/hero.png").fix
        self.assertIn("assets/sprites/, assets/tilesets/, assets/backgrounds/, assets/ui/ or assets/branding/", picture)
        self.assertNotIn("assets/fonts/", picture)  # fonts/ and shaders/ only tolerate pictures
        self.assertNotIn("assets/shaders/", picture)
        translation = self.assertFires("PLACE001", "assets/sprites/player/strings.po")
        self.assertIn("a translation file (.po)", translation.what)
        self.assertIn("under data/localization/ - that is where translation files live", translation.fix)

    def test_place001_csv_outside_the_translation_folder_says_why_and_suggests_json(self):
        self.write("data/items/items.csv", "id,name\n1,bow\n")
        self.write("assets/sprites/items/prices.csv", "id,price\n1,5\n")
        self.write("items.csv", "id,name\n1,bow\n")
        self.write("data/localization/strings.csv", "keys,en\nHELLO,Hello\n")
        item = self.assertFires("PLACE001", "data/items/items.csv")
        self.assertIn("Godot treats every .csv file as a translation table", item.what)
        self.assertIn("leaves the .csv itself out of the exported game", item.what)
        self.assertIn("save it as .json instead and keep it in this folder", item.fix)
        self.assertIn("move it into data/localization/", item.fix)
        elsewhere = self.assertFires("PLACE001", "assets/sprites/items/prices.csv")
        self.assertIn("translation table", elsewhere.what)
        self.assertIn("save it as .json instead and put it in data/.", elsewhere.fix)
        loose = self.assertFires("STRUCT002", "items.csv")
        self.assertIn("translation table", loose.what)
        self.assertIn(".json", loose.fix)
        self.assertSilent("PLACE001", "data/localization/strings.csv")

    def test_licence_and_credit_files_may_sit_beside_assets_in_any_letter_case(self):
        """Asset packs ship OFL.txt, LICENSE, Credits.md ...: deleting them would break the licence."""
        for rel in (
            "assets/fonts/OFL.txt",
            "assets/sprites/npcs/LICENSE",
            "assets/sprites/npcs/Credits.md",
            "assets/audio/music/license.txt",
            "assets/audio/sfx/ui/NOTICE.txt",
            "assets/tilesets/overworld/ReadMe.txt",
            "assets/README.MD",
            "src/core/COPYING",
            "data/dialogue/Licence.md",
            "CREDITS.md",
        ):
            self.write(rel, "Made by someone else, used with permission.\n")
        self.write("assets/ui/LICENSE.TXT", "")  # an empty one is not "an empty file Godot cannot load"
        self.assertNoProblems()
        # only the listed names get this treatment
        self.write("assets/fonts/Font Notes.txt", "x\n")
        self.assertFires("NAME001", "assets/fonts/Font Notes.txt")
        self.assertFires("PLACE001", "assets/fonts/Font Notes.txt")
        self.write("Notes.md", "x\n")
        self.assertFires("STRUCT002", "Notes.md")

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

    def test_place001_advice_for_file_types_godot_uses_but_the_layout_does_not(self):
        self.write("assets/ui/main_theme.theme", b"RSRC\x00\x00")
        self.write("assets/sprites/player/player_anims.res", b"RSRC\x00\x00")
        self.write("src/world/overworld/big_map.scn", b"RSRC\x00\x00")
        self.write("assets/sprites/player/hero.bmp", b"BM\x00\x00")
        self.write("assets/sprites/player/hero.tga", b"\x00\x00\x02")
        self.write("assets/sprites/player/notes.xyz", b"x")
        theme = self.assertFires("PLACE001", "assets/ui/main_theme.theme").fix
        self.assertIn(".tres", theme)
        self.assertIn("Do not delete it before", theme)
        self.assertIn(".tres", self.assertFires("PLACE001", "assets/sprites/player/player_anims.res").fix)
        scene = self.assertFires("PLACE001", "src/world/overworld/big_map.scn").fix
        self.assertIn(".tscn", scene)
        self.assertIn("Save Scene As", scene)
        for rel in ("assets/sprites/player/hero.bmp", "assets/sprites/player/hero.tga"):
            fix = self.assertFires("PLACE001", rel).fix
            self.assertIn("PNG", fix)
            self.assertIn("raw_assets/", fix)
            self.assertNotIn("delete", fix)
        unknown = self.assertFires("PLACE001", "assets/sprites/player/notes.xyz").fix
        self.assertIn("raw_assets/", unknown)
        self.assertIn("extension_groups", unknown)
        self.assertNotIn("does not use", unknown)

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

    def test_file002_fires_for_a_png_that_is_cut_off(self):
        self.write("assets/sprites/player/only_signature.png", PNG[:8])
        self.write("assets/sprites/player/half.png", PNG[:40])
        self.write("assets/sprites/player/no_end.png", PNG[:-12])
        self.write("assets/sprites/player/no_header.png", PNG[:8] + png_chunk(b"IDAT", b"x") + png_chunk(b"IEND", b""))
        self.write("assets/sprites/player/whole.png", PNG)
        self.write("assets/sprites/player/with_extra_bytes.png", PNG + b"trailing bytes that picture viewers ignore")
        self.write("raw_assets/reference/half.png", PNG[:40])
        self.write("addons/plugin/half.png", PNG[:40])
        items = dict((item.path, item) for item in self.found("FILE002"))
        self.assertEqual(
            sorted(items),
            [
                "assets/sprites/player/half.png",
                "assets/sprites/player/no_end.png",
                "assets/sprites/player/no_header.png",
                "assets/sprites/player/only_signature.png",
            ],
        )
        self.assertIn("cut off", items["assets/sprites/player/half.png"].what)
        self.assertIn("cut off", items["assets/sprites/player/only_signature.png"].what)
        self.assertIn("damaged", items["assets/sprites/player/no_header.png"].what)
        self.assertIn("download it again", items["assets/sprites/player/half.png"].fix.replace("copy / ", ""))

    def test_file002_fires_for_scene_and_resource_files_without_their_header(self):
        self.write("src/world/overworld/garbage.tscn", "hello, I am not a scene\n")
        self.write("data/items/garbage.tres", '{"name": "bow"}\n')
        self.write("src/world/overworld/headless.tscn", '[node name="Room" type="Node2D"]\n')
        self.write("src/world/overworld/commented.tscn", "; made by hand\n\n[gd_scene format=3]\n")
        self.write("src/world/overworld/with_bom.tscn", b"\xef\xbb\xbf[gd_scene format=3]\n")  # FILE006, not FILE002
        self.write("data/items/bow.tres", '[gd_resource type="Resource" format=3]\n\n[resource]\n')
        self.write("addons/plugin/odd.tscn", "whatever\n")
        self.write("raw_assets/reference/old.tscn", "whatever\n")
        item = self.assertFires("FILE002", "src/world/overworld/garbage.tscn")
        self.assertIn("[gd_scene", item.what)
        self.assertIn("plain text", item.what)
        self.assertIn("git checkout", item.fix)
        self.assertFires("FILE002", "data/items/garbage.tres")
        self.assertFires("FILE002", "src/world/overworld/headless.tscn")
        self.assertEqual(len(self.found("FILE002")), 3)
        self.assertSilent("REF004")  # a file that is no scene at all is reported once

    def test_file009_fires_for_json_godot_cannot_read(self):
        broken = {
            "missing_bracket": ('{"lines": ["hello", "world"]', "ends too early"),
            "missing_comma": ('{\n  "name": "Bow"\n  "price": 5\n}\n', "comma"),
            "missing_quote": ('{\n  "name": "Bow,\n  "price": 5\n}\n', "comma"),
            "never_closed_text": ('["hello]', "never closed"),
            "missing_colon": ('{"name" "Bow"}', "colon"),
            "bare_name": ("{name: 1}", "double quotes"),
            "single_quotes": ("{'name': 1}", "double quotes"),
            "bare_word": ('{"name": Bow}', "not a JSON value"),
            "comment": ('// items\n{"a": 1}', "not a JSON value"),
            "two_commas": ("[1,, 2]", "value is missing"),
            "only_a_comma": ("[,]", "value is missing"),
            "bracket_too_many": ('{"a": 1}}', "more text follows"),
            "bad_backslash": ('["C:\\Users"]', "backslash"),
            "not_a_number": ("[NaN]", "NaN"),
            "number_starting_with_a_dot": ('{"x": .5}', "not a JSON value"),
            "number_with_two_dots": ('{"x": 1.2.3}', "comma"),
            "plus_sign": ("[+1]", "not a JSON value"),
            "only_spaces": ("  \n\n", "no data"),
        }
        for name, (text, _hint) in broken.items():
            self.write("data/dialogue/%s.json" % name, text)
        self.write("data/items/latin1.json", b'{"name": "Caf\xe9"}\n')
        self.write("tests/fixture.json", "{")
        for name, (_text, hint) in sorted(broken.items()):
            item = self.assertFires("FILE009", "data/dialogue/%s.json" % name)
            self.assertIn(hint, item.what, name)
            self.assertIn("not valid JSON", item.what)
        # file, line and column of the place, in the text and in the finding
        item = self.assertFires("FILE009", "data/dialogue/missing_comma.json")
        self.assertEqual(item.line, 3)
        self.assertIn("line 3, column 3:", item.what)
        self.assertIn("comma", item.fix)
        self.assertEqual(self.assertFires("FILE009", "data/items/latin1.json").line, 1)
        self.assertIn("UTF-8", self.assertFires("FILE009", "data/items/latin1.json").what)
        item = self.assertFires("FILE009", "tests/fixture.json")
        self.assertIn("broken on purpose", item.fix)  # the way out for a test that needs a damaged file
        self.assertNotIn("broken on purpose", self.assertFires("FILE009", "data/dialogue/missing_comma.json").fix)
        code, output = self.cli()
        self.assertEqual(code, 1)
        self.assertIn("ERROR [FILE009] data/dialogue/missing_comma.json (line 3)", output)
        self.assertIn("ERROR [FILE009] data/dialogue/missing_comma.json (line 3)", self.cli("--quiet")[1])
        self.assertIn(
            "::error file=data/dialogue/missing_comma.json,title=FILE009::data/dialogue/missing_comma.json (line 3): ",
            self.cli("--format", "github")[1],
        )

    def test_file009_silent_for_json_godot_reads(self):
        good = {
            "object": '{"lines": ["It is dangerous to go alone."], "speaker": "old_man", "count": 3, "ok": true}\n',
            "list": "[1, 2.5, -3e2, null, false]\n",
            "nested": '{"a": {"b": [{"c": "]},"}, []]}, "d": {}}\n',
            "just_text": '"hello"\n',
            "unicode": '{"name": "Caf\u00e9 \u2764", "escaped": "tab\\t quote\\" slash\\/ \\u00e9"}\n',
            # Godot's own reader takes a comma before a closing bracket and line breaks inside a text
            "trailing_commas": '{\n  "items": [\n    "bow",\n    "bomb",\n  ],\n}\n',
            "line_break_in_text": '{"text": "first line\nsecond line"}\n',
            # ... and numbers with zeros in front or nothing on one side of the dot (String::to_float)
            "lenient_numbers": '{"level": 01, "a": 1., "b": -.5, "c": 007.50, "d": [1e-05, 1.e2, -0, 100], "e": "01. -.5"}\n',
            "windows_line_ends": '{\r\n  "a": 1\r\n}\r\n',
        }
        for name, text in good.items():
            self.write("data/dialogue/%s.json" % name, text)
        self.write("data/dialogue/with_bom.json", b'\xef\xbb\xbf{"a": 1}\n')  # Godot skips the mark too
        self.write("data/dialogue/empty.json", "")  # reported once, as an empty file
        # places Godot never loads from, and third-party plugins
        self.write("raw_assets/reference/broken.json", "{")
        self.write("docs/broken.json", "{")
        self.write("addons/plugin/broken.json", "{")
        self.write(".vscode/settings.json", "{ // comments are fine for that program\n}")
        self.assertSilent("FILE009")
        self.assertFires("FILE001", "data/dialogue/empty.json")
        self.assertEqual([item for item in self.findings() if item.severity != "info" and item.check_id != "FILE001"], [])

    def test_json_check_stays_fast_on_broken_files(self):
        started = time.time()
        self.assertIsNotNone(vp.json_problem("[" + '"a\\"",' * 200000 + '"never closed'))
        self.assertIsNotNone(vp.json_problem("[" + "1,\n" * 200000))
        self.assertIsNotNone(vp.json_problem("[" * 200000))
        self.assertIsNone(vp.json_problem("[" + "[1,],\n" * 100000 + "]"))
        self.assertLess(time.time() - started, 20)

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
        """The real limits scaled down 1000 times: 10 / 50 MB in game folders, 50 / 95 MB elsewhere."""

        def change(layout):
            layout["limits"] = {
                "warn_file_size_mb": 0.01,
                "max_file_size_mb": 0.05,
                "godot_ignored_warn_file_size_mb": 0.05,
                "godot_ignored_max_file_size_mb": 0.095,
            }

        self.edit_layout(change)

    def test_file004_fires_for_large_file(self):
        self._small_limits()
        self.write("assets/sprites/player/big.png", PNG + b"\x00" * 20000)
        self.write("raw_assets/audio/master.flp", b"\x00" * 60000)
        item = self.assertFires("FILE004", "assets/sprites/player/big.png")
        self.assertIn("picture", item.fix)
        self.assertFires("FILE004", "raw_assets/audio/master.flp")
        self.assertSilent("FILE005")
        self.assertEqual(self.cli()[0], 0)  # a warning does not fail the check

    def test_file005_fires_for_too_large_file(self):
        self._small_limits()
        self.write("assets/audio/music/huge.wav", WAV + b"\x00" * 60000)
        item = self.assertFires("FILE005", "assets/audio/music/huge.wav")
        self.assertEqual(item.severity, "error")
        self.assertIn(".ogg instead of .wav", item.fix)
        self.assertSilent("FILE004", "assets/audio/music/huge.wav")  # one finding per file

    def test_folders_godot_ignores_have_their_own_higher_size_limits(self):
        """Source files never reach the game: only what GitHub can carry counts (D7)."""
        self._small_limits()
        size_in_game, size_warn, size_error = 30000, 60000, 110000
        self.write("assets/audio/music/theme.wav", WAV + b"\x00" * size_in_game)  # 10 < 30 < 50: warning
        self.write("raw_assets/audio/theme_master.wav", WAV + b"\x00" * size_in_game)  # below 50: fine
        self.write("raw_assets/audio/long_master.wav", WAV + b"\x00" * size_warn)  # 50 < 60 < 95: warning
        self.write("raw_assets/audio/huge_master.wav", WAV + b"\x00" * size_error)  # above 95: error
        self.write("docs/recording.mp4", b"\x00" * size_error)
        self.write(".github/huge.bin", b"\x00" * size_error)
        self.assertFires("FILE004", "assets/audio/music/theme.wav")
        self.assertSilent("FILE004", "raw_assets/audio/theme_master.wav")
        self.assertSilent("FILE005", "raw_assets/audio/theme_master.wav")
        warning = self.assertFires("FILE004", "raw_assets/audio/long_master.wav")
        self.assertIn("more than 0.05 MB", warning.what)
        error = self.assertFires("FILE005", "raw_assets/audio/huge_master.wav")
        self.assertIn("0.095 MB", error.what)
        self.assertFires("FILE005", "docs/recording.mp4")
        self.assertFires("FILE005", ".github/huge.bin")
        for item in (warning, error):
            # advice for a source file, never the advice for a game sound
            self.assertNotIn(".ogg", item.fix)
            self.assertIn("FLAC", item.fix)

    def test_size_limits_for_ignored_folders_default_to_50_and_95_mb(self):
        def no_limits(layout):
            del layout["limits"]

        self.edit_layout(no_limits)
        layout = vp.Layout.load(self.path("tools/project_layout.json"))
        self.assertEqual((layout.warn_size_mb, layout.max_size_mb), (10, 50))
        self.assertEqual((layout.ignored_warn_size_mb, layout.ignored_max_size_mb), (50, 95))
        real = vp.Layout.load(REAL_LAYOUT)
        self.assertEqual((real.ignored_warn_size_mb, real.ignored_max_size_mb), (50, 95))

    def test_file004_file005_silent_for_small_files_and_exported_builds(self):
        self._small_limits()
        self.write("assets/sprites/player/small.png", PNG)
        self.write("raw_assets/sprites/hero.aseprite", b"\x00" * 30000)  # big for the game, fine for a source file
        self.write("builds/windows/game.exe", b"MZ" + b"\x00" * 300000)
        self.write("builds/game.pck", b"GDPC" + b"\x00" * 300000)
        self.write(".godot/imported/big.ctex", b"\x00" * 300000)
        self.assertSilent("FILE004")
        self.assertSilent("FILE005")

    def test_file006_fires_for_invalid_utf8(self):
        self.write("src/core/latin1.tscn", b'[gd_scene format=3]\n\n[node name="Caf\xe9" type="Node"]\n')
        self.write("src/core/utf16.gd", "extends Node\n".encode("utf-16"))
        item = self.assertFires("FILE006", "src/core/latin1.tscn")
        self.assertEqual(item.line, 3)
        self.assertFires("FILE006", "src/core/utf16.gd")

    def test_file006_byte_order_mark_is_an_error_only_where_godot_does_not_skip_it(self):
        bom = b"\xef\xbb\xbf"
        # Godot skips the mark in scripts, shaders, scenes and resources: the game works
        self.write("src/core/with_bom.gd", bom + b"extends Node\n")
        self.write("src/core/with_bom.tscn", bom + b'[gd_scene format=3]\n\n[node name="N" type="Node"]\n')
        self.write("data/items/with_bom.tres", bom + b'[gd_resource type="Resource" format=3]\n\n[resource]\n')
        self.write("assets/shaders/with_bom.gdshader", bom + b"shader_type canvas_item;\n")
        for rel in ("src/core/with_bom.gd", "src/core/with_bom.tscn", "data/items/with_bom.tres", "assets/shaders/with_bom.gdshader"):
            item = self.assertFires("FILE006", rel, severity="warning")
            self.assertIn("BOM", item.what)
            self.assertIn("the game still works", item.what)
            self.assertIn("without BOM", item.fix)
        self.assertIn("gdlint", self.assertFires("FILE006", "src/core/with_bom.gd", severity="warning").what)
        code, output = self.cli()
        self.assertEqual(code, 0, output)  # nothing here can break the game, so nothing stops a commit
        self.assertIn("WARNING [FILE006] src/core/with_bom.gd", output)
        # ... but not in settings files: there the first line is read wrongly and its setting is lost
        with open(self.path("project.godot"), "rb") as handle:
            project_file = handle.read()
        self.write("project.godot", bom + project_file)
        self.write("export_presets.cfg", bom + b'[preset.0]\n\nname="Linux"\n')
        self.write("icon.svg.import", bom + ICON_IMPORT.encode("utf-8"))
        for rel in ("project.godot", "export_presets.cfg", "icon.svg.import"):
            item = self.assertFires("FILE006", rel, severity="error")
            self.assertIn("is lost", item.what)
        self.assertEqual(self.cli()[0], 1)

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

    def test_ref001_hint_for_paths_that_only_exist_while_the_game_runs(self):
        """Files the game writes belong in user://, and a comment marker is only ever offered in a
        form that cannot damage the file: "#" in scripts, "//" in shaders, nothing anywhere else."""
        rel = self.gd('var save := FileAccess.open("res://data/save_slot_1.json", FileAccess.WRITE)\n')
        self.write(
            "src/core/broken_scene.tscn",
            '[gd_scene format=3]\n\n[node name="N" type="Node"]\nmetadata/save_file = "res://saves/slot_1.json"\n',
        )
        self.write("assets/shaders/broken.gdshader", 'shader_type canvas_item;\n#include "res://assets/shaders/gone.gdshaderinc"\n')
        self.write("data/items/broken.tres", '[gd_resource type="Resource" format=3]\n\n[resource]\nicon_path = "res://assets/ui/icons/gone.png"\n')
        self.write("export_presets.cfg", '[preset.0]\n\nname="Linux"\ncustom_template/debug="res://gone_template.zip"\n')
        self.write(
            "project.godot",
            project_godot(extra='\n[gui]\n\ntheme/custom="res://assets/ui/gone_theme.tres"\n'),
        )
        script_fix = self.assertFires("REF001", rel).fix
        self.assertIn('"user://"', script_fix)
        self.assertIn('never in "res://"', script_fix)
        self.assertIn('"# validator:ignore"', script_fix)
        shader_fix = self.assertFires("REF001", "assets/shaders/broken.gdshader").fix
        self.assertIn('"// validator:ignore"', shader_fix)
        self.assertNotIn("# validator:ignore", shader_fix)
        self.assertNotIn("user://", shader_fix)  # a shader never names a file the game writes
        for other in ("project.godot", "src/core/broken_scene.tscn", "data/items/broken.tres", "export_presets.cfg"):
            fix = self.assertFires("REF001", other).fix
            # a "#" (or any other comment) in these files damages them or is dropped by the editor
            self.assertNotIn("validator:ignore", fix, other)
            self.assertIn('"user://"', fix, other)

    def test_validator_ignore_works_as_a_shader_comment(self):
        """Godot strips // comments before it reads #include lines, so the marker is safe there."""
        self.write(
            "assets/shaders/water.gdshader",
            "shader_type canvas_item;\n"
            '#include "res://assets/shaders/gone_a.gdshaderinc"\n'
            '#include "res://assets/shaders/gone_b.gdshaderinc" // validator:ignore\n'
            '#include "res://assets/shaders/gone_c.gdshaderinc" /* validator:ignore */\n',
        )
        self.assertEqual([item.line for item in self.found("REF001", "assets/shaders/water.gdshader")], [2])

    def test_ref001_fires_for_paths_into_folders_godot_ignores(self):
        self.write("raw_assets/reference/hero.svg", SVG)
        self.write("docs/helper.gd", "extends Node\n")
        self.write("assets/sprites/player/wip/.gdignore", "")
        self.write("assets/sprites/player/wip/sketch.png", PNG)
        rel = self.gd(
            'const A := preload("res://raw_assets/reference/hero.svg")\n'
            'const B := preload("res://docs/helper.gd")\n'
            'const C := preload("res://assets/sprites/player/wip/sketch.png")\n'
            'const D := "res://tools/"\n'
            'const E := "res://.godot-version"\n'
            'const F := "res://raw_assets/reference/hero.svg"  # validator:ignore\n'
            'const G := "res://.godot/imported/x.ctex"\n'
            'const H := "res://builds/web/index.html"\n'
        )
        self.write(
            "src/core/hidden_scene.tscn",
            '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://docs/helper.gd" id="1_h"]\n',
        )
        items = dict((item.line, item) for item in self.found("REF001", rel))
        self.assertEqual(sorted(items), [3, 4, 5, 6, 7])
        self.assertIn('Godot ignores the folder "raw_assets/"', items[3].what)
        self.assertIn('"assets/sprites/player/wip/"', items[5].what)
        self.assertIn("starts with a dot", items[7].what)
        self.assertIn("assets/", items[3].fix)
        self.assertNotIn("addons/", items[3].fix)
        self.assertEqual(self.assertFires("REF001", "src/core/hidden_scene.tscn").line, 3)

    def test_paths_godot_reads_only_while_exporting_may_sit_in_ignored_folders(self):
        """The icon of the .exe and a web page template are read from disk by the editor, never by the game."""
        self.write("raw_assets/ui/game_icon.ico", b"\x00\x00\x01\x00" + b"\x00" * 32)
        self.write("tools/web/shell.html", "<html></html>\n")
        presets = (
            '[preset.0]\n\nname="Windows Desktop"\nplatform="Windows Desktop"\n\n[preset.0.options]\n\n'
            'application/icon="res://raw_assets/ui/game_icon.ico"\nhtml/custom_html_shell="res://tools/web/shell.html"\n'
        )
        self.write("export_presets.cfg", presets)
        self.write(
            "project.godot",
            project_godot().replace(
                'config/name="Test Game"',
                'config/name="Test Game"\nconfig/windows_native_icon="res://raw_assets/ui/game_icon.ico"',
            ),
        )
        self.assertSilent("REF001")
        self.assertNoProblems()
        # the file must still be there ...
        self.write("export_presets.cfg", presets.replace("game_icon.ico", "gone.ico"))
        self.assertIn("gone.ico", self.assertFires("REF001", "export_presets.cfg").what)
        self.write("export_presets.cfg", presets)
        # ... and what the running game loads may still not sit in an ignored folder
        self.write("raw_assets/ui/icon.svg", SVG)
        self.write("project.godot", project_godot(icon='"res://raw_assets/ui/icon.svg"'))
        self.assertFires("PROJ001", "project.godot")
        self.write("project.godot", project_godot(extra='\n[gui]\n\ntheme/custom="res://raw_assets/ui/icon.svg"\n'))
        self.assertIn("Godot ignores the folder", self.assertFires("REF001", "project.godot").what)

    def _player_files(self):
        self.write("src/entities/player/player.gd", "extends CharacterBody2D\n")
        self.write("src/resources/item_data.gd", "class_name ItemData\nextends Resource\n")
        self.write("src/components/hitbox.tscn", '[gd_scene format=3]\n\n[node name="Hitbox" type="Area2D"]\n')
        self.write("assets/sprites/player/player_walk.png", PNG)

    def test_ref004_silent_for_files_as_the_godot_editor_saves_them(self):
        self._player_files()
        self.write("src/entities/player/player.tscn", EDITOR_SCENE)
        crlf = EDITOR_SCENE.replace("uid://b6x8v0h3k2m1n", "uid://b6x8v0h3k2crlf").replace("\n", "\r\n")
        self.write("src/entities/player/player_crlf.tscn", crlf.encode("utf-8"))  # checked out on Windows
        self.write("data/items/bow.tres", EDITOR_RESOURCE)
        self.write("src/entities/objects/chest.tscn", GODOT3_SCENE)
        self.write(
            "src/entities/objects/sign.tscn",  # hand-written, minimal: no uid, a number id used as text
            '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://src/entities/player/player.gd" id=7]\n\n'
            '[node name="Sign" type="Node2D"]\nscript = ExtResource("7")\n',
        )
        self.assertSilent("REF004")
        self.assertSilent("FILE002")
        self.assertNoProblems()

    def test_ref004_fires_for_ids_that_are_not_declared(self):
        self._player_files()
        self.write(
            "src/world/overworld/room.tscn",
            "[gd_scene format=3]\n\n"
            '[ext_resource type="Script" path="res://src/entities/player/player.gd" id="1_main"]\n\n'
            '[sub_resource type="RectangleShape2D" id="shape_1"]\n\n'
            '[node name="Room" type="Node2D"]\n'
            'script = ExtResource("1_main")\n'
            'other = ExtResource("1_missing")\n'
            'shape = SubResource("shape_1")\n'
            'texture = SubResource("nope")\n'
            'note = "ExtResource(\\"in_text\\") is only text"\n'
            'wrong_kind = SubResource("1_main")\n'
            'many = [ExtResource("1_main"), ExtResource("2_gone"), ExtResource("2_gone")]\n\n'
            '[node name="Child" parent="." instance=ExtResource("3_gone")]\n',
        )
        self.write("src/entities/objects/chest.tscn", GODOT3_SCENE.replace("SubResource( 1 )", "SubResource( 2 )"))
        self.write("data/items/bow.tres", EDITOR_RESOURCE.replace('id="2_fghij"]', 'id="2_other"]'))
        self.write("addons/plugin/broken.tscn", '[gd_scene format=3]\n\n[node name="A" type="Node"]\nscript = ExtResource("1")\n')
        self.write("raw_assets/reference/broken.tscn", '[gd_scene format=3]\n\n[node name="A" type="Node"]\nscript = ExtResource("1")\n')
        items = dict((item.line, item) for item in self.found("REF004", "src/world/overworld/room.tscn"))
        self.assertEqual(sorted(items), [9, 11, 13, 14, 16])  # "2_gone" is reported once
        self.assertIn('ExtResource("1_missing")', items[9].what)
        self.assertIn("[ext_resource ...]", items[9].what)
        self.assertIn("Godot cannot load", items[9].what)
        self.assertIn('SubResource("nope")', items[11].what)
        self.assertIn('SubResource("1_main")', items[13].what)  # an id of the other kind does not count
        self.assertIn("2_gone", items[14].what)
        self.assertIn("3_gone", items[16].what)
        self.assertEqual(self.assertFires("REF004", "src/entities/objects/chest.tscn").line, 12)
        self.assertEqual(self.assertFires("REF004", "data/items/bow.tres").line, 9)
        self.assertEqual(len(self.found("REF004")), 7)  # nothing for the plugin and the reference folder
        code, output = self.cli()
        self.assertEqual(code, 1)
        self.assertIn("ERROR [REF004] src/world/overworld/room.tscn (line 9)", output)
        self.assertIn("::error file=src/world/overworld/room.tscn,title=REF004::", self.cli("--format", "github")[1])

    def test_ref004_fires_for_an_id_that_is_declared_twice(self):
        self._player_files()
        self.write(
            "src/world/overworld/room.tscn",
            "[gd_scene format=3]\n\n"
            '[ext_resource type="Script" path="res://src/entities/player/player.gd" id="1_a"]\n'
            '[ext_resource type="Texture2D" path="res://assets/sprites/player/player_walk.png" id="1_a"]\n\n'
            '[sub_resource type="RectangleShape2D" id="shape"]\n\n'
            '[sub_resource type="CircleShape2D" id="shape"]\n\n'
            '[sub_resource type="CircleShape2D" id="1_a"]\n\n'  # same text as an ext_resource id: allowed
            '[node name="Room" type="Node2D"]\n'
            'script = ExtResource("1_a")\n'
            'shape = SubResource("shape")\n',
        )
        items = dict((item.line, item) for item in self.found("REF004", "src/world/overworld/room.tscn"))
        self.assertEqual(sorted(items), [4, 8])
        self.assertIn("Lines 3 and 4 both start with [ext_resource ...]", items[4].what)
        self.assertIn('id="1_a"', items[4].what)
        self.assertIn("Lines 6 and 8 both start with [sub_resource ...]", items[8].what)
        self.assertIn('SubResource("shape")', items[8].fix)

    def test_ref004_stays_fast_on_a_huge_scene(self):
        self._player_files()
        count = 20000
        parts = ["[gd_scene format=3]\n\n"]
        parts += ['[sub_resource type="AtlasTexture" id="AtlasTexture_%05d"]\n\n' % number for number in range(count)]
        parts.append('[node name="Room" type="Node2D"]\n')
        parts += ['metadata/frame_%d = SubResource("AtlasTexture_%05d")\n' % (number, number + 1) for number in range(count)]
        parts += ['metadata/gone_%d = ExtResource("%d_gone")\n' % (number, number) for number in range(count)]
        self.write("src/world/overworld/room.tscn", "".join(parts))
        started = time.time()
        items = self.found("REF004", "src/world/overworld/room.tscn")
        self.assertLess(time.time() - started, 20)
        self.assertEqual(len(items), count + 1)
        self.assertEqual(items[0].line, 3 * count + 3)  # the last frame uses a sub-resource that is not there
        self.assertEqual(items[-1].line, 4 * count + 3)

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

    def test_ref001_silent_for_sentences_that_start_with_res(self):
        self.gd(
            'const A := "res:// is the folder of the game"\n'
            'const B := "res://data/items/ holds the items"\n'
            "const C := 'res:// and user:// are two different places'\n"
            'const D := "res://src/main/ "\n'
            'const E := "res://src/main/main.gd was not found"\n'
            'const F := "res://src/main is where the game starts"\n'
            'const OLD := "res://saves/ is where version 1 kept them"\n'  # no name starts with a blank
        )
        self.write(
            "src/ui/hud/help.tscn",
            '[gd_scene format=3]\n\n[node name="Help" type="Label"]\ntext = "res:// means: inside the project"\n',
        )
        self.assertSilent("REF001")
        self.assertNoProblems()
        # a path that merely has a blank inside a name is still a path
        self.write("assets/sprites/player/player_walk.png", PNG)
        rel = self.gd(
            'const G := preload("res://assets/sprites/player/Player Walk.png")\n'
            'const H := preload("res://assets/sprites/player/player walk.png")\n',
            "src/core/blank.gd",
        )
        self.assertEqual(sorted(item.line for item in self.found("REF001", rel)), [3, 4])
        self.assertIn("Player Walk.png", self.assertFires("REF001", rel).what)

    def test_ref001_understands_translation_remaps_of_the_project_settings(self):
        """Project Settings > Localization > Remaps stores "res://file_de.png:de" (path, colon, language)."""
        self.write("assets/ui/menus/title_logo.png", PNG)
        self.write("assets/ui/menus/title_logo_de.png", PNG)

        def remaps(*values):
            return project_godot(
                extra=(
                    "\n[internationalization]\n\nlocale/translation_remaps={\n"
                    '"res://assets/ui/menus/title_logo.png": PackedStringArray(%s)\n}\n'
                    % ", ".join('"%s"' % value for value in values)
                )
            )

        self.write("project.godot", remaps("res://assets/ui/menus/title_logo_de.png:de", "res://assets/ui/menus/title_logo_de.png:de_AT"))
        self.assertSilent("REF001")
        self.assertNoProblems()
        # the file behind a remap is still checked
        self.write("project.godot", remaps("res://assets/ui/menus/title_logo_fr.png:fr"))
        item = self.assertFires("REF001", "project.godot")
        self.assertIn("res://assets/ui/menus/title_logo_fr.png:fr", item.what)
        # and the ":language" ending means nothing anywhere else
        rel = self.gd('const LOGO := "res://assets/ui/menus/title_logo_de.png:de"\n')
        self.assertFires("REF001", rel)

    def test_many_strings_on_one_line_are_checked_quickly(self):
        # Godot writes PackedStringArray(...) on a single line. Before the fix the time grew with the
        # square of the number of strings (120000 strings: 72 seconds instead of a fraction of one).
        words = ", ".join('"word_%06d"' % number for number in range(120000))
        self.write(
            "data/dialogue/word_list.tres",
            '[gd_resource type="Resource" format=3]\n\n[resource]\nwords = PackedStringArray(%s)\n'
            'first = "res://gone_1.png"\nsecond = "res://gone_2.png" ; validator:ignore\n' % words,
        )
        started = time.time()
        lines = [item.line for item in self.found("REF001", "data/dialogue/word_list.tres")]
        # about half a second here, more than a minute before the fix: 20 s is safe on a slow machine
        self.assertLess(time.time() - started, 20.0)
        self.assertEqual(lines, [5])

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

    def test_uid001_never_guesses_which_file_is_the_copy(self):
        """Sorting puts "player - Copy.tscn" (a typical file-manager copy) before the original: the
        advice must not name either file as the one to change, or the original would lose its ID."""
        header = '[gd_scene format=3 uid="uid://dup0copy00000"]\n'
        self.write("src/entities/player/player.tscn", header)
        self.write("src/entities/player/player - Copy.tscn", header)
        item = self.found("UID001")[0]
        self.assertIn("the copy (the one made last)", item.fix)
        self.assertIn("Leave the original alone", item.fix)
        self.assertNotIn("player.tscn", item.fix)
        self.assertNotIn("player - Copy.tscn", item.fix)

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


class BehaviourPinTests(ProjectCase):
    """Behaviours that once could be broken without any other test noticing."""

    def test_ignore_marker_works_on_ext_resource_lines(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("assets/sprites/player/hero.png.import", png_import("uid://hero0png00000", "assets/sprites/player/hero.png"))
        scene = (
            "[gd_scene format=3]\n\n"
            '[ext_resource type="Script" path="made_at_runtime.gd" id="1_r"]%s\n'
            '[ext_resource type="Texture2D" uid="uid://hero0png00000" path="res://assets/sprites/player/old.png" id="2_s"]%s\n'
        )
        self.write("src/world/caves/room.tscn", scene % ("", ""))
        self.assertFires("REF001", "src/world/caves/room.tscn")
        self.assertFires("UID002", "src/world/caves/room.tscn")
        self.write("src/world/caves/room.tscn", scene % (" ; validator:ignore", " ; validator:ignore"))
        self.assertNoProblems()

    def test_ignore_marker_works_on_project_file_targets(self):
        text = project_godot(
            main_scene='"res://src/main/made_later.tscn"%s',
            icon='"res://made_later.svg"%s',
            extra='\n[autoload]\n\nGameState="*res://src/autoload/made_later.gd"%s\n',
        )
        self.write("project.godot", text % ("", "", ""))
        self.assertEqual(len(self.found("PROJ001")), 3)
        self.write("project.godot", text % ((" ; validator:ignore",) * 3))
        self.assertNoProblems()

    def test_merge001_needs_exactly_seven_marker_characters(self):
        self.write("docs/notes.txt", "<" * 8 + " a long arrow\n" + ">" * 12 + "\n" + "<" * 7 + "x\n" + ">" * 7 + "-\n")
        self.write("src/core/banner.gd", 'extends Node\n\nconst BANNER := """\n%s\n%s welcome\n"""\n' % ("<" * 20, ">" * 9))
        self.assertSilent("MERGE001")
        self.write("docs/bare.txt", "a\n" + "<" * 7 + "\nb\n")  # a marker without a branch name
        self.assertEqual(self.assertFires("MERGE001", "docs/bare.txt").line, 2)

    def test_proj001_checks_the_autoload_prepend_section_too(self):
        self.write(
            "project.godot",
            project_godot(extra='\n[autoload_prepend]\n\nEarly="*res://src/autoload/early.gd"\n'),
        )
        self.assertIn('autoload "Early"', self.assertFires("PROJ001", "project.godot").what)
        self.write("src/autoload/early.gd", "extends Node\n")
        self.assertNoProblems()

    def test_ref001_path_ending_in_a_slash_must_be_a_real_folder(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.write(
            "src/core/refs.gd",
            "extends Node\n\n"
            'const A := "res://assets/spr/"\n'  # only the beginning of a folder name
            'const B := "res://assets/sprites/player/hero.png/"\n'  # a file, not a folder
            'const C := "res://assets/sprites/"\n'
            'const D := "res://assets/spr"\n',  # no slash: a prefix used to build paths is fine
        )
        self.assertEqual(sorted(item.line for item in self.found("REF001", "src/core/refs.gd")), [3, 4])

    def test_ids_inside_folders_godot_ignores_do_not_count(self):
        self.write("src/core/a.gd", "extends Node\n")
        self.write("src/core/a.gd.uid", "uid://same0id0twice\n")
        self.write("raw_assets/reference/a.gd", "extends Node\n")  # an old copy kept for reference
        self.write("raw_assets/reference/a.gd.uid", "uid://same0id0twice\n")
        self.write("raw_assets/reference/old_room.tscn", '[gd_scene format=3 uid="uid://only0in0raw000"]\n')
        self.write(
            "src/world/caves/room.tscn",
            "[gd_scene format=3]\n\n"
            '[ext_resource type="PackedScene" uid="uid://only0in0raw000" path="res://src/main/main.tscn" id="1_m"]\n',
        )
        self.assertSilent("UID001")
        self.assertSilent("UID002")  # Godot does not know that ID, so it loads the path
        self.assertNoProblems()

    def test_import_file_id_is_only_read_from_its_first_section(self):
        self.write("assets/sprites/player/a.png", PNG)
        self.write("assets/sprites/player/a.png.import", png_import("uid://first0png0000", "assets/sprites/player/a.png"))
        self.write("assets/sprites/player/b.png", PNG)
        self.write(
            "assets/sprites/player/b.png.import",
            '[remap]\n\nimporter="keep"\n\n[deps]\n\nsource_file="res://assets/sprites/player/b.png"\n\n'
            '[params]\n\nuid="uid://first0png0000"\n',
        )
        self.assertSilent("UID001")
        self.assertNoProblems()

    def test_windows_line_endings_give_the_same_findings(self):
        files = {
            "src/core/refs.gd": 'extends Node\n\nconst A := preload("res://gone.png")\nconst B := "C:/Users/me/x.png"\n',
            "src/core/two.gd": "class_name Main\nextends Node\n",
            "src/core/three.gd": "class_name Main\nextends Node\n",
            "src/core/conflict.gd": "extends Node\n" + "<" * 7 + "\nvar a := 1\n" + "=" * 7 + "\nvar a := 2\n" + ">" * 7 + "\n",
            "src/core/helper.gd.uid": "uid://helper0gd0000\n",
            "src/world/caves/a.tscn": '[gd_scene format=3 uid="uid://dup0scene0000"]\n\n[node name="A" type="Node"]\n',
            "src/world/caves/b.tscn": (
                '[gd_scene format=3 uid="uid://dup0scene0000"]\n\n'
                '[ext_resource type="Script" path="res://src/core/gone.gd" id="1_g"]\n\n'
                '[node name="B" type="Node"]\nscript = ExtResource("1_g")\n'
            ),
            "project.godot": project_godot(
                main_scene='"res://src/main/gone.tscn"',
                extra='\n[autoload]\n\nGameState="*res://src/autoload/gone.gd"\n\n[gui]\n\ntheme/custom="res://gone.tres"\n',
            ),
        }

        def summary(newline):
            for rel, text in files.items():
                self.write(rel, text.replace("\n", newline).encode("utf-8"))
            return sorted((item.check_id, item.path, item.line, item.what) for item in self.findings())

        unix = summary("\n")
        self.assertEqual(summary("\r\n"), unix)
        found = set(check_id for check_id, _path, _line, _what in unix)
        for check_id in ("REF001", "REF003", "CLASS001", "MERGE001", "UID001", "SIDE001", "PROJ001"):
            self.assertIn(check_id, found)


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

    def test_class001_fires_when_class_name_equals_an_autoload_name(self):
        self.write("src/autoload/game_state.gd", "class_name GameState\nextends Node\n")
        self.write("src/autoload/audio.gd", "class_name AudioPlayer\nextends Node\n")
        self.write("src/autoload/events.gd", "class_name Events\nextends Node\n")
        self.write(
            "project.godot",
            project_godot(
                extra='\n[autoload]\n\nGameState="*res://src/autoload/game_state.gd"\n'
                'Audio="*res://src/autoload/audio.gd"\nEvents="res://src/autoload/events.gd"\n'
            ),
        )
        items = self.found("CLASS001")
        self.assertEqual([(item.path, item.line) for item in items], [("src/autoload/game_state.gd", 1)])
        self.assertIn("autoload", items[0].what)
        self.assertIn("class_name GameState", items[0].fix)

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

    def test_proj001_fires_for_uid_that_no_file_declares(self):
        self.write(
            "project.godot",
            project_godot(
                main_scene='"uid://nobody0has0it"',
                extra='\n[autoload]\n\nGameState="*uid://alsonobody000"\n',
            ),
        )
        whats = [item.what for item in self.found("PROJ001", "project.godot")]
        self.assertEqual(len(whats), 2, whats)
        self.assertTrue(any("main scene" in what and "uid://nobody0has0it" in what for what in whats))
        self.assertTrue(any('autoload "GameState"' in what and "uid://alsonobody000" in what for what in whats))
        self.assertEqual(self.assertFires("PROJ001", "project.godot").severity, "error")
        self.assertEqual(self.cli()[0], 1)
        self.assertIn("ERROR [PROJ001]", self.cli("--quiet")[1])

    def test_proj001_fires_for_targets_in_folders_godot_ignores(self):
        self.write("docs/helper.gd", "extends Node\n")
        self.write("raw_assets/reference/title.tscn", "[gd_scene format=3]\n")
        self.write(
            "project.godot",
            project_godot(
                main_scene='"res://raw_assets/reference/title.tscn"',
                extra='\n[autoload]\n\nHelper="*res://docs/helper.gd"\n',
            ),
        )
        whats = [item.what for item in self.found("PROJ001")]
        self.assertEqual(len(whats), 2, whats)
        self.assertTrue(any("main scene" in what and '"raw_assets/"' in what for what in whats))
        self.assertTrue(any('autoload "Helper"' in what and '"docs/"' in what for what in whats))
        self.assertSilent("REF001")  # reported once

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
        problems = sorted((item.check_id, item.path) for item in findings if item.severity != "info")
        self.assertEqual(
            problems,
            [("FILE007", "assets/sprites/player/linked_folder"), ("FILE007", "src/core/linked.gd")],
        )

    def test_file007_fires_for_every_symbolic_link(self):
        self.write("raw_assets/reference/hero.svg", SVG)
        try:
            os.symlink(os.path.join("..", "..", "..", "raw_assets", "reference", "hero.svg"), self.path("assets/sprites/player/hero.svg"))
            os.symlink("nowhere.png", self.path("assets/sprites/player/broken.png"))
            os.symlink(os.path.join("..", "..", "raw_assets", "reference"), self.path("assets/sprites/shared"))
            os.symlink("design.md", self.path("docs/latest.md"))
            os.makedirs(self.path("builds/web"))
            os.symlink("index.html", self.path("builds/web/latest.html"))
        except (OSError, NotImplementedError, AttributeError):
            self.skipTest("symbolic links are not available here")
        self.write("src/core/uses_links.gd", 'extends Node\nconst A := preload("res://assets/sprites/player/broken.png")\n')
        items = dict((item.path, item) for item in self.found("FILE007"))
        self.assertEqual(
            sorted(items),
            ["assets/sprites/player/broken.png", "assets/sprites/player/hero.svg", "assets/sprites/shared", "docs/latest.md"],
        )
        self.assertIn("real file", items["assets/sprites/player/hero.svg"].what)
        self.assertIn("raw_assets/reference/hero.svg", items["assets/sprites/player/hero.svg"].what)
        self.assertIn("missing or lies outside", items["assets/sprites/player/broken.png"].what)
        self.assertIn("real folder", items["assets/sprites/shared"].what)
        self.assertIn("real copy", items["assets/sprites/shared"].fix)
        self.assertEqual(self.cli()[0], 1)

    def test_file007_silent_without_links(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.assertSilent("FILE007")

    def test_nested_godot_project_is_reported_once_and_not_looked_into(self):
        self.write("addons/plugin/demo/project.godot", "config_version=5\n")
        self.write("addons/plugin/docs/.gdignore", "")
        self.write("src/core/Demo Project/project.godot", "config_version=5\n")
        self.write("src/core/Demo Project/Bad Name.gd", 'const A := preload("res://gone.png")\n')
        self.write("src/core/Demo Project/deeper/project.godot", "config_version=5\n")
        problems = [item for item in self.findings() if item.severity != "info"]
        self.assertEqual([(item.check_id, item.path) for item in problems], [("PLACE001", "src/core/Demo Project/project.godot")])
        self.assertIn("second Godot project", problems[0].what)
        self.assertIn("Delete", problems[0].fix)

    def test_stray_gdignore_is_reported_wherever_godot_should_look(self):
        self.write("src/main/.gdignore", "")  # a layout folder
        self.write("src/entities/player/states/.gdignore", "")  # the user's own sub-folder
        self.write("src/entities/player/states/Bad Name.gd", "class_name Main\n" + CONFLICT_START + "\n")
        self.write("src/entities/player/states/deeper/.gdignore", "")  # already hidden by the folder above
        self.write("raw_assets/sprites/wip/.gdignore", "")  # Godot ignores raw_assets/ anyway
        self.write(".github/.gdignore", "")
        paths = sorted(item.path for item in self.found("PLACE001"))
        self.assertEqual(paths, ["src/entities/player/states/.gdignore", "src/main/.gdignore"])
        item = self.assertFires("PLACE001", "src/main/.gdignore")
        self.assertIn('skip the whole folder "src/main/"', item.what)
        self.assertIn("raw_assets/", item.fix)
        self.assertEqual(self.cli()[0], 1)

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


    def test_file008_fires_for_files_that_cannot_be_read(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.write("assets/sprites/player/other.png", PNG)
        self.write("src/core/broken_ref.gd", 'extends Node\nconst GONE := preload("res://gone.png")\n')
        locked = [self.path(rel) for rel in ("assets/sprites/player/hero.png", "src/core/broken_ref.gd", "src/main/main.tscn")]
        real_open = open

        def locking_open(file, *args, **kwargs):
            if os.path.abspath(str(file)) in locked:
                raise PermissionError(13, "Permission denied")
            return real_open(file, *args, **kwargs)

        vp.open = locking_open  # module-level name shadows the builtin inside the validator only
        try:
            findings = vp.validate(self.root)[1]
        finally:
            del vp.open
        problems = sorted((item.check_id, item.path) for item in findings if item.severity != "info")
        self.assertEqual(
            problems,
            [
                ("FILE008", "assets/sprites/player/hero.png"),
                ("FILE008", "src/core/broken_ref.gd"),
                ("FILE008", "src/main/main.tscn"),
            ],
        )
        item = [item for item in findings if item.check_id == "FILE008"][0]
        self.assertIn("Permission denied", item.what)
        self.assertIn("Close the program", item.fix)

    def test_file008_silent_when_everything_can_be_read(self):
        self.write("assets/sprites/player/hero.png", PNG)
        self.assertSilent("FILE008")
        self.remove("project.godot")
        self.assertSilent("FILE008")  # a missing project file is PROJ001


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

    def test_a_quote_that_is_never_closed_swallows_the_rest_like_godot_does(self):
        source = 'var a = "fine"\nvar b = "never closed\nvar c = "x"  # more\nclass_name Late\n'
        strings, code = vp.tokenize(source, vp.GDSCRIPT_TOKEN_RE)
        self.assertEqual(strings[0], (1, "fine"))
        self.assertEqual(code.count("\n"), source.count("\n"))  # line numbers survive
        strings, code = vp.tokenize('var a = "fine"\nvar b = \'never closed\nclass_name Late\n', vp.GDSCRIPT_TOKEN_RE)
        self.assertEqual(strings, [(1, "fine")])
        self.assertNotIn("Late", code)
        strings, code = vp.tokenize('a = "fine"\nb = "never closed\nc = 1\n', vp.GODOT_TEXT_TOKEN_RE)
        self.assertEqual(strings, [(1, "fine")])
        self.assertNotIn("c = 1", code)

    def test_tokenizers_stay_fast_on_broken_files(self):
        # Before the fix this took minutes: every escaped quote rescanned the rest of the file.
        started = time.time()
        vp.tokenize('extends Node\nvar s := """' + 'a\\"' * 40000 + "\n", vp.GDSCRIPT_TOKEN_RE)
        vp.tokenize("extends Node\nvar s := " + "'" * 3 + "a\\'" * 40000 + "\n", vp.GDSCRIPT_TOKEN_RE)
        vp.tokenize('[resource]\ntext = "' + 'a\\"' * 40000 + "\n", vp.GODOT_TEXT_TOKEN_RE)
        vp.tokenize("shader_type canvas_item;\n" + "/* never closed " * 40000, vp.SHADER_TOKEN_RE)
        vp.tokenize('#include "' + 'a\\"' * 40000 + "\n", vp.SHADER_TOKEN_RE)
        # well under a second here; 20 s is safe on a slow machine and far below the old minutes
        self.assertLess(time.time() - started, 20.0)

    def test_shader_comment_or_quote_that_is_never_closed(self):
        source = 'shader_type canvas_item;\n#include "res://a.gdshaderinc"\n#include "res://never_closed\n#include "res://b.gdshaderinc"\n'
        self.assertEqual(
            self.strings(source, vp.SHADER_TOKEN_RE), [(2, "res://a.gdshaderinc"), (4, "res://b.gdshaderinc")]
        )
        source = '#include "res://a.gdshaderinc"\n/* never closed\n#include "res://b.gdshaderinc"\n'
        strings, code = vp.tokenize(source, vp.SHADER_TOKEN_RE)
        self.assertEqual(strings, [(1, "res://a.gdshaderinc")])
        self.assertEqual(code.count("\n"), source.count("\n"))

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

        class ClosedPipeOnWindows(io.StringIO):
            def write(self, text):
                raise OSError(22, "Invalid argument")

        def run(stream, *args):
            with contextlib.redirect_stdout(stream), contextlib.redirect_stderr(io.StringIO()) as errors:
                code = vp.main(["--root", self.root] + list(args))
            self.assertEqual(errors.getvalue(), "")
            return code

        streams = (ClosedPipe, ClosedPipeOnWindows, lambda: None)  # None: started without any console
        for make_stream in streams:
            self.assertEqual(run(make_stream()), 0)
        self.write("assets/sprites/player/Player Walk.png", PNG)
        for make_stream in streams:
            self.assertEqual(run(make_stream()), 1)
        # "cannot run" keeps its own exit code as well
        self.write("tools/project_layout.json", "{bad")
        for make_stream in streams:
            for args in ((), ("--format", "github")):
                self.assertEqual(run(make_stream(), *args), 2)

    def test_real_closed_pipe_keeps_the_exit_code_and_prints_no_traceback(self):
        def run(*options):
            process = subprocess.Popen(
                [sys.executable] + list(options) + [SCRIPT, "--root", self.root],
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
            )
            process.stdout.close()  # the reader is gone before the first line is printed
            errors = process.stderr.read().decode("utf-8", "replace")
            process.stderr.close()
            return process.wait(), errors

        for options in ((), ("-u",)):  # buffered and unbuffered output fail at different moments
            self.assertEqual(run(*options), (0, ""))
        self.write("assets/sprites/player/Player Walk.png", PNG)
        for options in ((), ("-u",)):
            self.assertEqual(run(*options), (1, ""))
        self.write("tools/project_layout.json", "{bad")
        for options in ((), ("-u",)):
            self.assertEqual(run(*options), (2, ""))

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
