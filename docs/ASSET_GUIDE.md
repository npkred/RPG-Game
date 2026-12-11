# Asset guide

How to add art, sound and other files to the game without breaking anything.
For the complete folder list see [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md).
When something has already gone wrong, see
[BUILD_SAFETY.md](BUILD_SAFETY.md#troubleshooting).

Contents:

1. [Where does my file go?](#1-where-does-my-file-go)
2. [Naming rules](#2-naming-rules)
3. [File formats](#3-file-formats)
4. [Pixel-art settings](#4-pixel-art-settings)
5. [Adding a new asset safely](#5-adding-a-new-asset-safely)
6. [Renaming or moving something safely](#6-renaming-or-moving-something-safely)
7. [The .import and .uid helper files](#7-the-import-and-uid-helper-files)
8. [raw_assets/ versus assets/](#8-raw_assets-versus-assets)
9. [Data files](#9-data-files)
10. [Art, sound and fonts made by someone else](#10-art-sound-and-fonts-made-by-someone-else)
11. [The art of the base game](#11-the-art-of-the-base-game)
12. [How a room is built](#12-how-a-room-is-built)
13. [Sound and music](#13-sound-and-music)
14. [Villagers](#14-villagers)
15. [Bombs and cracked walls](#15-bombs-and-cracked-walls)
16. [Portals and energy gates](#16-portals-and-energy-gates)
17. [Push-block puzzles](#17-push-block-puzzles)
18. [The quest journal](#18-the-quest-journal)
19. [Waystones](#19-waystones)
20. [The creature book](#20-the-creature-book)
21. [The opening story](#21-the-opening-story)
22. [The HERO screen: items and upgrades](#22-the-hero-screen-items-and-upgrades)
23. [The feats page](#23-the-feats-page)

## 1. Where does my file go?

| I have ... | It goes in | Format |
|---|---|---|
| A sprite or animation sheet for the hero | `assets/sprites/player/` | PNG |
| A sprite for a villager or shopkeeper | `assets/sprites/npcs/` | PNG |
| A sprite for a regular enemy | `assets/sprites/enemies/` | PNG |
| A sprite for a boss or mini-boss | `assets/sprites/bosses/` | PNG |
| A pickup as it looks in the world (heart, key, upgrade) | `assets/sprites/items/` | PNG |
| A weapon or projectile (sword, arrow, beam, bomb) | `assets/sprites/weapons/` | PNG |
| A door, chest, switch, save point, breakable block | `assets/sprites/objects/` | PNG |
| A hit spark, explosion, dust puff | `assets/sprites/effects/` | PNG |
| A tile sheet (top-down and side-view tiles are separate sheets) | `assets/tilesets/` + `overworld/`, `dungeons/`, `interiors/` or `caves/` | PNG |
| A sky, parallax layer or backdrop | `assets/backgrounds/` | PNG |
| HUD art (hearts, meters, item slots) | `assets/ui/hud/` | PNG |
| Title screen, menu or dialogue-box art | `assets/ui/menus/` | PNG |
| An item, ability or button icon | `assets/ui/icons/` | PNG |
| A character portrait for dialogue | `assets/ui/portraits/` | PNG |
| Map or minimap art | `assets/ui/map/` | PNG |
| A music track | `assets/audio/music/` | OGG |
| A short sound effect | `assets/audio/sfx/` + `player/`, `enemies/`, `weapons/`, `items/`, `objects/`, `ui/` or `environment/` | WAV |
| A long looping background sound (wind, rain) | `assets/audio/ambience/` | OGG |
| Another kind of sound (voice lines, for example) | your own sub-folder of `assets/audio/`, such as `voice/` | OGG or WAV |
| A cutscene or intro video | `assets/video/` | OGV (Ogg Theora) |
| A version of the game icon, the boot splash, a store picture | `assets/branding/` | PNG |
| A font | `assets/fonts/` | TTF or OTF |
| A shader, or a picture a shader uses (noise, palette) | `assets/shaders/` | `.gdshader`, PNG |
| Item, ability or enemy numbers (stats) | `data/items/`, `data/abilities/`, `data/enemies/` | `.tres` |
| Dialogue or story text | `data/dialogue/` | `.json` |
| The map in the pause menu | `data/world/world_map.json` | `.json` |
| The quests in the pause menu, the secrets and pieces of heart counted | `data/world/journal.json` | `.json` |
| The names, words and where-to-look hints of the ITEMS and UPGRADES pages of the HERO screen (Tab) | `data/world/items.json` | `.json` |
| The jobs of the bounty board in the village | `data/world/bounties.json` | `.json` |
| The goals of the FEATS page of the HERO screen (Tab) | `data/world/feats.json` | `.json` |
| A translation table | `data/localization/` (the only place for `.csv`) | `.csv` or `.po` |
| A room or level | `src/world/` + `overworld/`, `dungeons/`, `interiors/` or `caves/` | `.tscn` |
| Any other scene or script | `src/` (see [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md)) | `.tscn`, `.gd` |
| An Aseprite, Photoshop, Krita or audio project file | `raw_assets/` + `sprites/`, `tilesets/`, `ui/` or `audio/` | any |
| A reference picture or concept sketch | `raw_assets/reference/` | any |
| A Godot plugin made by someone else | `addons/` | as shipped |
| The licence or credits file that came with an asset | right next to that asset | as shipped |

Four things to know:

- **No loose files in `assets/` itself.** Media always goes into one of its
  sub-folders. The health check reports a misplaced file as `PLACE001` and
  names the folder it belongs in.
- **You may create your own sub-folders** inside any folder above, for example
  `assets/sprites/enemies/slime/`. They accept the same files as the folder
  they sit in. The one exception is a new folder directly inside `assets/`
  (next to `sprites/`, `audio/` ...): it accepts nothing until it is added to
  the folder plan.
- **No folder fits?** Do not create a new folder at the top of the project or
  directly inside `assets/` by hand. Add it to the folder plan instead: see
  "How to add a new folder" in [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md).
- **Top-down or side-view?** The game has both kinds of rooms. Say which at
  the end of the name: `overworld_a1_top.tscn`, `cave_01_shaft_side.tscn`,
  `cave_rock_side.png`. The player folder holds both ways of moving
  (`player_top_down.gd`, `player_side_view.gd`). The four area folders
  (`overworld`, `dungeons`, `interiors`, `caves`) are only a starting
  suggestion: rename or replace them as your world takes shape (see "Renaming
  or removing a folder" in [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md)).

## 2. Naming rules

**Lowercase letters, digits and underscores only.** No spaces, no capital
letters, no hyphens, and only one dot: the one before the file extension. The
extension is lowercase too.

| Bad | What is wrong | Good |
|---|---|---|
| `Player_Walk.png` | capital letters | `player_walk.png` |
| `player walk.png` | a space | `player_walk.png` |
| `player-walk.png` | a hyphen | `player_walk.png` |
| `player.walk.png` | an extra dot | `player_walk.png` |
| `player_walk.PNG` | capital letters in the extension | `player_walk.png` |
| `_player_walk.png` | starts with an underscore | `player_walk.png` |

Why so strict: Windows treats `Player.png` and `player.png` as the same file.
The exported game does not. A name that works while you test on Windows can
fail after export. All-lowercase names remove that whole kind of problem.

Habits that keep names easy to find (conventions, not checked by the tools):

- Start with the subject, then the action or variant: `slime_hop.png`,
  `slime_hit.wav`, `door_locked.png`, `chest_open.png`.
- Number with a leading zero so files sort correctly:
  `dungeon_01_entrance_top.tscn`, `cave_02_shaft_side.tscn`.
- Give a scene and its script the same name: `slime.tscn` and `slime.gd`.

The naming rule is checked in `assets/`, `data/`, `src/` and `tests/`. It is
not checked in `raw_assets/`, `docs/`, `tools/`, `builds/` and `addons/`.
Folder names follow the same rule.

## 3. File formats

| Kind of file | Use | Why |
|---|---|---|
| Sprites, tiles, UI art | **PNG** | Keeps every pixel exactly as drawn and supports transparency. Do not use JPG for pixel art: it smears the edges and has no transparency. |
| Short sound effects | **WAV** | The cheapest format for the computer to play, so many sounds can play at once. |
| Music, ambience, long loops | **OGG** (Ogg Vorbis) | Far smaller files than WAV at good quality. |
| Fonts | **TTF** or **OTF** | Stay sharp at any size. |
| Shaders | `.gdshader` | Godot's own shader format. |
| Videos | **OGV** (Ogg Theora) | The only video format Godot plays. The free tool ffmpeg can convert other videos to it. |

Notes:

- **Looping music.** A track picked as a room's **Music** (or played with
  `Sound.play_music()`) loops by itself. A sound played any other way does
  not: click the file in the FileSystem dock, open the **Import** dock, tick
  **Loop**, then click **Reimport**. For a WAV file the option is called
  **Loop Mode**.
- **OGG must be "Ogg Vorbis".** Godot cannot import "Ogg Opus" files. When
  your audio program offers both, choose Vorbis.
- **MP3 works too**, but prefer OGG. Use MP3 only when it is the only version
  of the sound you have.
- **Renaming a file does not convert it.** A JPG renamed to `.png` is still a
  JPG, and Godot fails to import it. The health check reports this as
  `FILE002`. Export the file again in the right format instead.
- **Size limits.** In the game folders a file over 10 MB gets a warning and a
  file over 50 MB is an error. Music saved as WAV is the usual cause: save it
  as OGG. In `raw_assets/` the limits are 50 MB and 95 MB, because GitHub
  refuses any file over 100 MB.
- **Pixel fonts that look soft.** Click the font in the FileSystem dock, open
  the Import dock, set **Antialiasing** to **None** and **Subpixel
  Positioning** to **Disabled**, then click **Reimport**.

## 4. Pixel-art settings

These are already set in `project.godot`. You do not need to change anything.

| Setting | Value | What it does |
|---|---|---|
| Base resolution | 640 x 360 | The game is drawn on a canvas 640 pixels wide and 360 pixels high. |
| Stretch mode | `viewport` | The small canvas is drawn first and then enlarged to fill the window, so every art pixel becomes a clean square block. |
| Stretch scale mode | `integer` | The canvas is only enlarged by whole numbers (2x, 3x, 4x ...). Leftover space becomes black bars. Pixels never come out uneven. |
| Window size at start | 1280 x 720 | On a desktop the game opens at 2x. |
| Default texture filter | Nearest | No smoothing. Pixels keep hard edges. |
| Snap 2D transforms to pixel | on | Objects are drawn on whole pixels, never in between. |
| Renderer | Compatibility | The simplest renderer. It runs on old and weak computers. |

What this means when you draw:

1. **Draw at real size.** One pixel in your art program is one pixel in the
   game. Never enlarge a sprite before exporting it. Godot does the enlarging.
2. **The whole screen is 640 x 360 pixels.** A background that fills the
   screen is exactly that size.
3. **Tile size: 32 x 32.** That makes the screen 20 tiles wide and a little
   over 11 tiles high. The hero is 64 pixels tall, 2 tiles. The
   tile sets and rooms use 32; the tools do not check it. Size characters and
   objects to fit the grid, for example 32 x 32 or 32 x 64.
4. **Sprite sheets use a regular grid.** Every frame has the same size and
   there are no gaps between frames. Four 32 x 32 walk frames in a row make a
   128 x 32 PNG. Godot can then cut the sheet into frames by itself.
5. **Use a transparent background**, not a background color.
6. **Keep the Scale of nodes at whole numbers** (1, 2, 3). A scale such as 1.5
   makes some pixels wider than others.

The common screen sizes are all whole multiples of 640 x 360:

| Screen | Enlargement |
|---|---|
| 1280 x 720 | 2x |
| 1920 x 1080 | 3x |
| 2560 x 1440 | 4x |
| 3840 x 2160 | 6x |

The HUD (hearts, item slots, messages), the title screen text and the victory
screen text are drawn twice as big (the **Scale** of their nodes is 2), so
the 5 x 7 pixel font stays readable on the bigger screen.

If sprites ever look blurry, see
[BUILD_SAFETY.md](BUILD_SAFETY.md#sprites-look-blurry-or-smoothed).

## 5. Adding a new asset safely

1. Keep your editable original (the `.aseprite`, `.psd`, `.kra` or audio
   project file) in the matching folder under `raw_assets/`.
2. Export the finished file in the right format
   ([section 3](#3-file-formats)) with a correct name
   ([section 2](#2-naming-rules)).
3. Put the exported file into its folder under `assets/`
   ([section 1](#1-where-does-my-file-go)). Either drag it from your file
   manager onto that folder in Godot's FileSystem dock, or copy it there with
   your file manager. Adding a new file from outside Godot is fine. Only
   moving and renaming existing files must happen inside Godot.
4. Switch to the Godot window. Godot notices the new file and imports it. It
   also writes a helper file next to it, for example `slime_hop.png.import`.
   You see that helper file in your file manager and in git, not inside Godot.
5. Look at the result in Godot. If it needs different import settings (Loop
   for music, for example), click the file, change the setting in the
   **Import** dock and click **Reimport**.
6. Run the health check: `py -3 tools/validate_project.py` on Windows,
   `python3 tools/validate_project.py` on macOS and Linux.
7. Commit the asset **together with its `.import` file**.

To replace an asset with a new version, save the new file over the old one
with exactly the same name. Everything that uses it picks up the new version.

## 6. Renaming or moving something safely

Do it inside Godot, in the FileSystem dock (bottom left by default). Never in
Windows Explorer, Finder or another file manager.

| To ... | Do this in the FileSystem dock |
|---|---|
| Rename | Right-click the file > **Rename...** (or press F2) |
| Move | Drag it onto another folder, or right-click > **Move/Duplicate To...** |
| Copy | Right-click > **Duplicate...** |
| Delete | Right-click > **Delete**. Godot warns you if other files still need it. |

Why inside Godot? Because Godot then does three things for you:

1. It moves the `.import` or `.uid` helper file along with the file.
2. It updates every scene and resource that uses the file.
3. It updates the project settings that point at the file (main scene,
   autoloads).

One thing Godot does **not** update: a path typed as text inside a script,
such as `load("res://assets/sprites/player/player_walk.png")`. So after every
rename or move:

1. Run the health check. A leftover old path is reported as `REF001`, with the
   script and the line number.
2. Fix the reported lines.
3. Commit everything git shows as changed in one go: the moved file, its
   helper file and the scenes Godot updated.

Renamed something outside Godot by accident? See
[BUILD_SAFETY.md](BUILD_SAFETY.md#file-not-found-after-renaming-or-moving-outside-godot).

## 7. The .import and .uid helper files

Godot writes small text files next to your files:

| Helper file | Written for | What is in it |
|---|---|---|
| `player_walk.png.import` | Every picture, sound, font and translation table | The import settings you chose (Loop, for example) and the permanent ID of the file |
| `player.gd.uid` | Every script, shader and video | The permanent ID of the file |

Scenes (`.tscn`) and resources (`.tres`) keep their ID inside the file itself,
so they have no helper file.

The ID looks like `uid://b4x8k2...`. Scenes remember the files they use by
this ID, which is why a file can be renamed or moved inside Godot without
breaking anything.

Why the helper files are committed: without them, every computer would make
up its own IDs and fall back to default import settings. Links between files
would break, and settings such as Loop would be lost.

Rules:

- **Commit them**, always together with the file they belong to.
- **Never edit them by hand.** Change import settings in Godot's Import dock.
- **Never move, rename or delete one on its own.** It follows its file
  automatically when you work inside Godot.
- **Never copy one to another file.** Two files with the same ID confuse Godot
  (the health check reports `UID001`). To copy a file, use **Duplicate...** in
  Godot.

Do not confuse them with the `.godot` folder. That folder is Godot's private
cache: it holds the converted copies of your assets and editor state. Godot
rebuilds it whenever it is missing, it differs on every computer, and it is
never committed.

## 8. raw_assets/ versus assets/

| | `raw_assets/` | `assets/` |
|---|---|---|
| Holds | Editable originals and reference material | Finished, exported files the game loads |
| Examples | `player.aseprite`, `hud.psd`, `overworld_theme.flp` | `player_walk.png`, `heart_full.png`, `overworld_theme.ogg` |
| Seen by Godot | No. Never imported, never part of the exported game | Yes. Imported and shipped with the game |
| File types | Anything | Only the types listed for each folder |
| Naming rule checked | No | Yes |
| Size limits | 50 MB warning, 95 MB error | 10 MB warning, 50 MB error |

The workflow is always the same: work on the original in `raw_assets/`, then
export a PNG, OGG or WAV into `assets/`.

`raw_assets/` contains a hidden, empty file named `.gdignore`. That file is
what makes Godot skip the folder. Never delete it, and never copy it into
`assets/`, `src/` or `data/`: Godot would stop seeing everything in there.

## 9. Data files

Game data (item stats, enemy stats, dialogue) lives in `data/`.

- **Prefer `.tres` or `.json`.** Godot includes both in the exported game
  automatically.
- **Plain `.txt` and `.cfg` files are not accepted in `data/`** (the health
  check reports them as PLACE001). Godot leaves such files out of the exported
  game, so the game would work in the editor and then fail to find the file
  after export. Save the data as `.json` or `.tres` instead.
- **What lives there now:** `data/world/journal.json` (the quest journal),
  `data/world/bestiary.json` (the creature book), `data/world/items.json` (the
  ITEMS and UPGRADES pages of the HERO screen), `data/world/bounties.json` (the bounty board),
  `data/world/feats.json` (the FEATS page of the HERO screen),
  `data/world/world_map.json`
  (the map), `data/dialogue/story_intro.json` (the opening story),
  `data/dialogue/elder_wren.json`, `mira.json`, `pip.json`,
  `orla_seer.json`, `vesper.json`, `hedda.json` and `corwin.json` (what those villagers say over the
  story and their quests, see "Villagers") and `data/items/fish.json` (the fish of the fishing game).
- **`.csv` files are imported as translation tables.** Godot does that with
  every `.csv` and leaves the file itself out of the exported game, so `.csv`
  is only accepted in `data/localization/`. For a table of numbers, use
  `.json` or `.tres`.
- **Files the game writes go to `user://`, never `res://`.** Save games and
  settings are written while the game runs, for example to
  `user://save_01.json`. The game folder (`res://`) is read-only in the
  exported game. Godot keeps `user://` in a folder of its own on each player's
  computer, so nothing the game writes ends up in this project.

## 10. Art, sound and fonts made by someone else

Free and bought assets almost always come with a licence that says how you
may use them, and many ask to be named in the credits.

1. Put the asset into its normal folder, renamed to the naming rule.
2. Keep the licence or credits file that came with it right next to it, for
   example `assets/fonts/ofl.txt` next to the font. These names are accepted
   in every folder, in any letter case: `license`, `license.txt`,
   `license.md`, `licence.txt`, `licence.md`, `ofl.txt`, `copying`,
   `copying.txt`, `notice.txt`, `credits.txt`, `credits.md`, `readme.txt`,
   `README.md`.
3. Add a line to [CREDITS.md](CREDITS.md): what the asset is, who made it,
   the licence and where you got it. That list is what you copy into the
   game's credits screen later.

## 11. The art of the base game

The base game uses three kinds of pictures: pieces cut out of your first
sprite sheet (kept whole in `raw_assets/sprites/beginner_sheet.png`), pieces
from your updated sheet (kept whole in `raw_assets/sprites/updated_sheet.png`;
the hero cut out of it and cleaned up is `raw_assets/sprites/hero_master.png`),
and placeholder pieces drawn for the project in the same colours. Replace any
of them by saving a new picture over the old one, with the same name. Godot
picks up the change by itself. The tile sheets are drawn at full 32-pixel
detail. Most objects were drawn for 16-pixel tiles and have been enlarged to
fit the 32-pixel world (each pixel doubled, with the corners smoothed); redraw
any of them at full detail when you like. Your first five creatures (the
walker, the wisp, the ghost mage, the blood bat and the horned brute) have
been drawn again at full detail from your designs, with animation frames.

**One shared palette.** The art of the Starfall Isles uses one bright,
cheerful palette of 84 colours: `raw_assets/palette/starfall_palette.gpl` (it
opens in GIMP, Aseprite and Krita; `starfall_palette.png` beside it shows
every colour). It is made by hand in ramps from dark to light (ink, greys,
sand, wood, grass, jungle, sea, shallows, red, orange, yellow, coral, purple
and basalt), plus Hydra's own colours. To change a colour, edit its line in
the `.gpl` file. The script `raw_assets/palette/apply_palette.py` moves every
pixel of a picture to the nearest colour of the palette, and it calms the
textures of the tile sheets first (grass, stone and planks read as one quiet
surface, so the hero and the creatures stand out). It never changes
transparency, and it leaves alone the font, the faces in the dialogue box,
the story pictures and plain grey or white pictures (the game colours those
itself). **After drawing or changing a picture, run it on that picture or
its folder:**

    python3 raw_assets/palette/apply_palette.py assets/sprites/enemies

With no folder it does all of `assets/`. A picture that already uses only
palette colours is not touched, so running it twice is safe. Drawing with
the palette from the start is best: then the script finds nothing to change.

| Picture | From | Used for |
|---|---|---|
| `sprites/player/hero_*.png` (15 strips: standing, walking, swinging and shooting seen from the front, the back and the side, plus jumping, falling and the downward plunge) | your updated sheet and your Hydra sketch, drawn again by `raw_assets/sprites/make_hero.py`: spiky blue hair over a face you can see, a white armoured suit, a dark gunmetal plate over the shoulders with its lower edge a V, two vents on the chest, small diamonds on the upper arms, dark bracers and gloves, steel-blue boots with gold bands, dark eyes with a slash mark on each cheek, and the steel sword with a blue gem. Each frame is posed on one skeleton, so the proportions never change, and the walks have 8 frames each | the hero's animations (see below) |
| `sprites/enemies/alien_walker.png` (4 frames of 48 x 64: a walk cycle, frame 0 standing, 1 and 3 a step with one leg lifted) | your crystal alien sketch (a diamond head with a glowing core, wide V-shaped shoulders, a chest narrowing to a point, arms and legs of crystal shards with diamond joints), drawn in the pink of the aliens' crystals by `raw_assets/sprites/make_crystal_walker_art.py` | the crystal walker (the game still calls its scene `alien_walker`). It faces left; the game mirrors it. It breaks into pink shards |
| `sprites/enemies/wisp.png` (4 frames of 28 x 40: the flame flickering), `ghost_mage.png` (5 frames of 48 x 64: 4 of the robe waving, then casting with a hand raised), `blood_bat.png` (4 frames of 58 x 40: the wings flapping) | your designs from your sheets (the flame wisp, the hatted mage, the red bat), drawn again at full detail with shading and animation by `raw_assets/sprites/make_original_enemies_art.py` (which also keeps the drawing of your first, green one-eyed walker) | the three enemies. The mage faces left; the game mirrors it |
| `sprites/bosses/horned_brute.png` (4 frames of 80 x 96: two of walking, head down to charge, dizzy) | your design from your first sheet, drawn again at full detail by `raw_assets/sprites/make_original_enemies_art.py` | the boss of the lair. It faces right; the game mirrors it |
| `sprites/weapons/arrow.png` | your sheet (real size, like the hero) | the source of the arrow pictures below. `sword.png` (the old crystal blade, 15 x 48) and `bow.png` are kept but not used: the hero's frames show the sword and bow |
| `sprites/weapons/arrow_turns.png` (32 frames of 20 x 20 in one row) | the same arrow already turned 32 ways, in steps of 11.25 degrees, clockwise from pointing right, by `raw_assets/sprites/make_arrow_art.py` (frame 0 is `arrow.png` itself) | flying arrows: the game shows the frame nearest to the way the arrow flies, so it stays crisp at any angle (a pixel-art picture turned by the game looks ragged). After redrawing `arrow.png`, run the script again |
| `sprites/objects/chest.png`, `willow_tree.png`, `boulder.png` | your sheets (the boulder from the updated one), twice the size | objects in the rooms |
| `sprites/objects/house.png`, `storehouse.png` (168 x 138 each) | your house from the first sheet, drawn again in the detail of the harbor buildings by `raw_assets/sprites/make_cottage_art.py`: the same orange plank cottage with its dark red roof, red arched door, red star window and grey chimney, now with a stone footing, a side window with flowers and a lantern. The storehouse is the same house, older: grey planks, a brown roof, a barred door, a round vent and crates | the hero's cottage and the locked storehouse in Meadow Village (`src/entities/objects/house.tscn`, `storehouse.tscn`). The picture is shifted so the door stays 20 pixels left of the house's position; the collision shape follows the angled walls |
| `sprites/objects/spikes.png` | drawn for the game in grey steel (your first sheet had red spikes), so it never looks like lava | metal spike traps |
| `tilesets/overworld/overworld_top.png`, `tilesets/caves/cave_side.png` | redrawn for the game at full 32-pixel detail from your tiles (same colours and the same layout as before) | every floor, wall, pond and decoration outdoors and in the cave |
| `tilesets/interiors/interior_top.png` | drawn for the game at 32 pixels in your browns | floors, walls and furniture inside houses |
| `sprites/objects/chest_open.png`, `sign.png`, `crystal_barrier.png`, `cave_entrance.png` | placeholder, twice the size | objects in the rooms |
| `sprites/items/heart_small.png`, `heart_container.png`, `sprites/weapons/energy_orb.png`, `sprites/effects/hit_spark.png` | placeholder, twice the size | pickups, enemy shots, hit effect |
| `sprites/weapons/energy_orb_batted.png` (14 x 14) | the alien orb with its pinks turned gold by `raw_assets/sprites/make_batted_orb_art.py` (run it again after redrawing the orb) | an orb the hero's sword has batted back |
| `ui/hud/heart_full.png`, `heart_empty.png`, `ui/icons/icon_bow.png` | placeholder (drawn twice as big by the HUD) | the HUD, and the item shown above an opened chest |
| `ui/icons/icon_sword.png` (10 x 10) | drawn for the game, then turned into Hydra's steel sword from your sketch (dark crossguard, blue gem) by `raw_assets/sprites/make_upgrade_art.py` | the sword in the HUD and above the chest that holds it |
| `ui/icons/icon_coins.png`, `icon_key.png`, `icon_potion.png`, `icon_heart_container.png` (10 x 10) | drawn for the game | the item shown above an opened chest or on a shop table |
| `ui/icons/icon_stamina.png` (10 x 10) | drawn for the game by `raw_assets/ui/make_stat_icons.py` | the STAMINA row of the HERO page of the HERO screen (its other rows use `icon_heart_container.png`, `icon_sword.png` and `icon_shield.png`) |
| `sprites/items/heart_piece.png` (26 x 22), `ui/icons/icon_heart_piece.png` (10 x 10) | the top-left quarter of the heart container pictures, with the rest drawn faint, by `raw_assets/sprites/make_heart_piece_art.py` (run it again after redrawing a heart container) | a piece of heart lying in a room; the icon above a chest that holds one |
| `ui/icons/icon_sword_upgrade.png` (10 x 10) | the sword icon with its blade turned gold by `raw_assets/sprites/make_upgrade_art.py` (run it again after redrawing the sword icon) | the Golden Edge on the floor of Hedda's forge, and in the HUD's sword slot once bought |
| `ui/icons/icon_star_edge.png` (10 x 10) | the sword icon with its blade turned pale violet by the same script | the Starmetal Edge on Hedda's table, then in the HUD's sword slot and on the ITEMS page of the HERO screen |
| `ui/icons/cursor_crosshair.png` (13 x 13) | drawn for the game | the mouse pointer; the game draws it as big as its pixels on your screen, with the middle pixel as the point that aims |
| `ui/hud/hud_coin.png`, `hud_key.png`, `hud_potion.png` (7 x 7) | drawn for the game | the coin, key and potion counters under the hearts |
| `sprites/items/coin.png` | drawn for the game: 4 frames of 12 x 12 side by side (a spinning coin) | coins dropped by enemies |
| `sprites/objects/padlock.png` | drawn for the game | the lock on a locked house door |
| `sprites/weapons/bomb.png` (2 frames of 24 x 24), `sprites/effects/explosion.png` (6 frames of 96 x 96) | drawn for the game by `raw_assets/sprites/make_bomb_art.py` | a lit bomb (the second frame is its red blink) and its blast |
| `sprites/objects/cracked_cliff.png` (64 x 32), `cracked_rock.png` (32 x 64), `cliff_cave_mouth.png` (64 x 32) | the same script, cut out of the tile sheets with cracks drawn on (run it again after redrawing the cliff or the cave stone) | cracked walls a bomb can break, and the cave mouth hidden behind the one on the beach |
| `ui/hud/hud_bomb.png` (7 x 7), `ui/icons/icon_bombs.png` (10 x 10) | the same script | the bomb counter, and bombs on a shop table or above a chest |
| `sprites/bosses/overmind.png` (2 frames of 128 x 128: eye shut, eye open) | drawn for the game by `raw_assets/sprites/make_act2_art.py` | the final boss. Its shield, the portal and the energy gate are drawn by their scripts, not pictures |
| `sprites/enemies/alien_sentry.png` (2 frames of 32 x 40: watching, about to fire) | the same script | the alien sentry, a gun turret on the mothership |
| `sprites/enemies/alien_drone.png` (3 frames of 36 x 28: two of hovering, then locked on and red) | drawn for the game by `raw_assets/sprites/make_drone_art.py` | the alien drone that circles and dives (fields, shore, mothership, Proving Ring) |
| `sprites/enemies/alien_hopper.png` (3 frames of 40 x 32: sitting, crouched, leaping) | drawn for the game by `raw_assets/sprites/make_hopper_art.py` | the alien hopper that crouches and leaps (the caves, the Old Well, the shore). It faces left; the game mirrors it. Its shadow in top-down rooms is drawn by `alien_hopper.gd` |
| `sprites/enemies/alien_guard.png` (2 frames of 58 x 64: two steps of its walk) | drawn for the game by `raw_assets/sprites/make_crystal_guard_art.py`: the crystal walker in violet, holding the jagged crystal blade from the owner's sketch | the crystal guard. Its energy shield is drawn by `alien_guard.gd`, not a picture |
| `sprites/objects/pot.png`, `alien_canister.png` (28 x 30) | drawn for the game by `raw_assets/sprites/make_pot_art.py` | a breakable clay pot, and the alien canister used on the mothership (a Pot with this Picture) |
| `sprites/objects/farm_soil.png` (2 frames of 32 x 32: dry tilled soil, watered soil) | drawn for the game by `raw_assets/sprites/make_farm_art.py` | the tilled patches of the field on Hydra's farm (`src/entities/objects/farm_field.gd`). Each frame fills its whole cell, so patches side by side make one field; the game draws the dark edge where a patch meets grass |
| `sprites/objects/farm_crops.png` (4 rows of 4 frames of 32 x 32) | the same script | the crops on the farm: a row per crop in the order of `data/items/crops.json` (turnip, carrot, pumpkin, starmelon), a frame per stage (seeds, sprout, young plant, ready to pick). Each stands on the bottom of its cell. A new crop needs a new row at the bottom |
| `sprites/objects/shipping_bin.png` (40 x 36), `seed_stand.png` (96 x 64), `sprinkler.png` (32 x 32) | the same script | the shipping bin and the seed stand by the farm gate, and a sprinkler standing on its patch of the field (the stand's sprinkler for sale shows part of it) |
| `ui/icons/seed_packets.png` (4 frames of 16 x 16) | the same script | the seed packets for sale at the seed stand, one per crop in the same order |
| `sprites/enemies/cave_spider.png` (2 frames of 32 x 28: two poses of its legs) | drawn for the game by `raw_assets/sprites/make_spider_art.py` | the cave spider. Its thread is drawn by `cave_spider.gd`; the top middle of the picture is where the thread is tied. Place a spider exactly at the underside of the tile it hangs from |
| `sprites/objects/forest_oak.png` (80 x 112), `forest_pine.png` (64 x 112) | drawn for the game by `raw_assets/sprites/make_woods_art.py` | the trees of the Whispering Woods (`src/entities/objects/forest_tree.tscn`; its Picture picks one) |
| `sprites/enemies/alien_burrower.png` (4 frames of 52 x 60: a dirt mound, the head poking out, up, spitting) | the same script | the alien burrower |
| `sprites/objects/springboard.png` (3 frames of 32 x 32: at rest, pressed down, sprung up) | drawn for the game by `raw_assets/sprites/make_well_art.py` | the springboards of the Old Well; the foot is at the bottom middle |
| `ui/icons/icon_bomb_bag.png` (10 x 10) | the same script | the big bomb bag, above its chest when opened |
| `sprites/objects/mine_lift.png` (64 x 16), `crumbling_plank.png` (32 x 16) | drawn for the game by `raw_assets/sprites/make_mine_art.py` | the lift and the rotten plank of the Old Mine; the top edge is where the hero stands |
| `sprites/bosses/great_hopper.png` (6 frames of 96 x 72: sitting, crouched, leaping, then the same three angry, with red eyes) | drawn for the game by `raw_assets/sprites/make_hopper_art.py` | the Great Hopper, the boss of the Hopper Den. It faces left; the game mirrors it |
| `sprites/weapons/ground_wave.png` (24 x 16) | the same script | the shockwave the Great Hopper's landing sends along the floor (`src/entities/projectiles/ground_wave.tscn`, an enemy shot) |
| `sprites/bosses/crypt_warden.png` (6 frames of 80 x 96: two of walking, the sword raised, the swing, the charge, down on one knee) | drawn for the game by `raw_assets/sprites/make_warden_art.py` (it uses the shading of `make_villagers.py`) | the Crypt Warden, the boss of the Sunken Crypt: Captain Aldric in purple alien growths. It faces right; the game mirrors it |
| `sprites/bosses/burrower_queen.png` (4 frames of 96 x 104: a big dirt mound, the head breaking out, up, mouth open) | drawn for the game by `raw_assets/sprites/make_queen_art.py` (it uses the colours of `make_woods_art.py`) | the Burrower Queen, the mini-boss of the Hollow |
| `ui/portraits/*.png` (3 frames of 96 x 96: mouth shut, talking, blinking) | drawn for the game by `raw_assets/ui/make_portraits.py` | the villagers' portraits in the dialogue box, one for each picture in `sprites/npcs/` |
| `ui/icons/icon_bow_upgrade.png` (10 x 10) | the bow icon with its wood turned gold by `raw_assets/sprites/make_upgrade_art.py` | Rowan's steel arrowheads, in the HUD's bow slot |
| `ui/icons/icon_shield.png` (10 x 10) | drawn for the game by `raw_assets/sprites/make_shield_art.py` | the shield on the floor of Hedda's forge, and in the HUD (left of the sword slot) once bought |
| `sprites/npcs/hunter.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | Rowan the hunter in the Whispering Woods |
| `sprites/items/lucky_shell.png` (18 x 16) | drawn for the game by `raw_assets/sprites/make_shell_art.py` | Old Nell's lucky shell, a quest item in the Sea Grotto |
| `sprites/npcs/miner.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | Doran the miner in the village, with his helmet lamp and lantern |
| `sprites/npcs/knight.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | Captain Aldric, the leader of the lost knights, in the Sunken Crypt and then in the village |
| `sprites/npcs/knight_cedric.png`, `knight_isolde.png`, `knight_gareth.png`, `knight_brenna.png`, `knight_osric.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | the five knights freed from the alien pods, who then guard the portal on the mothership |
| `sprites/objects/alien_pods.png` (15 frames of 56 x 96: a row for each knight, whole, cracked and broken) | drawn for the game by `raw_assets/sprites/make_pod_art.py` (the knights inside come from `make_villagers.py`) | the alien pods on the mothership, each with a captured knight asleep in green liquid |
| `sprites/npcs/seer.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | Orla the seer in the village, in a starry robe with a crystal ball |
| `sprites/items/lucky_pickaxe.png` (20 x 18) | drawn for the game by `raw_assets/sprites/make_mine_art.py` | Doran's lucky pickaxe, a quest item in the Old Mine |
| `sprites/objects/waystone.png` (2 frames of 32 x 48: asleep, awake) | drawn for the game by `raw_assets/sprites/make_waystone_art.py` | the waystones; the glow on the ground and the rising specks are drawn by `waystone.gd`, not a picture |
| `ui/icons/icon_lucky_charm.png` (10 x 10) | drawn for the game by `raw_assets/sprites/make_mine_art.py` | Doran's lucky charm, in the HUD (left of the sword slot, after the shield) once he has given it |
| `sprites/enemies/alien_egg.png` (3 frames of 36 x 44: resting, swelling, cracking open) | drawn for the game by `raw_assets/sprites/make_hatchery_art.py`: a cocoon of pink crystal, in the crystal walker's colours | the crystal eggs of the Hatchery. The throb while it swells and the goo splashes are done by `alien_egg.gd` |
| `sprites/enemies/alien_hatchling.png` (2 frames of 28 x 22: two poses of its legs) | the same script: a small crystal creature with a cyan core | the hatchling that comes out of an egg |
| `ui/icons/icon_wind_boots.png` (10 x 10) | the same script | the wind boots, in the HUD (left of the sword slot, after the shield and the charm) once found |
| `sprites/objects/brazier.png` (4 frames of 32 x 48: cold, then three frames of its flame) | drawn for the game by `raw_assets/sprites/make_crypt_art.py` | the old braziers of the Sunken Crypt. The pool of light round a lit one is drawn by `assets/shaders/darkness.gdshader`, not a picture |
| `ui/icons/icon_lantern.png` (10 x 10) | the same script | the lantern on the floor of Tobin's store, and in the HUD once bought |
| `sprites/objects/archery_target.png` (2 frames of 32 x 48: waiting, hit with an arrow in it) | drawn for the game by `raw_assets/sprites/make_archery_art.py` | the targets of Rowan's archery range |
| `ui/icons/icon_quiver.png` (10 x 10) | the same script | Rowan's quiver, in the HUD once won |
| `sprites/objects/fishing_spot.png` (2 frames of 48 x 64: a mooring post with a fish sign and a bucket, and ripples on the water in front, in two steps) | drawn for the game by `raw_assets/sprites/make_fishing_art.py` | the fishing post on the Sunny Shore. Its foot (the node's position) is at (24, 40) in each frame; the ripples hang below it, on the water |
| `ui/menus/fishing_fish.png` (20 frames of 32 x 16: minnow, perch, silver eel, alien guppy, old boot, golden carp, brook trout, mud catfish, flounder, red crab, goo leech, star squid, sea bass, lanternfish, giant tuna, starfin, coral snapper, pufferfish, parrotfish, moonray) | the same script | the catch shown in the fishing game and the boxes of the FISH page of the HERO screen, in the order of `data/items/fish.json` (a new fish needs a new frame at the end) |
| `ui/menus/feat_medal.png` (2 frames of 16 x 20: a gold medal, a dark one) | drawn for the game by `raw_assets/ui/make_feat_art.py` | the medals of the FEATS page of the HERO screen (earned, not yet) and of the banner shown when a feat is earned |
| `ui/menus/fishing_float.png` (2 frames of 8 x 12: bobbing, pulled under) | the same script | the float in the fishing game's water window (the water, waves and line are drawn by `fishing_game.gd`) |
| `ui/icons/icon_fishing_rod.png` (10 x 10) | the same script | Maren's spare fishing rod, in the HUD once she has given it |
| `ui/icons/icon_sturdy_line.png`, `icon_shiny_lure.png`, `icon_golden_hook.png` (10 x 10) | the same script | Captain Corwin's sturdy line, Tobin's shiny lure and Keeper Tamsin's golden hook, on the ITEMS page of the HERO screen |
| `ui/menus/cards.png` (10 frames of 28 x 40: the back of a card, then the cards 1 to 9) | drawn for the game by `raw_assets/ui/make_card_art.py` | the cards of High or Low, the card game in the Salty Gull (`src/ui/cards/card_game.tscn`) |
| `sprites/npcs/dealer.png` (2 frames of 48 x 80) and `ui/portraits/dealer.png` | `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py` | Marlow, who deals cards in the Salty Gull (`src/entities/npcs/card_dealer.tscn`) |
| `sprites/objects/slot_machine.png` and `slot_machine_gold.png` (2 frames of 40 x 64), `blackjack_table.png` and `high_low_table.png` (2 frames of 96 x 56), `casino_sign.png` (160 x 32) | drawn for the game by `raw_assets/sprites/make_casino_art.py` | the slot machines, the gold slot machines, the green blackjack table, the purple High or Low table and the sign of the Lucky Star casino (`src/entities/objects/slot_machine.tscn`, `card_table.tscn`, `src/world/interiors/house_07_casino_top.tscn`); the second frame blinks the lights |
| `ui/menus/slot_symbols.png` (6 frames of 24 x 24: cherry, bell, coin, clover, star, crystal) and `ui/menus/playing_cards.png` (a grid of 13 x 5 cards of 24 x 34: one row per suit, ace to king, then the back of a card) | `raw_assets/sprites/make_casino_art.py` | the reels of the slot machines (`src/ui/cards/slot_game.gd`) and the cards of blackjack (`src/ui/cards/blackjack_game.gd`) |
| `sprites/npcs/host.png` and `croupier.png` (2 frames of 48 x 80), `ui/portraits/host.png` and `croupier.png` | `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py` | Viola, who runs the casino, and Silas, its blackjack dealer |
| `sprites/npcs/angler.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | Maren the angler on the Sunny Shore |
| `sprites/npcs/stargazer.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | Vesper the stargazer, in the village at night: a navy robe with silver stars, a pointed hat and a telescope |
| `ui/icons/icon_moon_pendant.png` (10 x 10) | drawn for the game by `raw_assets/ui/make_moon_icon.py` | the Moon Pendant (a silver crescent and a star on a gold loop), in the HUD once Vesper has made it. The star shards themselves have no picture: `src/entities/pickups/star_shard.gd` draws them |
| `sprites/player/feather_cloak.png` (2 frames of 64 x 24: the wings a little up, then a little down) | drawn for the game by `raw_assets/sprites/make_cliffs_art.py` | the feather cloak spread behind the hero's shoulders while gliding (the `Glide/Cloak` node in `player.tscn`, drawn behind the hero) |
| `sprites/objects/alien_vent.png` (48 x 16) | the same script | the alien vent an updraft rises from; its bottom edge sits on the floor. The rising streaks of wind are drawn by `src/entities/objects/updraft.gd` |
| `ui/icons/icon_feather_cloak.png` (10 x 10) | the same script | the feather cloak, above its chest when opened and in the HUD once found |
| `ui/icons/icon_champion_crest.png` (10 x 10) | drawn for the game by `raw_assets/ui/make_crest_icon.py` | the Champion's Crest (a red shield with a gold rim and a silver cross), in the HUD once the Champion's Trial is won |
| `sprites/items/kingstones.png` (3 frames of 22 x 22: Earth, Sea, Sun), `ui/icons/icon_earth_stone.png`, `icon_sea_stone.png`, `icon_sun_stone.png` (10 x 10) | drawn for the game by `raw_assets/sprites/make_kingstone_art.py` | the three Kingstones of the story lying in their rooms; the icons in the HUD's sockets and in their messages |
| `sprites/enemies/alien_skimmer.png` (3 frames of 48 x 32: wings up, wings down, then wings folded for a dive with its eye red) | drawn for the game by `raw_assets/sprites/make_skimmer_art.py` | the alien skimmer of the Gull Cliffs. The picture faces left; the game mirrors it |
| `sprites/enemies/alien_prowler.png` (4 frames of 56 x 36: two steps of walking, crouched to pounce, pouncing) | drawn for the game by `raw_assets/sprites/make_prowler_art.py` | the alien prowler, the night hunter of the outdoor areas. It faces left; the game mirrors it. The game draws its eyes once more over the dark of the night (`EYE_SPOTS` in `src/entities/enemies/alien_prowler.gd`): if you move its head in the picture, move those too |
| `sprites/npcs/dog.png` (2 frames of 48 x 80) and `sprites/npcs/dog_companion.png` (10 frames of 48 x 40: four steps of a trot, standing, sitting, sitting and barking, two of digging, pointing) | drawn for the game by `raw_assets/sprites/make_dog_art.py` | the stray dog sitting in the Whispering Woods (a villager picture, so its portrait is `ui/portraits/dog.png`), and the hero's dog with its blue neckerchief once adopted (`src/entities/npcs/dog.gd`). The dog faces right; the game mirrors it. Its paws are 3 pixels above the bottom of each frame |
| `sprites/objects/forge.png` (3 frames of 96 x 80: the coals glowing brighter and dimmer) | drawn for the game by `raw_assets/sprites/make_smithy_art.py` | Hedda the smith's forge in Meadow Village: the bellows, a stone hearth under a brick chimney, and an anvil on a stump. Everything stands on the bottom rows; the warm light round it at night and the sparks off the anvil are drawn by `forge.gd`, not the picture |
| `sprites/objects/storage_chest.png` (96 x 38, two frames of 48 x 38) | drawn for the game by `raw_assets/sprites/make_home_art.py` | the big storage trunk in the Cozy Cottage (`src/entities/objects/storage_chest.tscn`): oak planks, iron bands and a brass lock; the first frame shut, the second open while its screen shows. The feet stand on the bottom rows, with a soft shadow |
| `sprites/objects/trophy_shelf.png` (64 x 70) | drawn for the game by `raw_assets/sprites/make_trophy_art.py` | the trophy cabinet in the Cozy Cottage: two shelves of three places with a brass plaque under each. The feet stand on the bottom rows; the trophies are drawn over it by `trophy_shelf.gd` |
| `sprites/objects/trophies.png` (6 frames of 20 x 24) | drawn for the game by `raw_assets/sprites/make_trophy_art.py` | the six trophies in the cabinet, each on its own little stand: the Horned Brute's horn, the Burrower Queen's fang, the Great Hopper's crest, the Crypt Warden's broken blade, the Overmind's eye in a jar and the champion's cup. Keep the order: `EARNED_BY` in `trophy_shelf.gd` follows it |
| `sprites/items/scrap.png` (4 frames of 12 x 12), `ui/hud/hud_scrap.png` (7 x 7) | the same script | alien scrap left by beaten aliens, a glint running down its green seam; the scrap counter under the hearts |
| `ui/hud/plate_full.png`, `plate_empty.png` (7 x 7) | the same script | the steel plates of the hero's mail, drawn after the hearts (`src/ui/hud/hud_bar.gd`): in place, and knocked away |
| `ui/icons/icon_mail.png`, `icon_star_mail.png` (10 x 10) | the same script | the iron mail and the starmetal mail, on Hedda's table and on the ITEMS page of the HERO screen |
| `sprites/npcs/smith.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | Hedda the smith in the village, in a leather apron, with a hammer |
| `ui/menus/story_01_kingdom.png`, `story_02_star.png`, `story_03_invasion.png`, `story_04_hero.png` (300 x 130 each, shown twice as big) | drawn for the game by `raw_assets/ui/make_story_art.py` | the four pictures of the opening story |
| `ui/menus/ending_01_fall.png`, `ending_02_home.png`, `ending_03_feast.png`, `ending_04_knighted.png`, `ending_05_second_star.png` (300 x 130 each) | drawn for the game by `raw_assets/ui/make_story_art.py` | the five pictures of the ending |
| `sprites/objects/trial_gong.png` (2 frames of 64 x 64: at rest, just struck) | drawn for the game by `raw_assets/sprites/make_ring_art.py` | the gong of the Proving Ring. The shake and the rings of sound are done by `trial_gong.gd` |
| `sprites/objects/push_block.png` (32 x 40), `block_socket.png` (2 frames of 32 x 32: empty, filled) | drawn for the game by `raw_assets/sprites/make_shrine_art.py` | the stones and sockets of the push-block puzzle in the Forgotten Shrine |
| `sprites/objects/cracked_alien_wall.png` (64 x 32) | the same script, cut out of the alien brick tile with glowing cracks drawn on | cracked walls on the alien mothership |
| `sprites/effects/birds.png` (frames of 8 x 8, five across: standing, hopping, pecking, flying with the wings up and down; one row each for a sparrow, a robin and a bluebird) | drawn for the game by `raw_assets/sprites/make_bird_art.py` | the birds that peck about in the outdoor areas (`src/effects/birds.gd`, set by a room's **Birds**) |
| `sprites/effects/cloud_shadows.png` (320 x 240, white blobs on nothing; repeats without a seam) | drawn for the game by `raw_assets/sprites/make_cloud_shadow_art.py` | the shadows of clouds drifting over outdoor rooms by day (`src/effects/cloud_shadows.gd` draws it dark, faint and twice as large) |
| `sprites/objects/general_store.png` (160 x 120), `tavern.png` (176 x 128), `inn.png` (176 x 152) | drawn for the game by `raw_assets/sprites/make_harbor_art.py` | three buildings of Market Row, the village's west street: Tobin's Goods (blue slate roof, an awning and a window of goods, a sack sign), the Salty Gull tavern (red tiles, lit windows, a double door, a mug sign) and the Rose and Anchor inn (green slate roof with dormers, flower boxes, an INN sign). Each stands on the bottom of its picture |
| `ui/icons/icon_meal.png` (10 x 10) | the same script | Greta's bowl of fish stew, on the tavern floor |
| `sprites/objects/casino.png` (192 x 160), `furniture_shop.png` (176 x 128) | drawn for the game by `raw_assets/sprites/make_market_art.py` | the two newest buildings of Market Row: the Lucky Star casino (purple walls, gold pillars, a sign of light bulbs, red doors and a red carpet) and Hearth & Home, the furniture shop (a timber front, a green awning and a window with a chair, a lamp and a rug; the door is on the left). Each stands on the bottom of its picture |
| `sprites/objects/furniture.png` (256 x 424, every piece of furniture on one sheet), `ui/menus/furniture_icons.png` (one 24 x 24 picture per piece, 16 to a row, in the order of `data/world/furniture.json`) | drawn for the game by `raw_assets/sprites/make_furniture_art.py`: the pieces that are also interior tiles are cut out of `tilesets/interiors/interior_top.png` (the floor round them taken away), the rest (the sofa, armchair, round table, floor lamp, star globe, grandfather clock, fish tank, the blue and star rugs and two paintings) are drawn by the script | the furniture Juniper sells and Hydra places in the cottage (`src/entities/objects/furniture.tscn`, the catalogue `src/ui/home/furniture_catalog.gd`, the bar of the planning desk `src/ui/home/decorate_mode.gd`). Where each piece lies on the sheet is its `region` in `data/world/furniture.json`; the fish tank and the grandfather clock have a second picture beside the first (the fish swim, the pendulum swings) |
| `sprites/objects/plan_desk.png` (2 frames of 48 x 48) | the same script | the planning desk by the cottage door: a drawing board with the plan of a little house pinned on it, a pot of pencils and a candle; the second frame flickers the candle |
| `sprites/npcs/carpenter.png` (2 frames of 48 x 80), `ui/portraits/carpenter.png` | `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py` | Juniper the carpenter, who keeps Hearth & Home (a mustard shirt, a leather apron, a hammer, red-brown hair in a bun) |
| `ui/icons/icon_tab_hero.png`, `icon_tab_items.png`, `icon_tab_upgrades.png`, `icon_tab_fish.png` (10 x 10) | drawn for the game by `raw_assets/ui/make_ui_icons.py` (each icon is a little picture of letters in that file; run it again after changing one) | the four tabs of the HERO screen (Tab): HERO, ITEMS, UPGRADES and FISH |
| `ui/icons/icon_menu_resume.png`, `icon_menu_map.png`, `icon_menu_quests.png`, `icon_menu_creatures.png`, `icon_menu_feats.png`, `icon_menu_options.png`, `icon_menu_controls.png`, `icon_menu_quit.png` (10 x 10) | the same script | the lines of the pause menu (CHARACTER and ITEMS use the HERO and ITEMS tab icons) and of the title menu (CONTINUE uses `icon_menu_resume.png`, NEW GAME `icon_star.png`) |
| `ui/icons/icon_opt_music.png`, `icon_opt_sounds.png`, `icon_opt_screen.png`, `icon_opt_shake.png`, `icon_opt_blood.png`, `icon_opt_numbers.png`, `icon_opt_flash.png`, `icon_opt_shadow.png`, `icon_opt_text.png`, `icon_menu_back.png` (10 x 10) | the same script | the lines of the OPTIONS page: MUSIC, SOUNDS, FULL SCREEN, SCREEN SHAKE, BLOOD, DAMAGE NUMBERS, FLASHING, SHADOWS, TEXT SPEED and BACK |
| `ui/icons/icon_quest_main.png`, `icon_quest_side.png`, `icon_quest_done.png`, `icon_secret.png` (10 x 10) | the same script | on the QUESTS page of the HERO screen: the main quest (a crown), a side quest (a note), a finished quest (a tick) and the secrets found (a chest) |
| `ui/icons/icon_ctl_up.png`, `icon_ctl_down.png`, `icon_ctl_left.png`, `icon_ctl_right.png`, `icon_ctl_jump.png`, `icon_ctl_dash.png`, `icon_ctl_pause.png` (10 x 10) | the same script | the rows of the Controls menu: the four ways to move, JUMP, DASH and PAUSE (SWORD, BOW, BOMB and BAG use the item and tab icons) |
| `ui/icons/icon_clock.png`, `icon_skull.png`, `icon_star.png`, `icon_gem.png` (10 x 10) | the same script | on the HERO screen: the time played and the creatures beaten on the HERO page, the catch of the day on the FISH page, and the gem that shows a point to spend |
| rows 9 and 10 of `tilesets/overworld/overworld_top.png`, rows 6 to 10 of `tilesets/interiors/interior_top.png` | the same script (it keeps the rows above as they are) | deep water, docks and harbor things outdoors; the tavern, store and inn furniture indoors (see the sheet layouts below) |
| `sprites/objects/lighthouse.png` (2 frames of 112 x 240: dark, lit), `palm_tree.png` (80 x 112), `lighthouse_lamp.png` (4 frames of 48 x 56: cold, then three of a burning flame) | drawn for the game by `raw_assets/sprites/make_isle_art.py` | the lighthouse of Lighthouse Isle (its door in the middle of the bottom edge; `lighthouse.gd` shows the lit frame and draws the beams at night), the isle's palm trees and the great lamp at the top of the tower (a brazier) |
| row 11 of `tilesets/overworld/overworld_top.png` | the same script (it keeps the eleven rows above as they are) | the round corners where the sea goes round a beach or the deep water round the shallows, coral on the reef and shells on the sand (see the sheet layout below) |
| `sprites/npcs/keeper.png` (2 frames of 48 x 80) and `ui/portraits/keeper.png` | `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py` | Keeper Tamsin of Lighthouse Isle, in a yellow oilskin with her lantern |
| `sprites/npcs/shopkeeper.png`, `barkeep.png`, `innkeeper.png`, `sailor.png`, `bard.png` (2 frames of 48 x 80) and the portraits with the same names in `ui/portraits/` | drawn for the game by `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py`, like the other villagers | Tobin the shopkeeper, Greta the barkeep, Fenwick the innkeeper, Captain Corwin the harbor master and Lyra the bard in Meadow Harbor |
| `tilesets/overworld/overworld_edges.png` (384 x 1120, 12 x 35 pieces of 32 x 32) and the shadows under the things standing on the ground in `tilesets/overworld/overworld_top.png` | drawn for the game by `raw_assets/sprites/make_terrain_edges_art.py`, which takes its grounds and walls from `overworld_top.png` so they match. Run it again after any change to `overworld_top.png` (last, after any script that redraws that sheet); running it twice does no harm | laid over every outdoor room when it loads (`src/world/tile_shading.gd`), so the ground looks less blocky and more 3D: wavy, rounded borders where one ground meets another, the front faces of stone walls with lit and dark edges, the shadows walls, hedges and cliffs cast, and small details (tufts, pebbles, ripples, cracks) over plain ground. Nothing in the rooms needs repainting |
| `tilesets/overworld/islands_top.png` (384 x 384, 137 tiles), `islands_edges.png` and the tile set `islands_top.tres` | drawn for the game by `raw_assets/sprites/make_island_tiles.py` with the bright palette (the art is in `island_grounds.py`, `island_objects.py` and `island_edges.py` beside it). It also writes the tile set (collision and what each tile is) and `raw_assets/maps/island_tiles.json`, the list of tiles by name. Running it again draws the same tiles | the ground, walls and things of the Starfall Isles: every island room is built with them (see `raw_assets/maps/`) |
| `sprites/objects/island_palm.png`, `island_palm_2.png` (112 x 128), `jungle_tree.png` (112 x 128), `dead_tree.png` (72 x 104) | drawn for the game by `raw_assets/sprites/make_island_trees_art.py` | the palms, jungle trees and burnt trees of the islands, each placed with `src/entities/objects/forest_tree.tscn` and its **Picture** |
| `fonts/pixel_font_5x7.png` | drawn for the game by `raw_assets/ui/make_font.py` | all text in the game; the outline, the shading and the big title letters are made from it while the game runs |

**A picture with a different size.** Characters and objects stand on their
feet: the node's position is the bottom middle of the picture, and the
Sprite's **Offset** in the Inspector is minus half the picture's height (for
example `(0, -32)` for the 64-pixel-tall alien walker). After changing the
size of a picture, open its scene (for example
`src/entities/enemies/alien_walker.tscn`), select the Sprite node, and set the
Offset again. If the new picture is much bigger or smaller, also resize the
CollisionShape2D nodes so they match.

**Blood and gore.** When a creature is beaten, the game tears the picture it
shows into squares (the well filled-in ones) and throws them about with its
blood (`src/effects/gore.gd`), so there is nothing extra to draw: a redrawn
monster is torn up the same way. The drops, bits of flesh and pools are drawn
by code. The colour of a creature's blood is its **Blood Color** in the
Inspector. A boss's picture shakes and flashes white for a moment before it
is torn up (`src/effects/boss_fall.gd`): that is drawn from its picture too.

**The hero's animations.** Each `hero_*.png` is a strip of frames side by
side, every frame 120 x 96 pixels, facing right (the game mirrors them to face
left). In every frame the hero's boots stand at pixel (60, 94), so the hero
does not jump around when the animation changes. To redraw a frame, open the
strip in a pixel-art editor (Aseprite, LibreSprite or Piskel, for example),
draw inside that frame's 120 x 96 box, keep the boots at the same spot and
save over the old file. All 14 strips are drawn by a script,
`python3 raw_assets/sprites/make_hero.py`: each part of the body is a solid
shape on a small skeleton, lit from the top left, and each frame is a pose
(where the joints are). To change the hero's colours, change the lists at the
top of the script (`HAIR`, `SUIT`, `GUNMETAL`, `GLOVE`, `BOOT` and so on); to
change a movement, change the poses in `walk_side()`, `walk_front()`,
`idle()` and `build()`. Then run the script again: it saves every strip here
and writes `hero_frames.tres` to match. Running it replaces frames you drew
by hand, so keep a copy of those. The strips are collected in
`sprites/player/hero_frames.tres`: double-click it in Godot and the
**SpriteFrames** panel opens at the bottom. There you can change an
animation's speed (FPS) and whether it loops, or add frames from a strip with
the grid button (*Add frames from sprite sheet*: set Horizontal to the number
of frames and Vertical to 1). The game asks for these animation names, so keep
them: `idle_down`, `idle_up`, `idle_side`, `walk_down`, `walk_up`,
`walk_side`, `attack_down`, `attack_up`, `attack_side`, `shoot_down`,
`shoot_up`, `shoot_side`, `jump_side`, `fall_side`, `plunge_side` (the
sword pointed down for the plunge in side-view rooms). `_down` shows the hero's
front (walking towards the screen), `_up` their back, `_side` their right side.
Swings and shots play once; the others loop. The sword in the swing frames is
Hydra's sword from your sketch (a steel blade with a gold crossguard and a
blue gem). The crescent of light that follows a swing is drawn by
`src/effects/sword_slash.gd` (code, not a picture), whose colours and size can be
changed in its exported settings. The light blue water line over
their legs while they wade is a shader (`assets/shaders/wading.gdshader`), not
part of the pictures. The hero is 64 pixels tall; the Sprite node in
`src/entities/player/player.tscn` has the Offset `(0, -46)`.

**The tile sheets.** Each tile is 32 x 32 real pixels (no doubled pixels).
To change one, open the sheet in Aseprite or another pixel editor, turn on a
32 x 32 grid and keep every tile inside its square. Ground tiles join up with
copies of themselves on every side, so keep the edges matching when you
redraw them.

| Sheet | Layout |
|---|---|
| `tilesets/overworld/overworld_top.png` (320 x 384, a grid of 10 x 12 tiles) | Top row, left to right: grass, grass with flowers, stone path, mossy stone wall, grey stone wall, water (safe to walk through), pink corrupted ground, blue corrupted ground, alien brick wall, lava (hurts). Below it, three 3 x 3 squares (96 x 96 pixels each): grass with a dirt edge, water with a dirt shore, water with a grass shore. In each square the middle tile is the plain inside and the outer tiles have the edge on their outer sides; put them around grass that meets a path, or around a pond. The hero can walk through all of them: water never blocks or hurts. Row 5: dirt, tall grass, bush, rock, tree stump, wooden fence (left-right), wooden fence (up-down), fence post, wooden bridge (left-right), wooden bridge (up-down). Row 6: lily pads, red and yellow flowers, wooden floor, stone floor, farm field, crate, alien floor plate, alien vent, alien crystals, alien pod. Rows 7 to 9, on the left: two more 3 x 3 squares laid out like the ones above, grass with a sand edge and water with a sand shore (a beach; safe to wade through). On the right, row 7: sand, sand with shells, stone stairs (walkable), rock cliff. Row 8: hedge, flower bed, well, haystack. Row 9: alien tentacle plant, broken alien machine, alien light pylon, cracked alien floor plate. Row 10: deep water with its shallow edge above (left, middle, right), deep water with its edge at the left, deep water, deep water with its edge at the right, a dock running up and down, the end of a dock, a dock running left and right, a mooring post. Row 11: deep water with its edge below (left, middle, right), a rowing boat (left half, right half), a coil of rope, crab pots, a rack of drying fish, a street lamp, a barrel of fish. Row 12: shallow water with a round bit of beach in one corner (top left, top right, bottom left, bottom right), deep water with a round bit of shallow water in one corner (the same four), coral on the reef (shallow water), shells and a starfish on the sand. The things that stand on the ground (bushes, rocks, stumps, fences, crates, the well, haystacks, alien crystals and plants) have a soft shadow down and to the right, drawn by `make_terrain_edges_art.py`. Solid (the hero cannot walk through): bush, rock, stump, the fences, crate, alien crystals, alien pod, cliff, hedge, well, haystack, tentacle plant, alien machine, pylon, deep water (but for a strip along its shallow edge, or its shallow corner), the end of a dock, posts, the boat, crab pots, the rack, the lamp and the barrel. The docks and the rope are not |
| `tilesets/overworld/overworld_edges.png` (384 x 1248, 12 pieces across) | Not painted into rooms: the game lays its pieces over the overworld tiles by itself. For each ground (water, sand, dirt, path, blue alien ground, pink alien ground, grass) four rows: the border along one side of a tile (north, east, south, west, three wavy shapes each), the shadows of those borders, the outer and inner corners, and the corners' shadows. Then the front faces of the mossy, grey and alien walls with the lit and dark wall edges, a row of wall shadows, and a row of small details for grass, dirt, sand and the two alien grounds. The exact order is written at the top of `make_terrain_edges_art.py`; keep it, as `tile_shading.gd` finds each piece by its square |
| `tilesets/overworld/islands_top.png` (384 x 384, 12 tiles across) | Every tile has a name: `raw_assets/maps/island_tiles.json` lists them with their place. First the grounds, four tiles of each so a field does not repeat: grass, jungle floor, sand, white sand, dirt, cobbles, black basalt, shallow water (safe to wade), deep sea (blocks the way) and lava (hurts). Then dock planks (both ways), rope bridges (both ways), two tiles each of the Jungle, Tide and Ember temple floors and the fort floor, then the walls (sandstone cliff, grey rock, basalt cliff, the Jungle, Tide and Ember temple walls, the fort wall: the game draws their front faces), a jungle thicket, a hedge and a palisade (their pictures show their own fronts). Last, the things that stand on the ground, each on every ground it can stand on, with a soft shadow: bushes and berry bushes, tall grass, flowers, rocks, shells, starfish, driftwood, dune grass, fan palms, coral, seaweed, lily pads, sea rocks, reeds, stepping stones, barrels, crates, fences, mushrooms, ferns, stone heads, volcanic vents (hurt), bones, temple and fort pillars, spikes (hurt), bollards, rope and rock pools. Bushes, grass, ferns, reeds and fan palms can be cut with the sword |
| `tilesets/overworld/islands_edges.png` (384 x 1280, 12 pieces across) | Not painted into rooms: laid over the island tiles by the game, like `overworld_edges.png` below, for water, dirt, sand, white sand, basalt, cobbles, grass and jungle; then the faces of the seven walls, the lit and dark wall edges, the wall shadows and the details for grass, jungle, sand, white sand, dirt and basalt. Where each piece is, is in the tile set's metadata (`islands_top.tres`), so `tile_shading.gd` reads it from there |
| `tilesets/interiors/interior_top.png` (256 x 352, a grid of 8 x 11 tiles) | Row 1: wooden floor, wooden floor (other joints), stone floor, wall top (the dark beam along the side and bottom walls), wall, wall with a window, wall with a bookshelf, wall with a fireplace. Row 2: rug top-left, rug top, rug top-right, doormat, wall with a painting, wall with a shelf, wall with a clock, striped wall. Row 3: rug left, rug middle, rug right, bed (top half), table with a candle, chair, barrel, potted plant. Row 4: rug bottom-left, rug bottom, rug bottom-right, bed (bottom half), dresser, clay jars, crate, stool. Row 5: iron stove, cauldron, bookcase, armour stand, wall with a weapon rack, wall with a banner, wall with a lit sconce, wall with a round shield. Row 6: table with bread and apples, sacks of grain, small round rug, candelabra, workbench, side table with flowers, stone floor with a drain, wooden floor with a trapdoor. Row 7: the bar (left end, middle, right end), a bar stool, kegs on a rack, wall with bottles, a round table, wall with a ship's wheel. Row 8: the shop counter (left end with scales, middle, right end with a cash box), wall with shelves of goods, a barrel of apples, sacks of flour, wall with fishing rods, a crate of fish. Row 9: an inn bed (head, foot), a night stand, the inn desk with a bell, wall with room keys, stone floor, wall with a mounted fish, a wash stand. Row 10: dark plank floor (plain, with a knot), a bench (left half, right half), wall with a dartboard, an upright keg, a lute on a stand, wall with a window on the sea. Row 11: the inn desk's left end (a candle) and right end (flowers), a table with cards, a barrel table, wall with a chalk menu, wall with a notice board, a potted fern, a crate of bottles. The tavern's furniture (rows 7 and 10, and row 11 from the card table on) stands on the dark floor, the rest on the plain floor. Solid: the wall top, all walls, bed, table, barrel, plant, dresser, jars, crate, stove, cauldron, bookcase, armour stand, food table, sacks, candelabra, workbench, side table, and all of rows 7 to 11 but the floors |
| `tilesets/caves/cave_side.png` (256 x 160, a grid of 8 x 5 tiles) | Row 1: grey stone, mossy stone, alien brick (all three solid), wooden plank (can be jumped through from below), cave wall and dark stone (background, no collision), lava with its surface (hurts), water (safe: the hero sinks to the bottom of a pool and walks on). Row 2: stone with moss on top, stone with crystals, earth, earth with grass on top (all four solid), metal grate (can be jumped through from below, like the plank), crate (solid), water surface (the top of a pool: safe), deep lava without a surface (hurts). Row 3, background pictures for the Background layer (no collision): stalactites, stalagmites, glowing crystals, mushrooms, torch, wooden beam (up-down), wooden beam (left-right), alien symbol. Row 4: cracked stone, dark basalt, castle bricks, castle bricks with ivy, stone with gold ore, ice (all six solid), wooden bridge and thin stone ledge (both can be jumped through from below, like the plank). Row 5, more background pictures (no collision): hanging chains, roots, waterfall, carved pillar, cobwebs, old bones, alien egg pods, alien wall panel |

What each tile does is stored in the tile set next to the sheet (the `.tres`
file with the same name). Open it in Godot to change it: double-click the
`.tres`, then use the **TileSet** panel at the bottom. **Physics** is the
collision shape (walls, floors, planks; a plank's shape is marked *one way*).
**Custom Data > hazard** marks tiles that hurt the hero, **water** the tiles
the hero wades through (and can fish in), **deep** (overworld only) the deep
sea off Meadow Harbor's docks, and **cuttable** (overworld only: tall grass
and bushes) the tiles a sword swing or spin attack cuts. A cut tile turns into the
plain grass tile (`CUT_PLANT_TILE` in `src/world/room.gd`) and sometimes leaves
a heart or a coin. Two more (overworld only) say how to shade the tiles:
**terrain** names the ground a tile shows (`grass`, `dirt`, `path`, `sand`,
`water`, `deep`, `lava`, `pink`, `blue` or `cliff`), or four names, for its
north, east, south and west sides, on a tile with an edge (a pond's shore is
`dirt grass grass dirt` at its top left corner). Where two grounds meet, the
higher one in the list at the top of `src/world/tile_shading.gd` runs onto
the lower one with a wavy border (grass over dirt, sand over water). Lava is
not in that list, so nothing is drawn over it and the whole square that hurts
shows. Leave it
empty for tiles that take no part (floors, bridges, docks). **raised** is
`block` for a wall that gets a front face and `ledge` for a hedge or cliff;
both cast a shadow. Give a new ground tile its terrain, or it gets no borders.
To add a tile, draw
it in an empty 32 x 32 square of the sheet (or make the sheet bigger by whole
tiles), then add it in the TileSet panel. Do not move tiles that are already
used: rooms find a tile by its square in the sheet.

**The font.** `pixel_font_5x7.png` holds the characters from space to `_` in
the order of the ASCII table, 16 per row, each in a 6 x 8 cell, drawn in
white from the cell's top left corner. Capitals are 7 pixels tall; most are
4 wide, wide ones (M, W, T ...) 5, narrow signs 1 to 3. Small letters are
shown as capitals. Redraw a character in its cell (white on transparent) to
change it, or change it in `raw_assets/ui/make_font.py` and run that script.
The game measures every letter, so text is spaced by the letters' real
widths (a space is 3 pixels), and it makes the rest from the same picture
when it starts (`src/ui/pixel_text.gd`): a soft shading from top to bottom,
a dark outline with a shadow (the **Shadow** box of a text node), and the
big title letters (tick **Big** on a text node: twice as big, with rounded
corners).

## 12. How a room is built

Every room is one scene in `src/world/` whose top node uses
`src/world/room.gd`. Its file name ends in `_top` for a top-down room or
`_side` for a side-view room (with gravity and jumping). Inside:

| Node | What it is |
|---|---|
| top node (for example `VillageTop`) | **Display Name** (shown on entry), **Side View** (on for platformer rooms), **Background Color**, **Music**, **Ambience** (small specks floating over the room: FIREFLIES, SPORES, DUST, EMBERS, SPARKS, LEAVES or WIND; NONE for nothing; drawn by `src/effects/ambience.gd`), **Dark** (see below), **Outdoors** (on for rooms under the open sky: rain falls there during a shower, drawn by `src/effects/rain.gd`, and it grows dark there at night, drawn by `src/effects/night.gd`; how often showers come is set in `src/core/weather.gd`, the time of day in `src/core/day_night.gd`), **Birds** (how many little birds peck about on the open ground of a top-down room, drawn by `src/effects/birds.gd`; 0 for none), **Clear Flag** and **Clear Message** (see below) |
| `Background` | only in side-view rooms: a TileMapLayer with tiles far behind, no collision |
| `Tiles` | the TileMapLayer you paint walls, floors and hazards on. The camera stays inside the painted area |
| `Entries` | one Marker2D per way in, named in PascalCase (`Start`, `West`, `Cave`). The hero appears there, standing on that point |
| `Exits` | one Area2D per way out, using `src/world/room_exit.gd`, with a rectangle CollisionShape2D over the way out. **Target Room** is the scene to go to, **Target Entry** the name of a Marker2D in that room |
| `Actors` | enemies, chests, signs, trees, pickups. Drag scenes from `src/entities/` into it. It sorts by height, so the hero walks behind trees |

Rules that keep rooms working:

- Put each entry point at least two tiles away from the exits of its own
  room, so the hero does not walk straight back out.
- Chests (**Chest Id**), crystals (**Barrier Id**), heart containers and
  pieces of heart (**Pickup Id**), locked doors (**Door Id**) and one-time shop items
  (**Sold Id**) each need a name no other one uses. GameState remembers them
  by that name, so an opened chest stays open.
- A chest's or shop item's **Item Id** is one of `sword`, `bow`, `coins`,
  `key`, `potion`, `bombs`, `heart_container`, `heart_piece`, `sword_upgrade`
  (the Golden Edge: the sword hits twice as hard), `bow_upgrade` (steel
  arrowheads: arrows hit twice as hard), `shield` (stops enemy shots that
  fly at the hero's front), `lucky_charm` (foes, plants and pots leave
  hearts twice as often), `wind_boots` (the hero runs faster and can dash
  again sooner), `lantern` (the hero sees further in dark rooms and can
  light braziers), `quiver` (the bow shoots three arrows at once),
  `bomb_bag` (the hero carries 40 bombs), `fishing_rod` (facing any water,
  the sword button casts a line and starts the fishing game), `feather_cloak` (in side-view
  rooms, holding jump while falling glides, and updrafts carry the hero up);
  **Amount** says how many
  coins, keys, potions, bombs or pieces of heart.
- Pieces of heart (`src/entities/pickups/heart_piece.tscn`): four make one
  more heart, so keep their number in all rooms a multiple of four (the game
  tests count them), and add each Pickup Id to `heart_pieces` in
  `data/world/journal.json` (section 18).
- In side-view rooms, put enemies and chests on top of a floor tile.

**Shadows and depth** (top-down rooms; nothing to set up). The room adds
three helpers by itself:

- **Shadows on the ground** (`src/effects/sun_shadows.gd`). Every body or
  area in `Actors` (the hero, creatures, villagers, trees, houses, pots,
  pickups, arrows) casts a shadow: its own picture laid flat, dark and
  slanted away from the light. In a room with **Outdoors** on the light is
  the sun, so the shadows follow the time of day; indoors they stay the
  same. For this to look right a thing's top node must sit **at its feet**
  (where it touches the ground), with the picture moved up by its Offset,
  as in every scene in `src/entities/`. To change one thing's shadow, select
  its top node and use the Inspector:
  - **Node > Groups**, add `no_shadow`: it casts none (a flat thing like a
    rug, or something that draws its own shadow).
  - **Metadata > Add Metadata**, a number named `shadow_height`: how tall it
    counts (1 is the height of its picture). The houses use 0.6, because
    their pictures also show the roof from above.
  - **Metadata**, a number named `shadow_lift`: how many pixels it floats
    over the ground (arrows use 28), so its shadow lies under it.
- **See-through tall things** (`src/effects/see_through.gd`). A
  StaticBody2D in `Actors` whose `Sprite` is at least 90 pixels tall (trees,
  houses, the lighthouse) fades while the hero stands behind it.
- **Cloud shadows** (`src/effects/cloud_shadows.gd`), only with **Outdoors**
  on: soft dark patches that drift over the room by day.

**Lifts and rotten planks** (side-view rooms, under `Actors`). A **lift**
(`src/entities/objects/moving_platform.tscn`) rides between where it is
placed and that spot plus **Travel** (in pixels: `(192, 0)` is six tiles to
the right, `(0, -320)` ten tiles up), taking **Trip Time** seconds each way
and waiting **Wait Time** seconds at each end; **Start Offset** (0 to 1)
sets lifts next to each other apart. In the editor a yellow line shows where
it goes. Its position is the middle of its top edge, 64 pixels wide; the hero
rides it and can jump up through it from below. A **rotten plank**
(`crumbling_platform.tscn`, 32 pixels wide, position at the middle of its
top edge) holds the hero for **Shake Time** seconds, then breaks and is back
**Return Time** seconds later. The Old Mine uses both.

**Springboards** (side-view rooms, under `Actors`). A springboard
(`src/entities/objects/springboard.tscn`, position at the middle of its
foot, on a floor or a plank) throws a hero who lands on it, or walks onto it,
up into the air at **Bounce Speed** pixels per second; with the jump button
held the throw is **Jump Boost** times as fast. At the standard settings a
throw lifts the hero's feet about 6 tiles (enough for a plank 5 tiles up)
and a held-jump throw about 8 (enough for 7 tiles up); a plain jump lifts
them about 3. Put a plank above a springboard and the hero flies up through
it and lands on top. The hero can jump through the board from below, like a
plank. The game tests check that springboards are only in side-view rooms
and stand on something. The Old Well uses five.

**Updrafts** (side-view rooms, under `Actors`). An updraft
(`src/entities/objects/updraft.tscn`) is warm wind rising from an alien vent.
Its position is the vent, at the middle of the wind's bottom edge: put it on
a floor. **Size** is the wind's width and how far up it reaches, in pixels
(`(96, 672)` is three tiles wide and 21 tiles high); rising streaks show it
in the game. A hero gliding with the `feather_cloak` (holding the jump
button while falling) inside it is carried up at **Lift** pixels per second
and hovers near its top; without the cloak, or without the jump button
held, it does nothing. Gliding, the hero sinks about 3 tiles a second while
moving about 5 tiles across, so a glide covers a gap about one and a half
times as wide as the drop. How slowly a gliding hero sinks and how hard the
wind pushes: the constants at the top of `src/entities/player/hero_glide.gd`.
Switch **Show Vent** off for wind that rises from the floor itself, and set
**Streak Color** for the colour of the rising streaks: the Old Mine's
"RisingHeat" over its first lava pit is an updraft with no vent and orange
streaks (the lava has no collision, so the updraft stands on the basalt
under it). The game tests check that updrafts, like springboards, are only
in side-view rooms and stand on something. The Gull Cliffs use one, the
Old Mine one and the Crystal Cave one (its "CaveVent", on the brick shelf).

**Clearing a room.** Give a room's top node a **Clear Flag** (for example
`woods_cleared`) and the game sets that flag once every enemy in the room has
been beaten in one visit; **Clear Message** is shown then. Creatures that turn
up later, such as the hatchlings that come out of alien eggs, count too: the
flag waits until they are beaten as well. Use the flag for a
quest: as a villager's Gift If and Last If, as an `until` in the journal
(section 18), or in an energy gate's Opened By. The Whispering Woods do this
for Rowan the hunter, and the Alien Hatchery opens its back chamber this way.
The game tests check that a room with a Clear Flag has enemies in it.

**A room that changes later.** A **RoomChange** node (the script
`src/world/room_change.gd` on a plain Node straight under the room's top
node) changes the room once **After** has happened (an item id or a saved
flag). **Tile Swaps** lists tiles by their place in the tile sheet (column,
row, counted from 0) and the tile that takes each one's place; **New Name**,
**New Background Color**, **New Ambience** (tick **Changes Ambience**) and
**New Music** change the room too. The Corrupted Fields have one: after the
end (`ship_escaped`) the pink and blue corrupted ground turns to grass and
dirt, the alien walls to mossy stone, the tentacle plants, crystals and pods
to rocks, and the room is called GREEN FIELDS, with a green colour and
fireflies. The Whispering Woods and the Hollow have one for their purple
ground too. Swap a solid tile for a solid one and a walkable tile for a
walkable one, so that no way opens or closes: the game tests check that
(lava stays lava and water stays water too), and that After can happen. A
way that opens later is blocked by something else instead, which
**Removes** takes away (paths from the room's top node): on the Sunny Shore,
the boulders Rockfall and Rockfall2 stand in a gap in the east cliff, and
the RoomChange there takes them away after the end, opening the way to the
Fallen Ship. The game tests check that every path in Removes exists.

**Dark rooms and braziers.** Tick **Dark** on a room's top node and the room
is pitch dark (`src/effects/darkness.gd` draws it with
`assets/shaders/darkness.gdshader`): the hero sees a small circle round
them, a much bigger and warmer one with the `lantern`. Wisps glow a little
in the dark. A **brazier** (`src/entities/objects/brazier.tscn`, its
position is the foot of its stand) needs a **Brazier Id** no other one uses;
walking up to it with the lantern lights it for good, and a lit brazier
lights up the dark round it (**Light Radius**). Once every brazier in the
room burns, the dark fades away and the whole room is lit, also on every
later visit. Give an energy gate the brazier ids in its Opened By to open
it with them, or a boss the ids in its Wakes After, as the Crypt Warden in
the Sunken Crypt has.
Anything else can give light too: put it in the group `lights` and give it
a `light_radius` (see the top of `darkness.gd`). The game tests check that
every brazier has an id of its own and stands clear of walls.

**Trials: a gong and waves of foes.** The Proving Ring
(`src/world/overworld/ring_top.tscn`) shows how. Put each wave's enemies
under a plain Node2D of its own in `Actors` (turn on **Y Sort** for it), named
for example `Wave1`, `Wave2`, `Wave3`. Put a **gong**
(`src/entities/objects/trial_gong.tscn`, its position is the middle of its
feet) in `Actors` and give it a **Trial Id** no other one uses; list the wave
nodes under **Waves**, in the order they come, and the energy gates that shut
while the trial is on under **Doors**. Give those gates the Trial Id in their
Opened By, so they open once the trial is won; any other gate with the Trial
Id in its Opened By (the one in front of the prize) opens then too. The waves
and doors sleep, hidden, until the gong is struck; each wave comes once the
one before it is beaten. **Start Message** and **Won Message** are what the
screen says (`{waves}` becomes the number of waves). **Appears After** keeps
the gong away until an item or a flag has happened, **Music** plays while the
trial is on, and **Prize Item** (an item id from `src/core/items.gd`) is
given when it is won. Only one trial in a room runs at a time.

The silver **ChampionGong** in the ring is the Champion's Trial after the end
(Appears After `ship_escaped`): its waves hold the Horned Brute, the Burrower
Queen and the Crypt Warden. A boss in a trial needs an empty **Boss Id**:
then it is not remembered as beaten (so it is there again next time), leaves
no heart container, does not seal the room and gives no boss message; its
health bar shows once its wave comes. The prize is the Champion's Crest
(`champion_crest`), which mends a heart every `mend_time` seconds
(`src/autoload/hero_stats.gd`) while no foe hurts the hero.

The game tests check that a gong has a Trial Id, that every wave holds
enemies, that every door opens with the Trial Id, that what Appears After
waits for can happen and that a Prize Item is a real item.

**Archery ranges.** Rowan's range in the Whispering Woods shows how. Put an
**archery range** (`src/entities/objects/archery_range.tscn`) in `Actors`
and give it a **Range Id** no other one uses; drag **targets**
(`src/entities/objects/archery_target.tscn`, its position is the foot of
its easel) onto the range node, wherever they should stand. Only arrows
count on a target. The first hit starts the clock (**Time Limit**, in
seconds, shown at the top of the screen); hit every target in time and the
range is won for good, and the hero gets the **Reward Item** (an id from
`src/core/items.gd`). When time runs out every target stands up again. The
game tests check that a range has an id, targets clear of walls and a
reward the game knows.

**Beds.** The cottage has one. The bed itself is drawn by the room's tiles;
put a **bed** (`src/entities/objects/bed.tscn`, which has no picture of its
own) in `Actors` on the floor right beside it. It works like a villager:
next to it a hint says SLEEP, and the sword button puts the hero to sleep
while the world waits. By day they wake at **Night Hour**, at dusk or at
night at **Morning Hour**, with every heart full. The hours slept move the
time of day on (`GameState.time_slept`, saved with the game) but are not
counted as time played. A bed with a **Price** (the inn's beds in Meadow
Harbor ask 10) takes that many coins a night and is refused without them;
with **Saves** ticked the game is saved when the hero wakes. Its **Prompt
Word** (REST 10) is the hint shown next to it. The game tests check that a
bed stands clear of walls and beside the bed tiles, and that its hours make
sense.

**Water for fishing.** With the rod the hero can fish by any water tile
(tiles with "water" on). What bites depends on the room's **Water Kind**
(on its top node): `fresh` (ponds and rivers, the default), `sea`, `alien`
(glowing pools), `deep` or `reef` (the shallows round Lighthouse Isle); each fish in `data/items/fish.json` lists the
`waters` it bites in. Tiles with **deep** on are `deep` whatever the room
says (`Room.water_kind_at()`): they are too deep to wade (they are solid),
so docks lead out over them. The fish of the sea bite there too, a third as
often (`FishingGame.DEEP_SEA_SHARE`), but never one with `needs` (like the
golden carp); the deep-sea fish and the starfin list `deep`. On a `reef` the
fish of the sea bite a third as often too; the reef fish and the moonray
list `reef`. A fish with `if` bites only once that flag is set (the moonray
waits for `lighthouse_lit`). A new fish
needs a picture: add a frame at the end of
`fishing_fish.png` (`raw_assets/sprites/make_fishing_art.py`). Fish go into
the hero's bag (the FISH page of the HERO screen, on Tab, shows it) and are sold to a villager with **Buys
Catch** ticked (Maren on the Sunny Shore, Tobin in Meadow Harbor). Each
day one kind of fish (never one worth nothing, never one with `needs`) is
the catch of the day and sells for `FishBag.DAY_BONUS` (3) times its
worth; buyers name it after they talk.

**Fishing spots.** Maren's post on the Sunny Shore shows how. Put a
**fishing spot** (`src/entities/objects/fishing_spot.tscn`) in `Actors` at
the water's edge (its position is the foot of the post; the ripples hang
below it, over the water). It works like a villager: next to it a hint says
FISH, and the sword button opens the fishing game
(`src/ui/fishing/fishing_game.tscn`) once the hero has the `fishing_rod`.
Without the rod it shows its **Talk** lines instead (say there that a rod is
needed). The fish, what each is worth, how often it bites and how hard it
pulls are in `data/items/fish.json`. Every kind caught sets the flag
`caught_` and its id (`caught_perch` ...), which villagers and the quest
journal can use. Once the fish log holds `Items.FISH_LOG_FOR_LINE` kinds
(8), the flag `seasoned_angler` is set: Captain Corwin's **Gift If** in
`harbor_top.tscn` waits for it (his lines are in
`data/dialogue/corwin.json`). The `sturdy_line` drains the catch bar more slowly and the
`shiny_lure` shortens the wait and doubles how often fish worth coins with
a **weight** of at most 15 bite, and with the `golden_hook` the catch bar
fills faster (`fishing_game.gd`). The game tests check
the whole game: the rod, a bite, the perfect hook, the balance bar, a run
mashed through and one lost, landing a fish, a fish that gets away,
the golden carp, the deep-sea fish, the starfin, the line and the lure.

**Rowing boats.** A rowing boat (`src/entities/objects/row_boat.tscn`)
takes the hero to another room across the water, like the boat on Meadow
Harbor's first dock that goes to Lighthouse Isle. The boat itself is drawn
with the boat tiles; put the RowBoat node in `Actors` on the dock beside them
(where the hero can stand) and set **Target Room** and **Target Entry** (a
Marker2D in that room). Next to it a hint says ROW and the sword button rows
across. Give the other room a boat back.

**Houses.** A house in a room (`src/entities/objects/house.tscn`) leads to its
own room in `src/world/interiors/`. Select the house and set **Interior Room**
(the scene inside) and **Interior Entry** (a Marker2D in that scene, usually
`Door`). Turn on **Locked** and give a **Door Id** for a house that needs a
key. The door is the arched door in the house picture, 20 pixels left of the
house's middle. Put an entry point in the outside room just below the door,
and an exit in the gap of the interior's bottom wall that leads back to it.
The buildings of Market Row (`general_store.tscn`, `tavern.tscn`, `inn.tscn`,
`casino.tscn`, `furniture_shop.tscn` in `src/entities/objects/`) are houses
too, with their own pictures: their **Door** node sits on the door of the
picture (48 pixels left of the middle for the store, 55 for the furniture
shop, in the middle for the tavern, the inn and the casino), and the lamp by
the door follows it.
Interiors use `tilesets/interiors/interior_top.tres`; a room smaller than the
screen is shown in the middle with the Background Color around it.

**A new room:** in the FileSystem dock, right-click a room of the same view
and choose **Duplicate**, give it a name ending in `_top.tscn` or
`_side.tscn` (for example `cave_02_lake_side.tscn`), change the Display Name, repaint the Tiles, and move the
entries and exits. Then add an exit to it from an existing room, and an exit
back. Put it on the map: open `data/world/world_map.json` in a text editor
and add a place for it under `places` (an `id`, a short `name` in capitals,
its grid position `x` to the right and `y` down, and its `room` path), plus a
line under `paths` for each way to a neighbour (`"a"` and `"b"` are the two
ids). The map has room for four columns and five rows (`y` from -2 to 2
today); keep new places inside that, or the boxes run into the text under
the map. A house or other room inside a place goes under `inside` instead, with
the id of the place it is in. A place whose room has a waystone also gets
`"waystone"` with the stone's Stone Id (section 19). Finally add its path to the `ROOMS` list at the
top of `tests/game_test_base.gd`: the game tests then check that its entry points
are not inside walls, that its exits lead to real rooms and entry points, that
it has a Music track and that it is on the map.

## 13. Sound and music

Every sound and tune of the base game was made by the Python scripts in
`raw_assets/audio/synth/` (its README says how to run them and how to change
a tune). Replace any of them by saving your own file over it, with the same
name.

| Music (`assets/audio/music/`) | Plays in |
|---|---|
| `village_theme.ogg` | Title screen, Meadow Village |
| `fields_theme.ogg` | Corrupted Fields |
| `cave_theme.ogg` | Crystal Cave, Sea Grotto, Sunken Crypt, the Old Well |
| `mine_theme.ogg` | The Old Mine |
| `boss_theme.ogg` | Alien Lair, the Hollow, the Proving Ring |
| `mothership_theme.ogg` | Alien Mothership, Alien Hatchery |
| `final_boss_theme.ogg` | The Core (the final boss), the escape from the falling ship, the Champion's Trial |
| `beach_theme.ogg` | Sunny Shore |
| `house_theme.ogg` | Cozy Cottage, Old Storehouse |
| `shrine_theme.ogg` | Forgotten Shrine |
| `woods_theme.ogg` | Whispering Woods |
| `night_theme.ogg` | Every outdoor area at night, instead of its own music (`src/effects/night.gd`) |
| `victory_fanfare.ogg` | Once, when the final boss falls |

**A room's music:** open the room, select its top node and drag a track from
`assets/audio/music/` onto **Music** in the Inspector. Leave Music empty to
keep the music of the room before. The title screen's track is the Music of
the Main node in `src/main/main.tscn`.

**Sound effects** live in the sub-folders of `assets/audio/sfx/` and are
listed by name in `SOUNDS` at the top of `src/autoload/sound.gd`. A script
plays one with a line like `Sound.play(&"coin")`. To add a sound, put the WAV
file in the right sub-folder, add a line to `SOUNDS` (a short name and the
file's path), and play it by that name. The game tests check that every sound
in the list loads.

**Volumes:** music and sound effects have separate volumes, kept on the
player's computer in `user://settings.cfg` (section `[audio]`, `music` and
`sounds`, from 0.0 to 1.0). While the game runs from the editor, the Audio
panel at the bottom of the screen shows them as the buses "Music" and
"Sounds".

## 14. Villagers

A villager is the scene `src/entities/npcs/villager.tscn` placed in a room
(under its Actors node). Their pictures are in `assets/sprites/npcs/`: two
48 x 80 pictures side by side (the second one breathing in), the feet at the
bottom middle. The base game's villagers were drawn by
`raw_assets/sprites/make_villagers.py`, Bessie the goat by
`raw_assets/sprites/make_goat.py`, in the hero's style: every part (shirt,
sleeves, hands, head, hair, hat ...) shaded on its own from the top left in
five tones, soft dark lines between parts and a black outline round the
whole person, then faces with glinting eyes, brows and noses, strands of hair
and beard, buttons, cuffs, folds, belt buckles, stitches and the details of
what each one holds. To change a villager's colours or clothes, edit their
entry in the `VILLAGERS` list at the bottom of the script and run it again
(the command is at its top).

**Portraits.** While a villager talks, the dialogue box shows their portrait:
a 96 x 96 bust in a frame on the box's left edge. Each portrait in
`assets/ui/portraits/` has three frames side by side (288 x 96): mouth shut,
mouth open and eyes shut; the box opens and shuts the mouth while the words
appear and blinks now and then. A portrait has the same file name as the
villager's picture (`elder.png` for `sprites/npcs/elder.png`), so the game
finds it by itself; to use another one, drag it onto the villager's
**Portrait** in the Inspector. The portraits were drawn by
`raw_assets/ui/make_portraits.py` with each villager's colours (it reads
them from `make_villagers.py`) and the touches in its `EXTRA` list (eye
colour, background, wrinkles, freckles, flour, soot ...). A new villager
needs a portrait too: the game tests check that every person or animal in
the rooms has one with three 96 x 96 frames. Draw it yourself, or add the
villager to both scripts and run them again.

| Picture | Who |
|---|---|
| `elder.png` | Elder Wren (village) |
| `guard.png` | Guard Oswin (village) |
| `farmer.png` | Farmer Bram (village) |
| `baker.png` | Baker Mira (village) |
| `child.png` | Pip (village) |
| `fisher.png` | Old Nell (Sunny Shore) |
| `hunter.png` | Rowan the hunter (Whispering Woods) |
| `miner.png` | Doran the miner (village) |
| `angler.png` | Maren the angler, who gives the fishing rod (Sunny Shore) |
| `goat.png` | Bessie, Farmer Bram's goat (Corrupted Fields, then back on the farm) |
| `seer.png` | Orla the seer (village); her scene is `fortune_teller.tscn` |

**Adding a villager:** in Godot, open the room, drag `villager.tscn` from the
FileSystem dock onto the Actors node, move it where they should stand (the
node's position is their feet) and fill in the Inspector:

- **Speaker Name:** shown in the dialogue box, in capitals.
- **Picture:** drag a picture from `assets/sprites/npcs/` onto it.
- **Portrait:** leave it empty to use the portrait with the picture's file
  name from `assets/ui/portraits/`.
- **Talk:** one entry per box of text. A long entry is split over several
  boxes by itself. Use capitals, digits and simple punctuation (the pixel
  font has no small letters); `{attack}`, `{jump}`, `{shoot}`, `{dash}` and
  `{move}` become the player's own buttons.
- **Later If** and **Later Talk:** once the hero has the item named in Later
  If (`sword`, `bow` ...) or once the chest, door or boss with that id is
  done (`horned_brute`, `village_storehouse_door` ...), the villager says
  Later Talk instead of Talk.
- **Last If** and **Last Talk:** the same, and they win over Later Talk.
- **Dialogue File:** for a villager with a lot to say over the whole story,
  pick a `.json` file in `data/dialogue/` here instead (Elder Wren uses
  `elder_wren.json`; Baker Mira, Pip and Orla the seer have theirs too). Talk, Later Talk and Last Talk are then not used. The
  file holds a list of `stages`; each has an `if` and its `lines`, and the
  **last** stage whose `if` has happened is said, so keep them in story
  order. `if` is an item id or a flag like Later If, empty for the first
  stage, or a list (`["earth_stone", "sea_stone"]`: all of them must have
  happened). A stage can also save a flag when it is said (`"sets":
  "kingstones_told"`), which the QUESTS page and other villagers can wait
  for. The game tests check that every id a stage waits for can happen.
- **Prompt Word:** the word in the hint above the head (TALK; the fishing
  post says FISH). **Faces Hero:** turns the picture to look at the hero
  standing near (off for things that are not people). **Buys Catch:** the
  villager buys the fish in the hero's bag: while it holds any, talking
  sells them all and the villager says what they paid.

**Small quests** use the **Quest** group in the Inspector. Bessie the goat is
the example: Farmer Bram asks you to find her; talking to her in the fields
sets a flag, she leaves, appears on the farm, and the farmer pays you.

- **Sets Flag:** talking to this villager sets this flag (`goat_found`).
  Other villagers can then use it in Later If, Last If, Shown If ...
- **Shown If:** the villager is only in the room once this has happened
  (Bessie on the farm). If it happens while the hero is in the room, the
  villager appears in a puff (Captain Aldric when the Crypt Warden falls). **Hidden If:** the villager leaves in a puff once this
  has happened, after the conversation ends (Bessie in the fields).
- **Night Only:** the villager is there only at night (see "Outdoors" in
  the room settings); by day they are away. If night falls or the morning
  comes while the hero is in the room, they come or go in a puff. Vesper
  the stargazer in the village is one.
- **Gift If, Gift Item, Gift Amount, Gift Id:** once Gift If has happened,
  the next conversation hands over the gift (an item id such as `coins` or
  `potion`, and how many), only once. Gift Id is the name the game remembers
  that by, so no chest or other gift may use it. The gift comes without a
  message of its own: say what it is in the lines the villager speaks then.

**Lost things** are quest items (`src/entities/pickups/quest_item.tscn`):
walking over one picks it up, saves its **Item Flag** and shows its
**Message**. Old Nell's lucky shell in the Sea Grotto is one: its Item Flag
`lucky_shell_found` is Nell's Last If and Gift If, so she thanks you and
hands over a potion. **Picture** changes what it looks like (the shell is
`assets/sprites/items/lucky_shell.png`, drawn by
`raw_assets/sprites/make_shell_art.py`). Doran's lucky pickaxe in the Old
Mine works the same way: its Item Flag `pickaxe_found` is Doran's Last If
and Gift If, and his gift is the `lucky_charm`.

**Star shards** (`src/entities/pickups/star_shard.tscn`) are for Vesper the
stargazer's quest. Three lie in the kingdom, in the fields, the woods and on
the shore, each with its own **Pickup Id** (`star_shard_fields`,
`star_shard_woods`, `star_shard_shore`, listed in `SHARDS` in
`star_shard.gd`). By day there is nothing to see; at night a shard twinkles
and glows, and walking over it picks it up. Once all three are found the
flag `star_shards_all` is set: it is Vesper's Gift If, and the gift is the
`moon_pendant`. To move a shard, drag its StarShard node in its room.

**The dog and buried things.** The stray dog in the Whispering Woods
(`src/entities/npcs/stray_dog.tscn`, a villager with a script of its own)
sets the flag `dog_adopted` when petted (its **Sets Flag**, and also its
**Hidden If**), then gets up as the hero's dog (`src/entities/npcs/dog.gd`).
From then on the game puts the dog beside the hero in every top-down room.
It smells three kinds of things near the hero: a **DigSpot**
(`src/entities/objects/dig_spot.tscn`), which it digs up; a piece of heart
or a cracked wall, at which it barks. A DigSpot shows nothing until it is
dug up; then it leaves a small hole. Drag one into a room's `Actors`, on open
ground the dog can walk round, and give it a **Pickup Id** from `SPOTS` in
`dig_spot.gd` (each used once), an **Item Id** (`coins`, `potion` ...) and
an **Amount**. The quest `dog` in `data/world/journal.json` waits for every
id in `SPOTS`: add a new id to both. Buried things in side-view rooms are
never found, because the dog stays out of those.

**Orla the seer** (`src/entities/npcs/fortune_teller.tscn`, a villager
with a script of her own) sells hints. The first talk is free and says
**First Talk**. After that, for **Price** coins she says **Talk** and then
the hint for the first secret or piece of heart not found yet, from the
`hints` list in `data/world/journal.json` (see "The quest journal"). A hint
is paid for once: she repeats it for free until that thing is found. With
too few coins she says **Poor Talk**, and once everything is found **Done
Talk** (a hint whose `gone_after` has happened is skipped). Write `{price}` in her lines for the price. With a **Dialogue File**
(she has `data/dialogue/orla_seer.json`), what she says before a paid hint
comes from its stage for the story so far instead of Talk.

**After the end.** Once the hero has escaped the falling ship (the flag
`ship_escaped`), a saved game goes on in the village. The five knights stand
there on the village road: villagers named KnightCedric, KnightIsolde,
KnightGareth, KnightBrenna and KnightOsric, each with **Shown If**
`ship_escaped`. The last stage of each villager's Dialogue File waits for the
same flag, and Captain Aldric's Last Talk says the knights are home. The
welcome sign by the start (HintSign) has **Later If** `ship_escaped` and a
**Later Message** that welcomes the hero home: any sign
(`src/entities/objects/hint_sign.tscn`) can change its words that way.

The game tests check that every villager has a picture, has something to say
(Talk, or a Dialogue File whose first stage is said from the start) and does
not stand inside a wall, that every quest item has an Item Flag and
a message, that the lucky shell can be picked up, that Doran gives his
lucky charm for his pickaxe, and that Orla's first talk is free, a hint
costs her price once and she knows when everything is found.

## 15. Bombs and cracked walls

Bombs are counted like potions (the number next to the bomb under the
hearts). The bomb button (E or I, gamepad Y) sets one down in front of the
hero; it blinks for a moment, then blows up. The blast hurts enemies and
breaks cracked walls, and costs the hero a heart if they are still standing next
to it. A sword or arrow only chips a cracked wall, with a hint that a blast
could break it. Crystals ignore bombs: they still need arrows.

How long the fuse burns, how far the blast reaches and how much it hurts are
in the Inspector of `src/entities/projectiles/bomb.tscn` (Fuse Time, Blast
Radius, Blast Damage, Self Damage).

**Adding a cracked wall:** drag `src/entities/objects/cracked_wall.tscn` onto
a room's Actors node. Its position is the bottom middle of the wall. In the
Inspector give it a **Wall Id** no other chest, door or wall uses (so it stays
broken), and a **Picture**: `cracked_cliff.png` for the beach cliff,
`cracked_rock.png` for cave walls and the grey stone of the Sunken Crypt,
`cracked_alien_wall.png` for alien bricks,
or your own. The wall takes the size of its
picture. Put it over a gap in the wall tiles, with whatever it hides behind
it: on the beach, the cave mouth picture and the exit to the Sea Grotto.
**Rubble Color** is the colour of the stones that fly off. If the wall hides
a secret place, add its Wall Id to `secrets` in `data/world/journal.json`
(section 18), so the QUESTS page and the victory screen count it.

The game tests check that every cracked wall has a Wall Id and a picture.

## 16. Portals and energy gates

**A portal** (`src/entities/objects/portal.tscn`) is a room exit with a
swirl drawn on it: walking into it takes the hero to **Target Room**, to the
entry point named in **Target Entry**, like any exit. With **Appears After**
set to the id of a boss, chest, door or wall (for example `horned_brute`),
it stays hidden until that has happened, then opens with a flash. Leave it
empty for a portal that is always open. **Outer Color** and **Inner Color**
change the swirl. Drag it onto a room's Actors node; its position is the
ground in the middle of the swirl. Put the target room's entry point at
least two tiles away from that room's own exits and portals, so the hero
does not bounce straight back. **Gone After** works the other way round: once
that has happened, the portal is closed for good (the portal in the lair is
gone after `ship_escaped`, the escape from the falling ship).

**Needs Items** is a list of item ids the hero must all carry to go
through. Until then an open portal burns red, throws the hero back and
shows **Locked Message**; once they are all carried its light turns gold.
The portal in the Alien Lair needs the three Kingstones (`earth_stone`,
`sea_stone`, `sun_stone`). The burning and golden colours are the
constants at the top of `src/entities/objects/portal.gd`.

**The Kingstones** (`src/entities/pickups/kingstone.tscn`) are the three
stones of the story ([docs/STORY.md](STORY.md)). The Earth stone floats in
a glow at the far end of the Old Mine, the Sea stone in the Hopper Den; the
Sun stone is not a Kingstone node but Captain Aldric's gift (his **Gift
Item** in the Sunken Crypt, see section 14). **Item Id**
says which stone it is; with **Appears After** set to a boss id (the Sea
stone waits for `great_hopper`) it stays hidden until that boss falls, then
appears with a flash. The hero keeps a stone once taken, so it needs no id
of its own; each stone lies in exactly one room or is one villager's gift
(the game tests check it).
Their pictures (`assets/sprites/items/kingstones.png`, three 22 x 22 frames,
and the icons `icon_earth_stone.png`, `icon_sea_stone.png`,
`icon_sun_stone.png` in `assets/ui/icons/`) are drawn by
`raw_assets/sprites/make_kingstone_art.py`. The HUD shows three sockets for
them under the sword and bow once Elder Wren has told their story
(`src/ui/hud/hud_bar.gd`).

**An energy gate** (`src/entities/objects/energy_gate.tscn`) blocks a
doorway until everything in **Opened By** has happened. Opened By is a list
of ids: crystals (their Barrier Id), chests, doors, walls or bosses. Each
time one more is done the gate tells the hero how many are left. Give it a
**Gate Id** no other thing uses, so it stays open. **Size** is the size of
the field (64 x 32 fills a doorway two tiles wide); its position is the
bottom middle. On the mothership the gate waits for `ship_crystal_west` and
`ship_crystal_east`, the two power crystals. **Color** changes the field,
**Label** is what the messages call it ("THE ENERGY GATE FLICKERS") and
**Hint** is what the hero is told when hitting it; the old seal in the
Forgotten Shrine is a gold gate with the label `OLD SEAL`. Turn **Announce**
off for a gate that should open without a message of its own: the purple
`ALIEN SEAL` in the Hollow waits for `burrower_queen`, and the queen's fall
already says the seal breaks. The red `ALIEN DOOR` on the east side of the
Alien Lair waits for `horned_brute`, and the cyan `CHAMBER DOOR` in the Alien
Hatchery for the room's Clear Flag, `hatchery_cleared`. The `CRYPT SEAL` in
the Sunken Crypt waits for the Crypt Warden (`crypt_warden`). In the Proving Ring the orange `ARENA GATE` in the
doorway and the gold `PRIZE GATE` in the north wall both wait for the
trial's id, `ring_trial`; the gong keeps the arena gate away until the
trial starts (section 12, "Trials"). A gate whose Opened By
has all happened before the hero comes in (for example in a save from before
the gate was added) is simply not there.

**Boss rooms seal themselves.** A room with a living boss (an enemy with a
**Boss Name** and a **Boss Id**) puts a red `ALIEN SEAL` gate over every one
of its exits by itself, says so in a message, and the seals shut down when
the boss falls, so the hero cannot walk out of the fight. Nothing needs to
be placed by hand. An exit that already has a gate waiting for the boss
within three tiles of it (like the seal in the Hopper Den) keeps just that
one. The seal's colour and message are `SEAL_COLOR` and `SEAL_MESSAGE` at
the top of `src/world/room.gd`. A boss that only wakes later seals the room
when it wakes.

**The Crypt Warden** (`src/entities/bosses/crypt_warden.tscn`) kneels
asleep and cannot be hurt until everything in its **Wakes After** has
happened (in the Sunken Crypt: the four brazier ids, `crypt_brazier_nw`,
`_ne`, `_sw` and `_se`). Each one lit makes it stir; with all of them it
rises, gets its health bar and seals the room. In the Inspector: Walk Speed
and Walk Time (how long it walks before it charges), Charge Speed, Stun
Time, Swing Range (how close the hero must be before it raises its sword),
Swing Reach, Swing Damage and Brood Size (hatchlings it keeps around below
half health). When it falls, a villager in the room whose Shown If is its
Boss Id (`crypt_warden`) appears where it fell: Captain Aldric.

**Alien pods** (`src/entities/objects/alien_pod.tscn`) hold the captured
knights on the mothership. Each has a **Pod Id** no chest or door uses
(`pod_cedric` ...), a **Knight** (the row of `alien_pods.png`: 0 Cedric,
1 Isolde, 2 Gareth, 3 Brenna, 4 Osric), **Hits** (how many it takes to
break, 3), a **Gift Item** with **Gift Amount**, and a **Freed Message**
that says who is free and what they give (the gift comes without a message
of its own). Any hit counts: the sword, an arrow or a bomb blast. The knight
by the portal is a villager whose Shown If is the Pod Id, so they appear in
a puff when the glass breaks. A broken pod stays broken. The QUESTS page
has "THE CAPTURED KNIGHTS", done once all five pod ids are set.

**The final boss** is the Overmind (`src/entities/bosses/overmind.tscn`).
When the hero carries the three Kingstones, they fly into its shield a
moment after the fight starts and shatter it for good; from then on its eye
stays shut while its wisps live and opens once they are gone (a hero
without the stones, which the portal does not let through, would meet the
old shield that drops every few seconds). The stones' timing is in the
`STONE_` constants at the top of `src/entities/bosses/overmind.gd`.
In the Inspector: Shield Time and Open Time (seconds the shield stays up and
the eye stays open), Attack Gap, Shot Speed, Max Wisps (the wisps that guard
its shut eye) and, under Enemy, Max Health and Boss Name (the name over its health bar at the top of the screen;
any enemy with a Boss Name gets that bar). Boss Title is the line of words
under the boss's name on the title card that comes up across the middle of
the screen when its fight starts (`src/ui/hud/boss_intro.gd`; keep it short,
about 30 letters). Beating the boss named `FINAL_BOSS` in `src/main/game.gd` starts the
the escape from the falling ship, then the ending pages (section 21) and the
victory screen; any other boss only opens the way on (the Horned Brute opens
the portal) or leaves a heart container (the Burrower Queen in the Hollow).
What the screen says when one of them falls is in `BOSS_MESSAGES` in
`src/main/game.gd`, by the boss's **Boss Id**.

**The escape.** When the Overmind falls, `src/main/ship_escape.gd` takes
over: a clock at the top counts down, the ship shakes, pieces of the ceiling
crash down round the hero (`src/effects/falling_wreck.gd`: a shadow and a red
ring, then a hit of one heart), and the aliens in the ship's rooms have fled.
Through the portal home the adventure is won; when the clock runs out the hero
tries again from the core. Its settings are the `@export` lines at the top of
`ship_escape.gd`: Escape Time (seconds), Wreck Gap (seconds between falling
pieces), Wreck Spread (how far from the hero they land) and Shake Gap. The
heaps of wreckage in the great hall are **ShipWreck** nodes
(`src/entities/objects/ship_wreck.tscn`) in
`src/world/dungeons/dungeon_02_mothership_top.tscn`: they show only during the
escape. Untick **Escape Only** and a heap is always there, like the burning
heaps on the beach of the Fallen Ship (`fallen_ship_top.tscn`). Move one, or set its **Size** (width and height in pixels) in the
Inspector; the editor draws it. Keep a way round them to the portal. A saved
game that stopped in the middle of the escape starts it again.

The game tests check that every portal leads to a room and an entry point
that exist and that every energy gate has a Gate Id and an Opened By list,
and they play the whole ending: the brute, the burning portal, the three
Kingstones, the gate and the Overmind.

## 17. Push-block puzzles

**A stone** (`src/entities/objects/push_block.tscn`) is a block the hero
pushes in top-down rooms: walking into it for a quarter of a second slides it
one tile the other way, unless a wall, water, lava, an object or an enemy is
in the way. Put its position in the **middle** of a tile (for example
`(208, 208)` for the tile in column 6, row 6) and give it a **Block Id** no
other thing uses.

**A socket** (`src/entities/objects/block_socket.tscn`) is a hole in the
floor. A stone pushed onto it drops in and stays there for good: the
socket's **Socket Id** and the stone's Block Id are saved as done. Put its
position at the **top middle** of a tile (`(208, 192)` for the same tile):
its picture hangs below that point, so the hero and the stones are always
drawn over it.

To make a puzzle, add stones and sockets to the room's Actors node, then an
energy gate (section 16) with every Socket Id in its Opened By list. Stones
that are not in a socket go back to where they started each time the hero
enters the room, so a stone pushed into a corner is never a dead end: leave
and come back. Say so on a sign. **Push Delay** (how long the hero must push)
and **Move Time** are in the Inspector.

The puzzle in the Forgotten Shrine (`src/world/overworld/shrine_top.tscn`)
has three stones and three sockets. The game tests check that every stone
and socket has an id and stands on the tile grid clear of walls, that no
room has more sockets than stones, and they push a stone by walking into it,
stop one at a pillar, drop one into a socket and break the seal.

## 18. The quest journal

The **QUESTS** page of the HERO screen (section 22; QUESTS in the pause
menu opens it) lists the main quest and every side quest the hero has heard
of, each with a dot for every step and the place where it goes on; its tip
tells what to do next. Finished quests move to the end with a green tick.
The page is `src/ui/menus/quests_page.gd`; its pictures (the crown of the
main quest, the note of a side quest, the tick and the chest of the
secrets) are drawn by `raw_assets/ui/make_ui_icons.py`. It reads
`data/world/journal.json`; open it in a
text editor (or in Godot, which shows `.json` files as text).

Each quest under `quests` has an `id`, a `title` in capitals, a `known_if`,
a list of `steps` and a `done` text:

- `known_if` says when the quest shows up: an item id (`sword`, `bow` ...)
  or a flag. Leave it empty (`""`) to show the quest from the start. A
  villager's **Sets Flag** is the usual way: Farmer Bram sets `goat_asked`
  when you talk to him.
- Each step has an `until` and a `text`. The page shows the text of the
  first step whose `until` has not happened yet. `until` is an item id or a
  flag, or a list of them in square brackets (`["fields_crystal_top",
  "fields_crystal_bottom"]`): the step is done once all of them have
  happened.
- A step's `where` is the `id` of a place in `data/world/world_map.json`
  (`village`, `cave`, `shore` ...) where that step happens. The map in the
  pause menu marks it: a gold diamond for the main quest, a small dot for
  the others, and the QUESTS page names the place. Leave it out for no
  mark. A room "inside" another place on
  the map (the Old Well is inside `village`) uses that place.
- `done` is shown once every step is done.

A flag is the **id** of something that happened: a chest's Chest Id, a
crystal's Barrier Id, a gate's Gate Id, a cracked wall's Wall Id, a boss's
Boss Id, a socket's Socket Id, a villager's Sets Flag or Gift Id, a quest
item's Item Flag, or `visited_` plus a room's file name without `.tscn`
(`visited_shrine_top`). Keep each text short: it must fit in two lines of 46
letters.

`secrets` lists the ids counted as SECRETS on the QUESTS page and on the
victory screen (cracked walls that hide places, the shrine's seal, and
hidden chests such as `mine_savings`), and
`heart_pieces` the Pickup Id of every piece of heart. Add a new secret or
piece of heart there too, and a hint for it to `hints`: Orla the seer in the
village sells these, the first one not found yet, so keep the list in the
order a player finds things (easiest first). Each hint must fit in one
dialogue box (four lines of 48 letters); write `{jump}`, `{attack}` ... to
name the player's buttons. Each hint also names its `where`: the id of the
place on the map (from `data/world/world_map.json`) where that thing is.
With the scout eye, the map puts a pink sparkle on every place that still
hides something. `gone_after` (optional) is an id after which that thing can
no longer be reached: the secret room of the mothership has
`ship_escaped`, so after the end Orla does not sell its hint and the map
does not mark it. The game tests check every `where` and `gone_after`. The victory screen's COMPLETE percentage counts
every quest, every secret and every piece of heart in this file the same,
so a new quest added here counts towards it at once.

The game tests check that every id in the file is an item or a flag that
something in the rooms sets, that every text fits, that `heart_pieces`
lists every piece of heart in the rooms, and that `hints` holds exactly one
hint for every secret and piece of heart. They also check that a quest shows
up once heard of, moves on step by step and moves to the end when done.

## 19. Waystones

A waystone (`src/entities/objects/waystone.tscn`) is an old standing stone
the hero wakes by walking up to it. Once awake, the map in the pause menu
marks its place, and picking it there (arrow keys and Enter, or a click)
sends the hero to it from anywhere, except while a boss is fighting in the
room. The base game has one in the village, the fields, on the shore, in the
woods and in the Hollow.

**Adding a waystone:** in Godot, open the room, drag `waystone.tscn` onto
the Actors node and move it where it should stand (the node's position is
its foot). Then:

- Give it a **Stone Id** no other waystone uses, such as `mine`.
- Add an entry point named `Waystone` under the room's `Entries` node, a
  tile below the stone and one to the side (so the hero does not hide the
  stone), clear of trees and walls: the hero arrives there.
- In `data/world/world_map.json`, add `"waystone": "mine"` (its Stone Id) to
  the place of that room.

The game remembers an awake stone by the flag `waystone_` plus its Stone Id
(`waystone_mine`). The game tests check that every waystone has an id of its
own, stands clear of walls, has its `Waystone` entry (with nothing solid
on it) and is listed for its
place on the map, and that waking one and travelling by the map works.

## 20. The creature book

The **CREATURES** page of the HERO screen (Tab, or CREATURES in the pause
menu) has a box for every kind of enemy, listed in `data/world/bestiary.json`
in the order shown (seven boxes to a row). Its tip shows the picture, the
name, how many were beaten and the `text`. Each entry has:

- `id`: the file name of the enemy's scene without `.tscn`
  (`alien_walker`). The game counts every enemy beaten by this name, and
  saves the counts with the adventure.
- `name`: shown once the hero has beaten one.
- `scene`: the enemy's scene. The page shows the picture of its `Sprite`
  node, at half size (one real pixel per picture pixel); a picture too big
  for its box (the largest bosses) is shown at a quarter.
- `frame`: which frame of that picture to show (0 is the first; the
  burrower's frame 2 shows it out of the ground).
- `text`: a tip about it, at most two lines of 46 letters.

**A new enemy:** add an entry for it. The game tests check that every scene
in `src/entities/enemies/` and `src/entities/bosses/` is listed, that each
entry's `id` matches its scene's file name and has a picture, and that every
tip fits.

## 21. The opening story

After NEW GAME and a save slot the game tells a short story before the first room
(`src/ui/menus/story_intro.tscn`). Its pages are in
`data/dialogue/story_intro.json`, a list of `pages` shown in order. Each page
has:

- `picture`: a `res://` path to a PNG of exactly 300 x 130 pixels. The game
  shows it twice as big, so one pixel of the picture is a 2 x 2 block on the
  screen, the same size as a pixel of the menu text. Put new pictures in
  `assets/ui/menus/`.
- `text`: the story under the picture. The game breaks it into lines by
  itself, between words: it must fit in three lines of 48 letters (about
  140 letters).

To change the story, edit the text; to add a page, add an entry. The game
tests check that every picture loads and has the right size, and that every
text fits.

**The ending** works the same way. When the final boss falls, the game opens
`src/ui/menus/story_ending.tscn`, whose pages are in
`data/dialogue/story_ending.json` (the same `picture` and `text` for each
page). In the Inspector of that scene: Data File (the pages), Next Scene (what
opens when the pages end: the victory screen), and Music with Music Delay
(the village tune, started once the victory fanfare is over). The pictures
are drawn by `raw_assets/ui/make_story_art.py`, like the opening ones.

## 22. The HERO screen: items and upgrades

**Tab** (or Back / Select on a gamepad) opens the **HERO screen**, and the
CHARACTER, ITEMS, QUESTS, CREATURES and FEATS lines of the pause menu open it
too. It has seven pages, picked with its tabs (Q and E, the shoulder buttons,
1 to 7, or a click): HERO (the level, the stats and the points to spend),
ITEMS, UPGRADES, QUESTS (section 18), FISH, CREATURES (the creature book,
section 20) and FEATS (section 23). Every box on every page has an icon; resting the mouse on it,
or moving to it with the arrows, shows a tip with its name and what it does
(a page opens without a tip, and the tip goes away when the mouse leaves the
boxes: `_pointing` in `hero_screen.gd`).
The screen is built in `src/ui/menus/hero_screen.tscn`, one script for each
page next to it (`hero_page.gd`, `items_page.gd`, `upgrades_page.gd`,
`quests_page.gd`, `fish_page.gd`, `creatures_page.gd`, `feats_page.gd`), and
the tips are drawn
by `info_tip.gd`.

The **ITEMS** page has a box for every item the hero can keep, with its icon
from `assets/ui/icons/` shown twice as big as in the HUD. The boxes are listed
in `data/world/items.json`: `rows` holds the rows of boxes (at most nine to a
row), left to right. Each box has:

- `id`: the item's id, as `src/core/items.gd` names it (`feather_cloak`).
  The icon is the one that file gives the item.
- `name`: shown in the tip once the hero has found the item.
- `text`: what the item does, at most three lines of 46 letters. `{attack}`,
  `{shoot}`, `{bomb}`, `{jump}`, `{dash}` or `{bag}` show the player's own
  buttons.
- `where`: where to look for it, shown in the tip while the item is not found
  yet (`SOLD IN TOBIN'S STORE IN MEADOW HARBOR.`). Every item needs one.
- `later_if`, `later_name`, `later_text`, `later_where` (only for an item that
  gets better later, such as the Golden Edge): once `later_if` has happened
  (an item id or a flag such as `sword_tempered`), `later_name` and
  `later_text` are shown instead; `later_where` tells how to get there.

An item not found yet shows as a dark shape with a ?, and its tip says ???,
NOT FOUND YET and where to look. Coins, keys, potions, bombs and pieces of
heart are always shown, with how many the hero has in the corner of the box.

The **UPGRADES** page shows a card for each thing the hero can make better,
two to a row. The cards are the `upgrades` list in the same file. Each has a
`name` (`BOW`), `steps` (at most four item ids, in order; an id with `+` after
it is that item's later step, such as `sword_upgrade+` for the Starmetal
Edge), and `chain`: `true` draws arrows between the steps, because each one
makes the one before it better; `false` (EXPLORING) is a set of separate
items. Each card says how many of its steps are found, or ALL FOUND.

**A new item:** after adding it to `src/core/items.gd` (with its icon), add a
box for it, with a `where` hint, and put it on a card in `upgrades` if it
makes something better. The game tests check that every item the hero can
keep is listed, that each has an icon and a `where` hint, that every text
fits, and that every step of a card is a real item.

## 23. The feats page

The **FEATS** page of the HERO screen (Tab, or FEATS in the pause menu) has a
medal for every feat, a goal to
earn over an adventure. The feats are listed in `data/world/feats.json`, in
the order shown (eight to a row). Each has:

- `id`: never change it once players have saves, because a feat earned is
  saved as the flag `feat_` plus its id.
- `name`: short, in capitals (at most 14 letters).
- `text`: how to earn it, in capitals, at most two lines of 46 letters.
- `kind`, and for some kinds a `goal`:
  - `defeated`: creatures beaten; `goal` is how many.
  - `elites`: elite creatures beaten; `goal` is how many.
  - `level`: the hero's level; `goal` is which.
  - `bounties`, `fish`, `heart_pieces`, `secrets`, `creatures`,
    `kingstones`: every bounty paid, every kind of fish caught, every piece
    of heart or secret found, one of every kind in the creature book beaten,
    the three Kingstones gathered. No `goal`: the game counts them.
  - `flag`: a saved flag; `goal` is its name, such as the id of a boss
    (`overmind`).
  - `item`: an item kept; `goal` is its id (`champion_crest`).
  - `hero_win`: the game won in Hero Mode.

The game looks at the feats twice a second (`src/core/feats.gd`) and shows a
banner the moment one is earned (`src/ui/hud/feat_banner.gd`). The game tests
check that every feat has its own id and a kind the game knows, that every
name and text fits, and that beating a first creature earns FIRST FOE.
