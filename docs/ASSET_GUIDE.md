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
16. [Energy gates and boss rooms](#16-energy-gates-and-boss-rooms)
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
| A tile sheet | `assets/tilesets/` + `overworld/`, `dungeons/`, `interiors/` or `caves/` | PNG |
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
| The jobs of the bounty board in Sunhaven | `data/world/bounties.json` | `.json` |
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
- **Every room is seen from above.** A room's name ends in `_top`:
  `sunhaven_top.tscn`, `house_03_store_top.tscn`. The four area folders
  (`overworld`, `dungeons`, `interiors`, `caves`) are only a starting
  suggestion; for now only `overworld` and `interiors` hold rooms. Rename or
  replace them as your world takes shape (see "Renaming or removing a folder"
  in [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md)).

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
  `dungeon_01_entrance_top.tscn`, `house_03_store_top.tscn`.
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
  (the map), `data/dialogue/story_intro.json` and `story_ending.json` (the
  opening story and the ending pages), `data/dialogue/keeper_tamsin.json`,
  `corwin.json`, `hedda.json`, `orla_seer.json` and `vesper.json` (what those
  villagers say over the story and their quests, see "Villagers"),
  `data/items/fish.json` (the fish of the fishing game) and
  `data/items/crops.json` (the crops of the farm).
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
any of them at full detail when you like. The island tiles, the creatures,
the bosses and the story pictures of the Starfall Isles were drawn at full
detail by scripts, straight in the shared palette below.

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
| `sprites/player/hero_*.png` (15 strips: standing, walking, swinging and shooting seen from the front, the back and the side, plus a fall shown when the hero is beaten; `hero_jump_side.png` and `hero_plunge_side.png` are left from the old side-view rooms and no longer used) | your updated sheet and your Hydra sketch, drawn again by `raw_assets/sprites/make_hero.py`: spiky blue hair over a face you can see, a white armoured suit, a dark gunmetal plate over the shoulders with its lower edge a V, two vents on the chest, small diamonds on the upper arms, dark bracers and gloves, steel-blue boots with gold bands, dark eyes with a slash mark on each cheek, and the steel sword with a blue gem. Each frame is posed on one skeleton, so the proportions never change, and the walks have 8 frames each | the hero's animations (see below) |
| `sprites/bosses/thornmaw.png` (4 frames of 96 x 104: buried, bursting out, up with the jaws shut, jaws wide open), `king_pincer.png` (4 frames of 80 x 96: two of walking, lowered for the charge, dizzy), `cinderhulk.png` (6 frames of 80 x 96: two of walking, the fist raised, the fist smashing down, charging, down on one knee), `captain_vex.png` (6 frames of 80 x 96, the same order: two of walking, the cutlass raised, the slash, the lunge, down on one knee), `thalassor.png` (2 frames of 128 x 128: guarded with the eye shut, open with the eye open) | drawn for the game by `raw_assets/sprites/make_island_bosses_art.py` with the bright palette | the five bosses of the story: Thornmaw in the Jungle Temple, King Pincer in the Tide Temple, Cinderhulk in the Ember Temple, Captain Vex in Blackgale Fort and Thalassor the Tidewyrm, the last boss. All five fight (`src/entities/bosses/`). Each faces left with its feet at the bottom middle; the game will mirror it |
| `sprites/enemies/sand_crab.png` (4 frames of 48 x 36: a sideways scuttle), `gull.png` (3 frames of 40 x 28: wings up, wings down, the dive), `snapjaw.png` (2 frames of 40 x 44: jaws shut, jaws open to spit), `jungle_toad.png` (3 frames of 40 x 32: sitting, crouched, leaping), `burrowing_vine.png` (4 frames of 52 x 60: buried, half out, up, up and spitting), `jellyfish.png` (4 frames of 28 x 40: a gentle pulse) | drawn for the game by `raw_assets/sprites/make_shore_creatures_art.py` with the bright palette | the sand crabs and storm gulls of Palm Shore; the snapjaws, burrowing vines and jungle toads of Verdant Isle (the toad's scene is `src/entities/enemies/jungle_toad.tscn`); the glow jellies of Coral Isle and the Tide Temple. The gull and the toad face left; the game mirrors them |
| `sprites/enemies/shellback.png` (2 frames of 58 x 64: a two-step walk), `cinder_bat.png` (4 frames of 58 x 40: a flap), `ember_slime.png` (4 frames of 48 x 40: a creeping cycle), `corsair.png` (2 frames of 58 x 64: a two-step walk), `corsair_gunner.png` (5 frames of 48 x 64: four of an idle sway, then firing), `shade_panther.png` (4 frames of 56 x 36: two steps of walking, crouched to pounce, pouncing) | drawn for the game by `raw_assets/sprites/make_isle_creatures_art.py` with the bright palette | the shade panther that hunts Palm Shore at night; the shellbacks of Coral Isle, the cinder bats and ember slimes of Ember Isle, and the corsairs and corsair gunners of Blackgale Rock and its fort. They face left; the game mirrors them. The shields of the shellback and the corsair are drawn by the game, not the picture. The game draws the panther's eyes once more over the dark of the night (`EYE_SPOTS` in `src/entities/enemies/prowler.gd`, `PANTHER_EYES` in the script): if you move its head in the picture, move those too |
| `sprites/weapons/arrow.png` | your sheet (real size, like the hero) | the source of the arrow pictures below. `sword.png` (the old crystal blade, 15 x 48) and `bow.png` are kept but not used: the hero's frames show the sword and bow |
| `sprites/weapons/arrow_turns.png` (32 frames of 20 x 20 in one row) | the same arrow already turned 32 ways, in steps of 11.25 degrees, clockwise from pointing right, by `raw_assets/sprites/make_arrow_art.py` (frame 0 is `arrow.png` itself) | flying arrows: the game shows the frame nearest to the way the arrow flies, so it stays crisp at any angle (a pixel-art picture turned by the game looks ragged). After redrawing `arrow.png`, run the script again |
| `sprites/objects/chest.png`, `willow_tree.png`, `boulder.png` | your sheets (the boulder from the updated one), twice the size | objects in the rooms |
| `sprites/objects/house.png`, `storehouse.png` (168 x 138 each) | your house from the first sheet, drawn again in the detail of the harbor buildings by `raw_assets/sprites/make_cottage_art.py`: the same orange plank cottage with its dark red roof, red arched door, red star window and grey chimney, now with a stone footing, a side window with flowers and a lantern. The storehouse is the same house, older: grey planks, a brown roof, a barred door, a round vent and crates | Hydra's cottage and the locked storehouse in Sunhaven (`src/entities/objects/house.tscn`, `storehouse.tscn`). The picture is shifted so the door stays 20 pixels left of the house's position; the collision shape follows the angled walls |
| `sprites/objects/spikes.png` | drawn for the game in grey steel (your first sheet had red spikes), so it never looks like lava | metal spike traps |
| `tilesets/overworld/overworld_top.png` | redrawn for the game at full 32-pixel detail from your tiles (same colours and the same layout as before) | the floor, walls, pond and decorations of Hydra's farm (the island rooms use `islands_top.png`, further down) |
| `tilesets/interiors/interior_top.png` | drawn for the game at 32 pixels in your browns | floors, walls and furniture inside houses |
| `sprites/objects/chest_open.png`, `sign.png`, `crystal_barrier.png` | placeholder, twice the size | objects in the rooms |
| `sprites/items/heart_small.png`, `heart_container.png`, `sprites/weapons/energy_orb.png`, `sprites/effects/hit_spark.png` | placeholder, twice the size | pickups, enemy shots, hit effect |
| `sprites/weapons/energy_orb_batted.png` (14 x 14) | the creatures' shot (`energy_orb.png`) with its pinks turned gold by `raw_assets/sprites/make_batted_orb_art.py` (run it again after redrawing the shot) | a shot the hero's sword has batted back |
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
| `sprites/objects/cracked_cliff.png` (64 x 32), `cracked_rock.png`, `cracked_tide_wall.png`, `cracked_basalt.png` and `cracked_ember_wall.png` (32 x 64) | the same script, cut out of the island tile sheet (the rock wall, R in the room plans, the Tide Temple wall, T, the basalt wall, B, and the Ember Temple wall, E) with cracks drawn on (run it again after redrawing those tiles) | cracked walls a bomb can break: the grotto in the rock on Coral Isle (`cracked_cliff.png`), the two in the Tide Temple (`cracked_tide_wall.png`), the hollow in the east cliff of Ember Isle (`cracked_basalt.png`) and the alcove in the Ember Temple's forge (`cracked_ember_wall.png`) |
| `ui/hud/hud_bomb.png` (7 x 7), `ui/icons/icon_bombs.png` (10 x 10) | the same script | the bomb counter, and bombs on a shop table or above a chest |
| `sprites/objects/pot.png` (28 x 30) | drawn for the game by `raw_assets/sprites/make_pot_art.py` | a breakable clay pot |
| `sprites/objects/farm_soil.png` (2 frames of 32 x 32: dry tilled soil, watered soil) | drawn for the game by `raw_assets/sprites/make_farm_art.py` | the tilled patches of the field on Hydra's farm (`src/entities/objects/farm_field.gd`). Each frame fills its whole cell, so patches side by side make one field; the game draws the dark edge where a patch meets grass |
| `sprites/objects/farm_crops.png` (4 rows of 4 frames of 32 x 32) | the same script | the crops on the farm: a row per crop in the order of `data/items/crops.json` (turnip, carrot, pumpkin, starmelon), a frame per stage (seeds, sprout, young plant, ready to pick). Each stands on the bottom of its cell. A new crop needs a new row at the bottom |
| `sprites/objects/shipping_bin.png` (40 x 36), `seed_stand.png` (96 x 64), `sprinkler.png` (32 x 32) | the same script | the shipping bin and the seed stand by the farm gate, and a sprinkler standing on its patch of the field (the stand's sprinkler for sale shows part of it) |
| `ui/icons/seed_packets.png` (4 frames of 16 x 16) | the same script | the seed packets for sale at the seed stand, one per crop in the same order |
| `sprites/objects/forest_oak.png` (80 x 112), `forest_pine.png` (64 x 112) | drawn for the game by `raw_assets/sprites/make_woods_art.py` | an oak and a pine for `src/entities/objects/forest_tree.tscn` (the oak is what the scene shows until its **Picture** is changed); no room uses them now |
| `ui/icons/icon_grapple.png` (10 x 10), `sprites/items/grapple_hook.png` (10 x 8), `sprites/objects/grapple_post.png` (20 x 40), `sprites/items/long_chain.png` (16 x 14) | drawn for the game by `raw_assets/sprites/make_grapple_art.py` | the corsair grapple's icon (HUD slot, ITEMS page, Controls menu), the hook at the end of its rope, a mooring post with an iron ring the hook catches on, and the smugglers' long chain lying in their hoard |
| `ui/icons/icon_bomb_bag.png` (10 x 10) | drawn for the game by `raw_assets/sprites/make_well_art.py` | the big bomb bag (to be found in the Tide Temple), above its chest when opened |
| `sprites/weapons/ground_wave.png` (24 x 16) | drawn for the game by `raw_assets/sprites/make_ember_wave_art.py` with the bright palette | a wave of fire rolling along the floor (`src/entities/projectiles/ground_wave.tscn`, an enemy shot that cannot be batted back): Cinderhulk's smash sends a ring of them |
| `ui/portraits/*.png` (3 frames of 96 x 96: mouth shut, talking, blinking) | drawn for the game by `raw_assets/ui/make_portraits.py` | the villagers' portraits in the dialogue box, one for each picture in `sprites/npcs/` |
| `ui/icons/icon_bow_upgrade.png` (10 x 10) | the bow icon with its wood turned gold by `raw_assets/sprites/make_upgrade_art.py` | the steel arrowheads (to be found on Verdant Isle), in the HUD's bow slot |
| `ui/icons/icon_shield.png` (10 x 10) | drawn for the game by `raw_assets/sprites/make_shield_art.py` | the shield on the floor of Hedda's forge, and in the HUD (left of the sword slot) once bought |
| `sprites/items/lucky_shell.png` (18 x 16) | drawn for the game by `raw_assets/sprites/make_shell_art.py` | the picture a lost thing for a side quest shows unless you pick another (`src/entities/pickups/quest_item.tscn`); no quest uses one yet |
| `sprites/objects/fort_gate.png` (64 x 32), `cannon.png` (2 frames of 32 x 32: ready, kicked back after a shot), `sprites/weapons/cannonball.png` (12 x 12) | drawn for the game by `raw_assets/sprites/make_fort_art.py` with the bright palette | the locked iron gates of Blackgale Fort (two fort-wall tiles with bars and a brass padlock), the corsairs' cannons (seen from above, the muzzle pointing down: the game turns it to its **Aim**) and their cannonballs |
| `sprites/objects/cracked_fort_wall.png` (32 x 64) | `raw_assets/sprites/make_bomb_art.py`, cut out of the fort wall tile (F) with cracks drawn on | the cracked wall in front of the corsairs' stash in the fort's armory |
| `sprites/weapons/water_orb.png` (14 x 14) | drawn for the game by `raw_assets/sprites/make_storm_art.py` with the bright palette | the ball of sea water Thalassor spits (`src/entities/projectiles/water_orb.tscn`); batted back with the sword it turns into the golden orb |
| `sprites/npcs/bosun.png` (2 frames of 48 x 80) and `ui/portraits/bosun.png` | `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py` | Bosun Wren, in a red cap and a white shirt, with a black beard |
| `sprites/npcs/miner.png` (2 frames of 48 x 80) and `ui/portraits/miner.png` | `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py` | Sooty Pell, the old prospector of Ember Isle, with a lamp on the helmet and soot on the cheeks |
| `sprites/npcs/seer.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | Orla the seer in Sunhaven, in a starry robe with a crystal ball |
| `sprites/objects/waystone.png` (2 frames of 32 x 48: asleep, awake) | drawn for the game by `raw_assets/sprites/make_waystone_art.py` | the waystones; the glow on the ground and the rising specks are drawn by `waystone.gd`, not a picture |
| `ui/icons/icon_lucky_charm.png` (10 x 10) | drawn for the game by `raw_assets/sprites/make_mine_art.py` | the lucky charm (to be found on Coral Isle), in the HUD (left of the sword slot, after the shield) |
| `ui/icons/icon_wind_boots.png` (10 x 10) | drawn for the game by `raw_assets/sprites/make_hatchery_art.py` | the wind boots (to be found on Ember Isle), in the HUD (left of the sword slot, after the shield and the charm) |
| `sprites/objects/brazier.png` (4 frames of 32 x 48: cold, then three frames of its flame) | drawn for the game by `raw_assets/sprites/make_crypt_art.py` | the braziers of dark rooms (no room has one yet). The pool of light round a lit one is drawn by `assets/shaders/darkness.gdshader`, not a picture |
| `ui/icons/icon_lantern.png` (10 x 10) | the same script | the lantern on the floor of Tobin's store, and in the HUD once bought |
| `sprites/objects/archery_target.png` (2 frames of 32 x 48: waiting, hit with an arrow in it) | drawn for the game by `raw_assets/sprites/make_archery_art.py` | the targets of an archery range (no room has one yet) |
| `ui/icons/icon_quiver.png` (10 x 10) | the same script | the hunter's quiver (to be found in Blackgale Fort), in the HUD once found |
| `sprites/objects/fishing_spot.png` (2 frames of 48 x 64: a mooring post with a fish sign and a bucket, and ripples on the water in front, in two steps) | drawn for the game by `raw_assets/sprites/make_fishing_art.py` | Maren's fishing post on Palm Shore. Its foot (the node's position) is at (24, 40) in each frame; the ripples hang below it, on the water |
| `ui/menus/fishing_fish.png` (20 frames of 32 x 16: minnow, perch, silver eel, glow guppy, old boot, golden carp, brook trout, mud catfish, flounder, red crab, goo leech, star squid, sea bass, lanternfish, giant tuna, starfin, coral snapper, pufferfish, parrotfish, moonray) | the same script | the catch shown in the fishing game and the boxes of the FISH page of the HERO screen, in the order of `data/items/fish.json` (a new fish needs a new frame at the end) |
| `ui/menus/feat_medal.png` (2 frames of 16 x 20: a gold medal, a dark one) | drawn for the game by `raw_assets/ui/make_feat_art.py` | the medals of the FEATS page of the HERO screen (earned, not yet) and of the banner shown when a feat is earned |
| `ui/menus/fishing_float.png` (2 frames of 8 x 12: bobbing, pulled under) | the same script | the float in the fishing game's water window (the water, waves and line are drawn by `fishing_game.gd`) |
| `ui/icons/icon_fishing_rod.png` (10 x 10) | the same script | Maren's spare fishing rod, in the HUD once Maren has given it |
| `ui/icons/icon_sturdy_line.png`, `icon_shiny_lure.png`, `icon_golden_hook.png` (10 x 10) | the same script | Captain Corwin's sturdy line, Tobin's shiny lure and the golden hook (to be found on Coral Isle), on the ITEMS page of the HERO screen |
| `ui/menus/cards.png` (10 frames of 28 x 40: the back of a card, then the cards 1 to 9) | drawn for the game by `raw_assets/ui/make_card_art.py` | the cards of High or Low, the card game in the Salty Gull (`src/ui/cards/card_game.tscn`) |
| `sprites/npcs/dealer.png` (2 frames of 48 x 80) and `ui/portraits/dealer.png` | `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py` | Marlow, who deals cards in the Salty Gull (`src/entities/npcs/card_dealer.tscn`) |
| `sprites/objects/slot_machine.png` and `slot_machine_gold.png` (2 frames of 40 x 64), `blackjack_table.png` and `high_low_table.png` (2 frames of 96 x 56), `casino_sign.png` (160 x 32) | drawn for the game by `raw_assets/sprites/make_casino_art.py` | the slot machines, the gold slot machines, the green blackjack table, the purple High or Low table and the sign of the Lucky Star casino (`src/entities/objects/slot_machine.tscn`, `card_table.tscn`, `src/world/interiors/house_07_casino_top.tscn`); the second frame blinks the lights |
| `ui/menus/slot_symbols.png` (6 frames of 24 x 24: cherry, bell, coin, clover, star, crystal) and `ui/menus/playing_cards.png` (a grid of 13 x 5 cards of 24 x 34: one row per suit, ace to king, then the back of a card) | `raw_assets/sprites/make_casino_art.py` | the reels of the slot machines (`src/ui/cards/slot_game.gd`) and the cards of blackjack (`src/ui/cards/blackjack_game.gd`) |
| `sprites/npcs/host.png` and `croupier.png` (2 frames of 48 x 80), `ui/portraits/host.png` and `croupier.png` | `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py` | Viola, who runs the casino, and Silas, its blackjack dealer |
| `sprites/npcs/angler.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | Maren the angler on Palm Shore |
| `sprites/npcs/stargazer.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | Vesper the stargazer, in Sunhaven at night: a navy robe with silver stars, a pointed hat and a telescope |
| `ui/icons/icon_moon_pendant.png` (10 x 10) | drawn for the game by `raw_assets/ui/make_moon_icon.py` | the Moon Pendant (a silver crescent and a star on a gold loop), in the HUD once Vesper has made it. The star shards themselves have no picture: `src/entities/pickups/star_shard.gd` draws them |
| `ui/icons/icon_champion_crest.png` (10 x 10) | drawn for the game by `raw_assets/ui/make_crest_icon.py` | the Champion's Crest (a red shield with a gold rim and a silver cross), in the HUD once the Champion's Trial is won (the prize of the Champion's Trial, after the end) |
| `sprites/npcs/dog.png` (2 frames of 48 x 80) and `sprites/npcs/dog_companion.png` (10 frames of 48 x 40: four steps of a trot, standing, sitting, sitting and barking, two of digging, pointing) | drawn for the game by `raw_assets/sprites/make_dog_art.py` | the stray dog sitting on the clifftop of Palm Shore (a villager picture, so its portrait is `ui/portraits/dog.png`), and the hero's dog with its blue neckerchief once adopted (`src/entities/npcs/dog.gd`). The dog faces right; the game mirrors it. Its paws are 3 pixels above the bottom of each frame |
| `sprites/objects/forge.png` (3 frames of 96 x 80: the coals glowing brighter and dimmer) | drawn for the game by `raw_assets/sprites/make_smithy_art.py` | Hedda the smith's forge in Sunhaven: the bellows, a stone hearth under a brick chimney, and an anvil on a stump. Everything stands on the bottom rows; the warm light round it at night and the sparks off the anvil are drawn by `forge.gd`, not the picture |
| `sprites/objects/storage_chest.png` (96 x 38, two frames of 48 x 38) | drawn for the game by `raw_assets/sprites/make_home_art.py` | the big storage trunk in the Cozy Cottage (`src/entities/objects/storage_chest.tscn`): oak planks, iron bands and a brass lock; the first frame shut, the second open while its screen shows. The feet stand on the bottom rows, with a soft shadow |
| `sprites/objects/trophy_shelf.png` (64 x 70) | drawn for the game by `raw_assets/sprites/make_trophy_art.py` | the trophy cabinet in the Cozy Cottage: two shelves of three places with a brass plaque under each. The feet stand on the bottom rows; the trophies are drawn over it by `trophy_shelf.gd` |
| `sprites/objects/champion_gong.png` (2 frames of 64 x 72) | drawn for the game by `raw_assets/sprites/make_gong_art.py` with the bright palette | the great gong of the Champion's Ring (`src/entities/objects/champion_gong.tscn`): two carved driftwood posts, a crossbar with red cloth, and a bronze gong with a sun on its face; the second frame is the gong just struck, shining, with rings of sound. The posts stand on the bottom row |
| `sprites/objects/trophies.png` (6 frames of 20 x 24) | drawn for the game by `raw_assets/sprites/make_trophy_art.py` | the six trophies in the cabinet, each on its own little stand, in the bright palette: Thornmaw's thorn, King Pincer's claw, Cinderhulk's heart stone, Captain Vex's hat, Thalassor's scale and the champion's cup (`NAMES` in `trophy_shelf.gd`). Keep the order: `EARNED_BY` in `trophy_shelf.gd` follows it |
| `sprites/items/scrap.png` (4 frames of 12 x 12), `ui/hud/hud_scrap.png` (7 x 7) | the same script | scrap left by beaten foes, a glint running down its seam (still the green seam of the old world's alien scrap); the scrap counter under the hearts |
| `ui/hud/plate_full.png`, `plate_empty.png` (7 x 7) | the same script | the steel plates of the hero's mail, drawn after the hearts (`src/ui/hud/hud_bar.gd`): in place, and knocked away |
| `ui/icons/icon_mail.png`, `icon_star_mail.png` (10 x 10) | the same script | the iron mail and the starmetal mail, on Hedda's table and on the ITEMS page of the HERO screen |
| `sprites/npcs/smith.png` (2 frames of 48 x 80) | drawn for the game by `raw_assets/sprites/make_villagers.py`, like the other villagers | Hedda the smith in Sunhaven, in a leather apron, with a hammer |
| `ui/menus/isle_story_01_sunstone.png`, `isle_story_02_corsairs.png`, `isle_story_03_shards.png`, `isle_story_04_hero.png` (300 x 130 each, shown twice as big) | drawn for the game by `raw_assets/ui/make_isle_story_art.py` | the four pictures of the opening story: the star falling into the sea, the corsairs sailing into Sunhaven, the shards flying to three islands, Hydra on the dock |
| `ui/menus/isle_ending_01_wyrm.png`, `isle_ending_02_light.png`, `isle_ending_03_feast.png`, `isle_ending_04_hero.png`, `isle_ending_05_new_dawn.png` (300 x 130 each) | the same script | the five pictures of the ending: Thalassor sinking, the lighthouse shining again, the feast, Hydra on the dock at sunset, the isles at dawn |
| `sprites/objects/push_block.png` (32 x 40), `block_socket.png` (2 frames of 32 x 32: empty, filled) | drawn for the game by `raw_assets/sprites/make_shrine_art.py` | the stones and sockets of a push-block puzzle (no room has one yet) |
| `sprites/effects/birds.png` (frames of 8 x 8, five across: standing, hopping, pecking, flying with the wings up and down; one row each for a sparrow, a robin and a bluebird) | drawn for the game by `raw_assets/sprites/make_bird_art.py` | the birds that peck about in the outdoor areas (`src/effects/birds.gd`, set by a room's **Birds**) |
| `sprites/effects/cloud_shadows.png` (320 x 240, white blobs on nothing; repeats without a seam) | drawn for the game by `raw_assets/sprites/make_cloud_shadow_art.py` | the shadows of clouds drifting over outdoor rooms by day (`src/effects/cloud_shadows.gd` draws it dark, faint and twice as large) |
| `sprites/objects/general_store.png` (160 x 120), `tavern.png` (176 x 128), `inn.png` (176 x 152) | drawn for the game by `raw_assets/sprites/make_harbor_art.py` | three buildings of Market Row, the north street of Sunhaven: Tobin's Goods (blue slate roof, an awning and a window of goods, a sack sign), the Salty Gull tavern (red tiles, lit windows, a double door, a mug sign) and the Rose and Anchor inn (green slate roof with dormers, flower boxes, an INN sign). Each stands on the bottom of its picture |
| `ui/icons/icon_meal.png` (10 x 10) | the same script | Greta's bowl of fish stew, on the tavern floor |
| `sprites/objects/casino.png` (192 x 160), `furniture_shop.png` (176 x 128) | drawn for the game by `raw_assets/sprites/make_market_art.py` | the two newest buildings of Market Row: the Lucky Star casino (purple walls, gold pillars, a sign of light bulbs, red doors and a red carpet) and Hearth & Home, the furniture shop (a timber front, a green awning and a window with a chair, a lamp and a rug; the door is on the left). Each stands on the bottom of its picture |
| `sprites/objects/furniture.png` (256 x 424, every piece of furniture on one sheet), `ui/menus/furniture_icons.png` (one 24 x 24 picture per piece, 16 to a row, in the order of `data/world/furniture.json`) | drawn for the game by `raw_assets/sprites/make_furniture_art.py`: the pieces that are also interior tiles are cut out of `tilesets/interiors/interior_top.png` (the floor round them taken away), the rest (the sofa, armchair, round table, floor lamp, star globe, grandfather clock, fish tank, the blue and star rugs and two paintings) are drawn by the script | the furniture Juniper sells and Hydra places in the cottage (`src/entities/objects/furniture.tscn`, the catalogue `src/ui/home/furniture_catalog.gd`, the bar of the planning desk `src/ui/home/decorate_mode.gd`). Where each piece lies on the sheet is its `region` in `data/world/furniture.json`; the fish tank and the grandfather clock have a second picture beside the first (the fish swim, the pendulum swings) |
| `sprites/objects/plan_desk.png` (2 frames of 48 x 48) | the same script | the planning desk by the cottage door: a drawing board with the plan of a little house pinned on it, a pot of pencils and a candle; the second frame flickers the candle |
| `sprites/objects/clothes_rack.png` (2 frames of 48 x 48) | drawn for the game by `raw_assets/sprites/make_wardrobe_art.py` (with the drawing helpers of `make_furniture_art.py`) | the clothes rack at Hearth & Home (`src/entities/objects/clothes_rack.tscn`): a brass rail on two wooden stands with a blue, a pink, an orange and a green tunic on hangers, a shoe box and a little mirror; in the second frame two tunics sway |
| `sprites/npcs/carpenter.png` (2 frames of 48 x 80), `ui/portraits/carpenter.png` | `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py` | Juniper the carpenter, who keeps Hearth & Home (a mustard shirt, a leather apron, a hammer, red-brown hair in a bun) |
| `ui/icons/icon_tab_hero.png`, `icon_tab_items.png`, `icon_tab_upgrades.png`, `icon_tab_fish.png` (10 x 10) | drawn for the game by `raw_assets/ui/make_ui_icons.py` (each icon is a little picture of letters in that file; run it again after changing one) | the four tabs of the HERO screen (Tab): HERO, ITEMS, UPGRADES and FISH |
| `ui/icons/icon_menu_resume.png`, `icon_menu_map.png`, `icon_menu_quests.png`, `icon_menu_creatures.png`, `icon_menu_feats.png`, `icon_menu_options.png`, `icon_menu_controls.png`, `icon_menu_quit.png` (10 x 10) | the same script | the lines of the pause menu (CHARACTER and ITEMS use the HERO and ITEMS tab icons) and of the title menu (CONTINUE uses `icon_menu_resume.png`, NEW GAME `icon_star.png`) |
| `ui/icons/icon_opt_music.png`, `icon_opt_sounds.png`, `icon_opt_screen.png`, `icon_opt_shake.png`, `icon_opt_blood.png`, `icon_opt_numbers.png`, `icon_opt_flash.png`, `icon_opt_shadow.png`, `icon_opt_text.png`, `icon_menu_back.png` (10 x 10) | the same script | the lines of the OPTIONS page: MUSIC, SOUNDS, FULL SCREEN, SCREEN SHAKE, BLOOD, DAMAGE NUMBERS, FLASHING, SHADOWS, TEXT SPEED and BACK |
| `ui/icons/icon_quest_main.png`, `icon_quest_side.png`, `icon_quest_done.png`, `icon_secret.png` (10 x 10) | the same script | on the QUESTS page of the HERO screen: the main quest (a crown), a side quest (a note), a finished quest (a tick) and the secrets found (a chest) |
| `ui/icons/icon_ctl_up.png`, `icon_ctl_down.png`, `icon_ctl_left.png`, `icon_ctl_right.png`, `icon_ctl_jump.png`, `icon_ctl_dash.png`, `icon_ctl_pause.png` (10 x 10) | the same script | the rows of the Controls menu: the four ways to move, OK / DASH (`icon_ctl_jump.png`, a round green A button), DASH and PAUSE (SWORD, BOW, BOMB and BAG use the item and tab icons) |
| `ui/icons/icon_clock.png`, `icon_skull.png`, `icon_star.png`, `icon_gem.png` (10 x 10) | the same script | on the HERO screen: the time played and the creatures beaten on the HERO page, the catch of the day on the FISH page, and the gem that shows a point to spend |
| rows 9 and 10 of `tilesets/overworld/overworld_top.png`, rows 6 to 10 of `tilesets/interiors/interior_top.png` | the same script (it keeps the rows above as they are) | deep water, docks and harbor things on the older outdoor sheet; the tavern, store and inn furniture indoors (see the sheet layouts below) |
| `sprites/objects/lighthouse.png` (2 frames of 112 x 240: dark, lit) | drawn for the game by `raw_assets/sprites/make_isle_art.py` | the Great Lighthouse on the point of Sunhaven (its door in the middle of the bottom edge; `lighthouse.gd` shows the lit frame once the flag `lighthouse_lit` is set and draws the beams at night) |
| row 11 of `tilesets/overworld/overworld_top.png` | the same script (it keeps the eleven rows above as they are) | the round corners where the sea goes round a beach or the deep water round the shallows, coral on the reef and shells on the sand, on the older outdoor sheet (see the sheet layout below) |
| `sprites/npcs/keeper.png` (2 frames of 48 x 80) and `ui/portraits/keeper.png` | `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py` | Keeper Tamsin of the Great Lighthouse, in a yellow oilskin with a lantern |
| `sprites/npcs/shopkeeper.png`, `barkeep.png`, `innkeeper.png`, `sailor.png`, `bard.png` (2 frames of 48 x 80) and the portraits with the same names in `ui/portraits/` | drawn for the game by `raw_assets/sprites/make_villagers.py` and `raw_assets/ui/make_portraits.py`, like the other villagers | Tobin the shopkeeper, Greta the barkeep, Fenwick the innkeeper, Captain Corwin the harbor master and Lyra the bard in Sunhaven |
| `tilesets/overworld/overworld_edges.png` (384 x 1120, 12 x 35 pieces of 32 x 32) and the shadows under the things standing on the ground in `tilesets/overworld/overworld_top.png` | drawn for the game by `raw_assets/sprites/make_terrain_edges_art.py`, which takes its grounds and walls from `overworld_top.png` so they match. Run it again after any change to `overworld_top.png` (last, after any script that redraws that sheet); running it twice does no harm | laid over the farm (the room that still uses `overworld_top.png`) when it loads (`src/world/tile_shading.gd`), so the ground looks less blocky and more 3D: wavy, rounded borders where one ground meets another, the front faces of stone walls with lit and dark edges, the shadows walls, hedges and cliffs cast, and small details (tufts, pebbles, ripples, cracks) over plain ground. Nothing in the rooms needs repainting |
| `tilesets/overworld/islands_top.png` (384 x 384, 137 tiles), `islands_edges.png` and the tile set `islands_top.tres` | drawn for the game by `raw_assets/sprites/make_island_tiles.py` with the bright palette (the art is in `island_grounds.py`, `island_objects.py` and `island_edges.py` beside it). It also writes the tile set (collision and what each tile is) and `raw_assets/maps/island_tiles.json`, the list of tiles by name. Running it again draws the same tiles | the ground, walls and things of the Starfall Isles: Sunhaven and Palm Shore are built with them (see `raw_assets/maps/`), and `islands_edges.png` is laid over them the same way as the borders above |
| `sprites/objects/island_palm.png`, `island_palm_2.png` (112 x 128), `jungle_tree.png` (112 x 128) | drawn for the game by `raw_assets/sprites/make_island_trees_art.py` | the palms and jungle trees of the islands, each placed with `src/entities/objects/forest_tree.tscn` and its **Picture** |
| `sprites/objects/row_boat.png` (2 frames of 48 x 72: the boat seen from above, bow to the south, rocking a little) | drawn for the game by `raw_assets/sprites/make_boat_art.py` | the rowing boat (`src/entities/objects/row_boat.tscn`): the boat at the end of the first Sunhaven pier and the one back from Verdant Isle |
| `sprites/items/sun_shards.png` (3 frames of 22 x 22: Jungle, Tide, Ember), `ui/icons/icon_shard_jungle.png`, `icon_shard_tide.png`, `icon_shard_ember.png` (10 x 10) | drawn for the game by `raw_assets/sprites/make_sun_shard_art.py` | the three Sun Shards of the story: the strip for the shards a temple boss leaves behind (`src/entities/pickups/sun_shard.tscn`), the icons in the HUD's sockets under the sword and bow and in their messages |
| `sprites/objects/bounty_board.png` (48 x 56) | drawn for the game by `raw_assets/sprites/make_bounty_art.py` | the bounty board on the town square of Sunhaven (its "wanted" note still shows the old world's alien head) |
| `fonts/pixel_font_5x7.png` | drawn for the game by `raw_assets/ui/make_font.py` | all text in the game; the outline, the shading and the big title letters are made from it while the game runs |

**A picture with a different size.** Characters and objects stand on their
feet: the node's position is the bottom middle of the picture, and the
Sprite's **Offset** in the Inspector is minus half the picture's height (for
example `(0, -32)` for the 64-pixel-tall corsair). After changing the
size of a picture, open its scene (for example
`src/entities/enemies/corsair.tscn`), select the Sprite node, and set the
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
save over the old file. All the strips are drawn by a script,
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
`shoot_up`, `shoot_side` and `fall_side` (falling over when the hero is
beaten). `hero_frames.tres` also still holds `jump_side` and `plunge_side`
from the old side-view rooms; nothing plays them now. `_down` shows the hero's
front (walking towards the screen), `_up` their back, `_side` their right side.
Swings and shots play once; the others loop. The sword in the swing frames is
Hydra's sword from your sketch (a steel blade with a gold crossguard and a
blue gem). The crescent of light that follows a swing is drawn by
`src/effects/sword_slash.gd` (code, not a picture), whose colours and size can be
changed in its exported settings. The light blue water line over
their legs while they wade is a shader (`assets/shaders/wading.gdshader`), not
part of the pictures. The same shader dyes Hydra for the outfits of the
clothes rack (`data/items/outfits.json`, `src/core/outfits.gd`): it swaps the
exact colours of the hair, the suit and the boots (listed as HAIR, SUIT and
BOOTS in `src/core/outfits.gd`) for dyed ones. If you redraw the hero with
other colours for those parts, change those three lists to match, or the
outfits will dye nothing. Keep the sword's white and the suit's brightest
light out of them, so the blade never changes colour. The hero is 64 pixels tall; the Sprite node in
`src/entities/player/player.tscn` has the Offset `(0, -46)`.

**The tile sheets.** Each tile is 32 x 32 real pixels (no doubled pixels).
To change one, open the sheet in Aseprite or another pixel editor, turn on a
32 x 32 grid and keep every tile inside its square. Ground tiles join up with
copies of themselves on every side, so keep the edges matching when you
redraw them.

| Sheet | Layout |
|---|---|
| `tilesets/overworld/overworld_top.png` (320 x 384, a grid of 10 x 12 tiles) | The older outdoor sheet: only the farm uses it now, and some of its tiles (the corrupted grounds and the alien things) are left from the old world. Top row, left to right: grass, grass with flowers, stone path, mossy stone wall, grey stone wall, water (safe to walk through), pink corrupted ground, blue corrupted ground, alien brick wall, lava (hurts). Below it, three 3 x 3 squares (96 x 96 pixels each): grass with a dirt edge, water with a dirt shore, water with a grass shore. In each square the middle tile is the plain inside and the outer tiles have the edge on their outer sides; put them around grass that meets a path, or around a pond. The hero can walk through all of them: water never blocks or hurts. Row 5: dirt, tall grass, bush, rock, tree stump, wooden fence (left-right), wooden fence (up-down), fence post, wooden bridge (left-right), wooden bridge (up-down). Row 6: lily pads, red and yellow flowers, wooden floor, stone floor, farm field, crate, alien floor plate, alien vent, alien crystals, alien pod. Rows 7 to 9, on the left: two more 3 x 3 squares laid out like the ones above, grass with a sand edge and water with a sand shore (a beach; safe to wade through). On the right, row 7: sand, sand with shells, stone stairs (walkable), rock cliff. Row 8: hedge, flower bed, well, haystack. Row 9: alien tentacle plant, broken alien machine, alien light pylon, cracked alien floor plate. Row 10: deep water with its shallow edge above (left, middle, right), deep water with its edge at the left, deep water, deep water with its edge at the right, a dock running up and down, the end of a dock, a dock running left and right, a mooring post. Row 11: deep water with its edge below (left, middle, right), a rowing boat (left half, right half), a coil of rope, crab pots, a rack of drying fish, a street lamp, a barrel of fish. Row 12: shallow water with a round bit of beach in one corner (top left, top right, bottom left, bottom right), deep water with a round bit of shallow water in one corner (the same four), coral on the reef (shallow water), shells and a starfish on the sand. The things that stand on the ground (bushes, rocks, stumps, fences, crates, the well, haystacks, alien crystals and plants) have a soft shadow down and to the right, drawn by `make_terrain_edges_art.py`. Solid (the hero cannot walk through): bush, rock, stump, the fences, crate, alien crystals, alien pod, cliff, hedge, well, haystack, tentacle plant, alien machine, pylon, deep water (but for a strip along its shallow edge, or its shallow corner), the end of a dock, posts, the boat, crab pots, the rack, the lamp and the barrel. The docks and the rope are not |
| `tilesets/overworld/overworld_edges.png` (384 x 1248, 12 pieces across) | Not painted into rooms: the game lays its pieces over the overworld tiles by itself. For each ground (water, sand, dirt, path, blue alien ground, pink alien ground, grass) four rows: the border along one side of a tile (north, east, south, west, three wavy shapes each), the shadows of those borders, the outer and inner corners, and the corners' shadows. Then the front faces of the mossy, grey and alien walls with the lit and dark wall edges, a row of wall shadows, and a row of small details for grass, dirt, sand and the two alien grounds. The exact order is written at the top of `make_terrain_edges_art.py`; keep it, as `tile_shading.gd` finds each piece by its square |
| `tilesets/overworld/islands_top.png` (384 x 384, 12 tiles across) | Every tile has a name: `raw_assets/maps/island_tiles.json` lists them with their place. First the grounds, four tiles of each so a field does not repeat: grass, jungle floor, sand, white sand, dirt, cobbles, black basalt, shallow water (safe to wade), deep sea (blocks the way) and lava (hurts). Then dock planks (both ways), rope bridges (both ways), two tiles each of the Jungle, Tide and Ember temple floors and the fort floor, then the walls (sandstone cliff, grey rock, basalt cliff, the Jungle, Tide and Ember temple walls, the fort wall: the game draws their front faces), a jungle thicket, a hedge and a palisade (their pictures show their own fronts). Last, the things that stand on the ground, each on every ground it can stand on, with a soft shadow: bushes and berry bushes, tall grass, flowers, rocks, shells, starfish, driftwood, dune grass, fan palms, coral, seaweed, lily pads, sea rocks, reeds, stepping stones, barrels, crates, fences, mushrooms, ferns, stone heads, volcanic vents (hurt), bones, temple and fort pillars, spikes (hurt), bollards, rope and rock pools. Bushes, grass, ferns, reeds and fan palms can be cut with the sword |
| `tilesets/overworld/islands_edges.png` (384 x 1280, 12 pieces across) | Not painted into rooms: laid over the island tiles by the game, like `overworld_edges.png` above, for water, dirt, sand, white sand, basalt, cobbles, grass and jungle; then the faces of the seven walls, the lit and dark wall edges, the wall shadows and the details for grass, jungle, sand, white sand, dirt and basalt. Where each piece is, is in the tile set's metadata (`islands_top.tres`), so `tile_shading.gd` reads it from there |
| `tilesets/interiors/interior_top.png` (256 x 352, a grid of 8 x 11 tiles) | Row 1: wooden floor, wooden floor (other joints), stone floor, wall top (the dark beam along the side and bottom walls), wall, wall with a window, wall with a bookshelf, wall with a fireplace. Row 2: rug top-left, rug top, rug top-right, doormat, wall with a painting, wall with a shelf, wall with a clock, striped wall. Row 3: rug left, rug middle, rug right, bed (top half), table with a candle, chair, barrel, potted plant. Row 4: rug bottom-left, rug bottom, rug bottom-right, bed (bottom half), dresser, clay jars, crate, stool. Row 5: iron stove, cauldron, bookcase, armour stand, wall with a weapon rack, wall with a banner, wall with a lit sconce, wall with a round shield. Row 6: table with bread and apples, sacks of grain, small round rug, candelabra, workbench, side table with flowers, stone floor with a drain, wooden floor with a trapdoor. Row 7: the bar (left end, middle, right end), a bar stool, kegs on a rack, wall with bottles, a round table, wall with a ship's wheel. Row 8: the shop counter (left end with scales, middle, right end with a cash box), wall with shelves of goods, a barrel of apples, sacks of flour, wall with fishing rods, a crate of fish. Row 9: an inn bed (head, foot), a night stand, the inn desk with a bell, wall with room keys, stone floor, wall with a mounted fish, a wash stand. Row 10: dark plank floor (plain, with a knot), a bench (left half, right half), wall with a dartboard, an upright keg, a lute on a stand, wall with a window on the sea. Row 11: the inn desk's left end (a candle) and right end (flowers), a table with cards, a barrel table, wall with a chalk menu, wall with a notice board, a potted fern, a crate of bottles. The tavern's furniture (rows 7 and 10, and row 11 from the card table on) stands on the dark floor, the rest on the plain floor. Solid: the wall top, all walls, bed, table, barrel, plant, dresser, jars, crate, stove, cauldron, bookcase, armour stand, food table, sacks, candelabra, workbench, side table, and all of rows 7 to 11 but the floors |

What each tile does is stored in the tile set next to the sheet (the `.tres`
file with the same name). Open it in Godot to change it: double-click the
`.tres`, then use the **TileSet** panel at the bottom. **Physics** is the
collision shape (walls, rocks, deep water, solid furniture).
**Custom Data > hazard** marks tiles that hurt the hero, **water** the tiles
the hero wades through (and can fish in), **deep** (outdoor sheets only) the
deep sea round the docks, and **cuttable** (outdoor sheets only: tall grass,
bushes, ferns, reeds and the like) the tiles a sword swing or spin attack
cuts. A cut tile turns into the plain tile of the ground it grew on (named in
the tile set's metadata `ground_tiles`; plain grass, `CUT_PLANT_TILE` in
`src/world/room.gd`, otherwise) and sometimes leaves a heart or a coin. Two
more (outdoor sheets only) say how to shade the tiles: **terrain** names the
ground a tile shows (on `islands_top.tres`: `grass`, `jungle`, `sand`,
`white`, `dirt`, `path`, `basalt`, `water`, `deep` or `lava`; on the farm's
`overworld_top.tres`: `grass`, `dirt`, `path`, `sand`, `water`, `deep`,
`lava`, `pink`, `blue` or `cliff`), or four names, for its north, east, south
and west sides, on a tile with an edge (a pond's shore is `dirt grass grass
dirt` at its top left corner). Where two grounds meet, the higher one runs
onto the lower one with a wavy border (grass over dirt, sand over water): for
the island tiles the order is the tile set's metadata `heights`, for the
farm's sheet the list at the top of `src/world/tile_shading.gd`. Lava is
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
`src/world/room.gd`. Every room is seen from above, so its file name ends
in `_top`. Inside:

| Node | What it is |
|---|---|
| top node (for example `SunhavenTop`) | **Display Name** (shown on entry), **Background Color**, **Music**, **Ambience** (small specks floating over the room: FIREFLIES, SPORES, DUST, EMBERS, SPARKS, LEAVES or WIND; NONE for nothing; drawn by `src/effects/ambience.gd`), **Dark** (see below), **Outdoors** (on for rooms under the open sky: rain falls there during a shower, drawn by `src/effects/rain.gd`, and it grows dark there at night, drawn by `src/effects/night.gd`; how often showers come is set in `src/core/weather.gd`, the time of day in `src/core/day_night.gd`), **Birds** (how many little birds peck about on the open ground of the room, drawn by `src/effects/birds.gd`; 0 for none), **Clear Flag** and **Clear Message** (see below) |
| `Tiles` | the TileMapLayer you paint walls, floors and hazards on. The camera stays inside the painted area |
| `Entries` | one Marker2D per way in, named in PascalCase (`Start`, `West`, `Shore`). The hero appears there, standing on that point |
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
  the sword button casts a line and starts the fishing game), `golden_hook`
  (the catch bar fills faster), `mail` (iron mail: a steel plate after the
  hearts takes a blow), `scout_eye` (the map marks hidden things) and the
  three Sun Shards `shard_jungle`, `shard_tide` and `shard_ember`;
  **Amount** says how many
  coins, keys, potions, bombs or pieces of heart.
- Pieces of heart (`src/entities/pickups/heart_piece.tscn`): four make one
  more heart, so keep their number in all rooms a multiple of four (the game
  tests count them), and add each Pickup Id to `heart_pieces` in
  `data/world/journal.json` (section 18). A piece can also be given away,
  sold or buried: a villager whose **Gift Item** is `heart_piece` (its
  **Gift Id** counts, like Old Nerys's `nerys_piece`), a shop item selling
  `heart_piece` (its **Sold Id** counts, like Tobin's `tobin_piece`) and a
  DigSpot holding one (its **Pickup Id** counts, like `dug_verdant`). The
  tests count those too, and their ids go in `heart_pieces` the same way.
**Shadows and depth** (nothing to set up). The room adds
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

**Clearing a room.** Give a room's top node a **Clear Flag** (for example
`grove_cleared`) and the game sets that flag once every enemy in the room has
been beaten in one visit; **Clear Message** is shown then. Creatures that turn
up later count too: the flag waits until they are beaten as well. Use the
flag for a quest: as a villager's Gift If and Last If, as an `until` in the
journal (section 18), or in an energy gate's Opened By. No room uses one yet.
The game tests check that a room with a Clear Flag has enemies in it.

**A room that changes later.** A **RoomChange** node (the script
`src/world/room_change.gd` on a plain Node straight under the room's top
node) changes the room once **After** has happened (an item id or a saved
flag). **Tile Swaps** lists tiles by their place in the tile sheet (column,
row, counted from 0) and the tile that takes each one's place; **New Name**,
**New Background Color**, **New Ambience** (tick **Changes Ambience**) and
**New Music** change the room too. No room has one yet; one could, for
example, turn a storm-dark island green again once the storm is broken
(`storm_broken`). Swap a solid tile for a solid one and a walkable tile for a
walkable one, so that no way opens or closes: the game tests check that
(lava stays lava and water stays water too), and that After can happen. A
way that opens later is blocked by something else instead, which
**Removes** takes away (paths from the room's top node), for example
boulders standing in a gap that a RoomChange takes away after the end. The
game tests check that every path in Removes exists.

**Dark rooms and braziers.** Tick **Dark** on a room's top node and the room
is pitch dark (`src/effects/darkness.gd` draws it with
`assets/shaders/darkness.gdshader`): the hero sees a small circle round
them, a much bigger and warmer one with the `lantern`. A **brazier** (`src/entities/objects/brazier.tscn`, its
position is the foot of its stand) needs a **Brazier Id** no other one uses;
walking up to it with the lantern lights it for good, and a lit brazier
lights up the dark round it (**Light Radius**). Once every brazier in the
room burns, the dark fades away and the whole room is lit, also on every
later visit. Give an energy gate the brazier ids in its Opened By to open
it with them. No room is dark yet.
Tick **Always Lit** for a fire that burns from the start (it needs no id).
An arrow shot through a lit brazier **catches fire** (one more point of
damage), and a burning arrow lights a cold brazier where it lands; a plain
arrow just stops at it. The Ember Temple's hall uses this: its old fire
burns in the middle, and the two braziers that open the gate stand across
the lava (`raw_assets/maps/ember_temple_01_hall.py`).
Anything else can give light too: put it in the group `lights` and give it
a `light_radius` (see the top of `darkness.gd`). The game tests check that
every brazier has an id of its own and stands clear of walls.

**Archery ranges.** No room has one yet; this is how to set one up. Put an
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
counted as time played. A bed with a **Price** (the beds of the Rose and
Anchor in Sunhaven ask 10) takes that many coins a night and is refused without them;
with **Saves** ticked the game is saved when the hero wakes. Its **Prompt
Word** (REST 10) is the hint shown next to it. The game tests check that a
bed stands clear of walls and beside the bed tiles, and that its hours make
sense.

**Water for fishing.** With the rod the hero can fish by any water tile
(tiles with "water" on). What bites depends on the room's **Water Kind**
(on its top node): `fresh` (ponds and rivers, the default; the farm pond),
`sea` (Sunhaven, Palm Shore and Verdant Isle), `lagoon` (the warm water
round Ember Isle), `deep` (Blackgale Rock and the Eye of the Storm) or
`reef` (the coral water round Coral Isle); each fish in
`data/items/fish.json` lists the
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
Catch** ticked (Maren on Palm Shore, Tobin in Sunhaven). Each
day one kind of fish (never one worth nothing, never one with `needs`) is
the catch of the day and sells for `FishBag.DAY_BONUS` (3) times its
worth; buyers name it after they talk.

**Fishing spots.** Maren's post on Palm Shore shows how. Put a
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
`sunhaven_top.tscn` waits for it (Corwin's lines are in
`data/dialogue/corwin.json`). The `sturdy_line` drains the catch bar more slowly and the
`shiny_lure` shortens the wait and doubles how often fish worth coins with
a **weight** of at most 15 bite, and with the `golden_hook` the catch bar
fills faster (`fishing_game.gd`). The game tests check
the whole game: the rod, a bite, the perfect hook, the balance bar, a run
mashed through and one lost, landing a fish, a fish that gets away,
the golden carp, the deep-sea fish, the starfin, the line and the lure.

**Rowing boats.** A rowing boat (`src/entities/objects/row_boat.tscn`)
takes the hero to another room across the water: the boats at the ends of
the Sunhaven piers row to the other islands (the first pier's boat to Verdant Isle, the second pier's to Coral Isle, the third pier's to Ember Isle and the fourth pier's to Blackgale Rock). The
boat shows its own picture (`row_boat.png`, rocking on the water); put the
RowBoat node in `Actors` at the end of a pier and set **Target Room** and
**Target Entry** (a Marker2D in that room). Next to it a hint says ROW and
the sword button rows across. A boat with a **Shown If** waits until that
has happened, so the next island opens as the story goes on. Give the other
room a boat back.

**Houses.** A house in a room (`src/entities/objects/house.tscn`) leads to its
own room in `src/world/interiors/`. Select the house and set **Interior Room**
(the scene inside) and **Interior Entry** (a Marker2D in that scene, usually
`Door`). Turn on **Locked** and give a **Door Id** for a house that needs a
key (in Sunhaven, set these in `_buildings()` of
`raw_assets/maps/sunhaven.py`, see "The island rooms" below). The door is
the arched door in the house picture, 20 pixels left of the house's middle.
Put an entry point in the outside room just below the door, and an exit in
the gap of the interior's bottom wall that leads back to it.
The buildings of Market Row (`general_store.tscn`, `tavern.tscn`, `inn.tscn`,
`casino.tscn`, `furniture_shop.tscn` in `src/entities/objects/`) are houses
too, with their own pictures: their **Door** node sits on the door of the
picture (48 pixels left of the middle for the store, 55 for the furniture
shop, in the middle for the tavern, the inn and the casino), and the lamp by
the door follows it.
Interiors use `tilesets/interiors/interior_top.tres`; a room smaller than the
screen is shown in the middle with the Background Color around it.

**A new room:** in the FileSystem dock, right-click a room (not one built
from a text map) and choose **Duplicate**, give it a name ending in
`_top.tscn` (for example `house_09_bakery_top.tscn`), change the Display
Name, repaint the Tiles, and move the entries and exits. An outdoor room of
the islands is better made from a text map (see "The island rooms" below).
Then add an exit to it from an existing room, and an exit back. Put it on the map: open `data/world/world_map.json` in a text editor
and add a place for it under `places` (an `id`, a short `name` in capitals,
its grid position `x` to the right and `y` down, and its `room` path), plus a
line under `paths` for each way to a neighbour (`"a"` and `"b"` are the two
ids). The map has room for four columns and five rows (`x` from 0 to 3,
`y` from -2 to 2); keep new places inside that, or the boxes run into the text under
the map. A house or other room inside a place goes under `inside` instead, with
the id of the place it is in. A place whose room has a waystone also gets
`"waystone"` with the stone's Stone Id (section 19). Finally add its path to the `ROOMS` list at the
top of `tests/game_test_base.gd`: the game tests then check that its entry points
are not inside walls, that its exits lead to real rooms and entry points, that
it has a Music track and that it is on the map.

**The island rooms.** Sunhaven and Palm Shore are not painted in the editor:
each is written by a script from a room plan in `raw_assets/maps/`
(`sunhaven.py`, `palm_shore.py`). A plan holds the room's map drawn with
letters, one letter per 32 x 32 tile (`.` sand, `,` grass, `w` shallow water,
`~` deep sea, `R` rock wall and so on: the full list is `LEGEND` at the top
of `raw_assets/maps/build_rooms.py`), and a `build(room)` function that
places everything else: the entry points and exits, the houses, the people
and what they say, the creatures, chests, signs, trees and shop items. To
change one of these rooms, edit its plan in a text editor and run

    python3 raw_assets/maps/build_rooms.py palm_shore

(or without a room name to build them all). The builder turns each letter
into a tile of `tilesets/overworld/islands_top.tres` (a ground letter picks
one of that ground's four tiles, so a field does not repeat; a bush or a rock
gets the ground most of its neighbours show under it) and writes the whole
`.tscn` again. **A change made to these two rooms in the Godot editor is
lost the next time the builder runs on that room**, so change the plan
instead (or stop building that room and edit it in the editor from then
on). The farm and the house interiors are ordinary scenes: change them in
the editor. A new island is best started by copying `palm_shore.py` to a new
file with its own `FILE` (the scene to write) and `NODE` (the top node's
name).

## 13. Sound and music

Every sound and tune of the base game was made by the Python scripts in
`raw_assets/audio/synth/` (its README says how to run them and how to change
a tune). Replace any of them by saving your own file over it, with the same
name.

| Music (`assets/audio/music/`) | Plays in |
|---|---|
| `village_theme.ogg` | Title screen, Sunhaven, Hydra's farm, the ending pages |
| `beach_theme.ogg` | Palm Shore |
| `house_theme.ogg` | Every house inside: the cottage, the storehouse, the store, the tavern, the inn, the casino and Hearth & Home |
| `boss_theme.ogg` | The three temple lairs, the deck of Blackgale Fort and the Champion's Trial (`src/entities/objects/champion_gong.gd` plays it) |
| `final_boss_theme.ogg` | The Eye of the Storm, while Thalassor lives (the calm eye plays `beach_theme.ogg` after), and the last round of the Champion's Trial |
| `woods_theme.ogg` | Verdant Isle |
| `fields_theme.ogg` | Coral Isle and Ember Isle |
| `shrine_theme.ogg` | The Jungle Temple (hall and bow room) and the Champion's Ring |
| `cave_theme.ogg` | The Tide Temple (hall and deep hall) |
| `mine_theme.ogg` | The Ember Temple (hall and forge) |
| `mothership_theme.ogg` | Blackgale Rock and Blackgale Fort (yard and armory) |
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
bottom middle. The hero can talk to a villager from **Talk Reach** pixels
away (46, feet to feet); Bosun Wren, behind the bars of a cell, is heard from
72. The base game's villagers were drawn by
`raw_assets/sprites/make_villagers.py`, in the hero's style: every part (shirt,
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
villager's picture (`keeper.png` for `sprites/npcs/keeper.png`), so the game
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
| `keeper.png` | Keeper Tamsin of the Great Lighthouse (Sunhaven) |
| `sailor.png` | Captain Corwin, the harbor master (Sunhaven docks) |
| `smith.png` | Hedda the smith (Sunhaven, by the forge) |
| `guard.png` | Guard Oswin (Sunhaven, on the east road) |
| `farmer.png` | Farmer Bram (Sunhaven) |
| `baker.png` | Baker Mira (Sunhaven) |
| `child.png` | Pip (Sunhaven) |
| `seer.png` | Orla the seer (Sunhaven); the scene is `fortune_teller.tscn` |
| `stargazer.png` | Vesper the stargazer (Sunhaven, at night) |
| `angler.png` | Maren the angler, who gives the fishing rod (Palm Shore) |
| `dog.png` | the stray dog (Palm Shore); the scene is `stray_dog.tscn` |
| `shopkeeper.png` | Tobin (Tobin's Goods) |
| `barkeep.png`, `bard.png`, `dealer.png` | Greta, Lyra and Marlow (the Salty Gull) |
| `innkeeper.png` | Fenwick (the Rose and Anchor) |
| `host.png`, `croupier.png` | Viola and Silas (the Lucky Star) |
| `carpenter.png` | Juniper (Hearth & Home) |
| `elder.png` | Old Nerys, the hermit of the reef (Coral Isle) |
| `miner.png` | Sooty Pell, the old prospector (Ember Isle) |
| `bosun.png` | Bosun Wren of Captain Corwin's old crew (in the cell of Blackgale Fort's armory) |

**Adding a villager:** in Godot, open the room, drag `villager.tscn` from the
FileSystem dock onto the Actors node, move it where they should stand (the
node's position is their feet) and fill in the Inspector:

- **Speaker Name:** shown in the dialogue box, in capitals.
- **Picture:** drag a picture from `assets/sprites/npcs/` onto it.
- **Portrait:** leave it empty to use the portrait with the picture's file
  name from `assets/ui/portraits/`.
- **Talk:** one entry per box of text. A long entry is split over several
  boxes by itself. Use capitals, digits and simple punctuation (the pixel
  font has no small letters); `{attack}`, `{jump}` (the OK / DASH button),
  `{shoot}`, `{dash}` and `{move}` become the player's own buttons.
- **Later If** and **Later Talk:** once the hero has the item named in Later
  If (`sword`, `bow` ...) or once the chest, door or boss with that id is
  done (`thornmaw`, `sunhaven_storehouse_door` ...), the villager says
  Later Talk instead of Talk.
- **Last If** and **Last Talk:** the same, and they win over Later Talk.
- **Dialogue File:** for a villager with a lot to say over the whole story,
  pick a `.json` file in `data/dialogue/` here instead (Keeper Tamsin uses
  `keeper_tamsin.json`; Captain Corwin, Hedda, Vesper and Orla the seer have
  theirs too). Talk, Later Talk and Last Talk are then not used. The
  file holds a list of `stages`; each has an `if` and its `lines`, and the
  **last** stage whose `if` has happened is said, so keep them in story
  order. `if` is an item id or a flag like Later If, empty for the first
  stage, or a list (`["shard_jungle", "shard_tide", "shard_ember"]`: all of
  them must have happened). A stage can also save a flag when it is said
  (Keeper Tamsin's last stage has `"sets": "lighthouse_lit"`), which the
  QUESTS page and other villagers can wait for. The game tests check that
  every id a stage waits for can happen.
- **Prompt Word:** the word in the hint above the head (TALK; the fishing
  post says FISH). **Faces Hero:** turns the picture to look at the hero
  standing near (off for things that are not people). **Buys Catch:** the
  villager buys the fish in the hero's bag: while it holds any, talking
  sells them all and the villager says what they paid.

**Small quests** use the **Quest** group in the Inspector. Maren on Palm
Shore is the example: talking to Maren sets the flag `maren_asked`, which is
also Maren's Gift If, so the same talk hands over the fishing rod.

- **Sets Flag:** talking to this villager sets this flag (`maren_asked`,
  `tamsin_met`). Other villagers can then use it in Later If, Last If, Shown
  If ...
- **Shown If:** the villager is only in the room once this has happened. If
  it happens while the hero is in the room, the villager appears in a puff.
  **Hidden If:** the villager leaves in a puff once this has happened, after
  the conversation ends (the stray dog on Palm Shore once petted).
- **Night Only:** the villager is there only at night (see "Outdoors" in
  the room settings); by day they are away. If night falls or the morning
  comes while the hero is in the room, they come or go in a puff. Vesper
  the stargazer in Sunhaven is one.
- **Gift If, Gift Item, Gift Amount, Gift Id:** once Gift If has happened,
  the next conversation hands over the gift (an item id such as `coins` or
  `potion`, and how many), only once. Gift Id is the name the game remembers
  that by, so no chest or other gift may use it. The gift comes without a
  message of its own: say what it is in the lines the villager speaks then.
  Keeper Tamsin gives Hydra the sword this way (Gift If `tamsin_met`, Gift
  Id `tamsin_sword`).

**Lost things** are quest items (`src/entities/pickups/quest_item.tscn`):
walking over one picks it up, saves its **Item Flag** and shows its
**Message**. Make a villager's Last If and Gift If that Item Flag, and the
villager thanks the hero and hands over a reward once it is found. **Picture**
changes what it looks like (on its own it shows
`assets/sprites/items/lucky_shell.png`, drawn by
`raw_assets/sprites/make_shell_art.py`). No room has one yet.

**Star shards** (`src/entities/pickups/star_shard.tscn`) are for Vesper the
stargazer's quest. Three lie on Hearth Isle, in Sunhaven, on the farm and on
Palm Shore, each with its own **Pickup Id** (`star_shard_town`,
`star_shard_farm`, `star_shard_shore`, listed in `SHARDS` in
`star_shard.gd`). By day there is nothing to see; at night a shard twinkles
and glows, and walking over it picks it up. Once all three are found the
flag `star_shards_all` is set: it is Vesper's Gift If, and the gift is the
`moon_pendant`. To move a shard, drag its StarShard node in its room (for
Sunhaven and Palm Shore, move it in the room plan, see "The island rooms" in
section 12).

**The dog and buried things.** The stray dog on the clifftop of Palm Shore
(`src/entities/npcs/stray_dog.tscn`, a villager with a script of its own)
sets the flag `dog_adopted` when petted (its **Sets Flag**, and also its
**Hidden If**), then gets up as the hero's dog (`src/entities/npcs/dog.gd`).
From then on the game puts the dog beside the hero in every room.
It smells three kinds of things near the hero: a **DigSpot**
(`src/entities/objects/dig_spot.tscn`), which it digs up; a piece of heart
or a cracked wall, at which it barks. A DigSpot shows nothing until it is
dug up; then it leaves a small hole. Drag one into a room's `Actors`, on open
ground the dog can walk round, and give it a **Pickup Id** from `SPOTS` in
`dig_spot.gd` (each used once), an **Item Id** (`coins`, `potion` ...) and
an **Amount**. The quest `dog` in `data/world/journal.json` waits for every
id in `SPOTS`: add a new id to both. There are five: in Sunhaven
(`dug_sunhaven`), on Palm Shore (`dug_shore`), Coral Isle (`dug_coral`) and
Ember Isle (`dug_ember`), all coins, and on Verdant Isle (`dug_verdant`), a
piece of heart (Item Id `heart_piece`, Amount 1; listed in `heart_pieces`).
A DigSpot can also hold **Coins** as well as its item, show its own
**Message** when dug up (empty: the dog's usual words and the item's), and
wait with **Needs** (an item id or a flag): until that has happened it is
not buried at all, and the dog cannot smell it. The sixth spot,
`dug_hoard`, is the corsairs' hoard on the islet east of Coral Isle: it
Needs `vex_chart` (the chart Captain Vex leaves behind, its picture
`assets/sprites/items/corsair_chart.png` drawn by
`raw_assets/sprites/make_chart_art.py`) and holds the scout's spyglass and
150 coins. Its own quest, `hoard`, follows it, so the dog's quest leaves it
out.

**Orla the seer** (`src/entities/npcs/fortune_teller.tscn`, a villager
with a script of its own) sells hints. The first talk is free and says
**First Talk**. After that, for **Price** coins Orla says **Talk** and then
the hint for the first secret or piece of heart not found yet, from the
`hints` list in `data/world/journal.json` (see "The quest journal"). A hint
is paid for once: Orla repeats it for free until that thing is found. With
too few coins Orla says **Poor Talk**, and once everything is found **Done
Talk** (a hint whose `gone_after` has happened is skipped). Write `{price}`
in Orla's lines for the price. With a **Dialogue File** (Orla has
`data/dialogue/orla_seer.json`), what Orla says before a paid hint
comes from its stage for the story so far instead of Talk.

**After the end.** Once Thalassor falls (the flag `storm_broken`), a saved
game goes on in Sunhaven. The last stage of a villager's Dialogue File can
wait for that flag (Orla's does), and so can a villager's Later If or Last If
(Greta, Lyra and Viola say something new then). Any sign
(`src/entities/objects/hint_sign.tscn`) can change its words the same way
with **Later If** and a **Later Message**: the welcome sign of Sunhaven
(WelcomeSign) changes once the lighthouse is lit (`lighthouse_lit`).

The game tests check that every villager has a picture, has something to say
(Talk, or a Dialogue File whose first stage is said from the start) and does
not stand inside a wall, that every quest item has an Item Flag and
a message, and that Orla's first talk is free, a hint costs Orla's price
once and the seer knows when everything is found.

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
broken), and a **Picture**: `cracked_cliff.png` for a rock wall (two tiles
wide), `cracked_rock.png` for the same standing upright, `cracked_tide_wall.png`
for the Tide Temple's walls, `cracked_basalt.png` and `cracked_ember_wall.png`
for the black rock of Ember Isle and the Ember Temple's walls, `cracked_fort_wall.png`
for the walls of Blackgale Fort, or your own. The wall takes the size of its picture. Put it
over a gap in the wall tiles, with whatever it hides behind it (a way on, a
chest, a piece of heart). **Rubble Color** is the colour of the stones that
fly off. If the wall hides a secret place, add its Wall Id to `secrets` in
`data/world/journal.json` (section 18), so the QUESTS page and the victory
screen count it. Coral Isle, the Tide Temple, Ember Isle and the Ember
Temple, Blackgale Rock and the fort's armory have some: see
`raw_assets/maps/coral_isle.py`, `tide_temple_01_hall.py`, `ember_isle.py`,
`ember_temple_02_forge.py`, `blackgale_rock.py` and
`blackgale_fort_02_armory.py`.

**The corsair grapple and mooring posts:** the grapple (Bosun Wren's gift,
item id `grapple`) throws a hook up to eight tiles. It catches on a
**mooring post** and the rope pulls the hero across, over deep water or
lava; it dazes ordinary creatures (`daze()` in
`src/entities/enemies/enemy.gd`), snags dropped coins, hearts and scrap
and brings them back, and clinks off walls. Its numbers (reach,
speeds, how long a daze lasts) are at the top of
`src/entities/player/hero_grapple.gd`. To add a crossing, drag
`src/entities/objects/grapple_post.tscn` onto a room's Actors node twice,
one post on each side of the water, at most eight tiles from the ground
around the other post (so the hero can get back). The post's position is its
feet; the hero lands on open ground right beside it, so leave at least one
walkable tile next to each post. A post that only the **long chain** reaches
(twelve tiles; the flag `long_chain`, set by the quest item in the hoard of
the Smugglers' Grotto) has **Long Chain** ticked in the Inspector. The room
check in `tests/room_checks.gd` makes sure of all this. The Smugglers'
Grotto is built from `raw_assets/maps/smugglers_grotto_01_cave.py` and
`smugglers_grotto_02_hoard.py`; its two hoard guards have **Always Elite**
ticked (any creature can: it is then always an elite). The
four islets with pieces of heart are in `raw_assets/maps/verdant_isle.py`
(`pond_piece`), `coral_isle.py` (`sandbar_piece`), `blackgale_rock.py`
(`wreck_piece`) and `sunhaven.py` (`gull_rock_piece`).

The game tests check that every cracked wall has a Wall Id and a picture.

## 16. Energy gates and boss rooms

**An energy gate** (`src/entities/objects/energy_gate.tscn`) blocks a
doorway until everything in **Opened By** has happened. Opened By is a list
of ids: crystals (their Barrier Id), chests, doors, walls, braziers, a room's
Clear Flag or bosses. Each time one more is done the gate tells the hero how
many are left. Give it a **Gate Id** no other thing uses, so it stays open.
**Size** is the size of the field (64 x 32 fills a doorway two tiles wide);
its position is the bottom middle. **Color** changes the field, **Label** is
what the messages call it ("THE ENERGY GATE FLICKERS") and **Hint** is what
the hero is told when hitting it. Turn **Announce** off for a gate that
should open without a message of its own (for example when a boss's fall
already says the way is open). A gate whose Opened By has all happened
before the hero comes in (for example in a save from before the gate was
added) is simply not there. No room has one yet; the temples will.

**Boss rooms seal themselves.** A room with a living boss (an enemy with a
**Boss Name** and a **Boss Id**) puts a red storm seal over every one of its
exits by itself, says so in a message ("A STORM SEAL SHUTS THE WAY OUT!"),
and the seals open again when the boss falls, so the hero cannot walk out of
the fight. Nothing needs to be placed by hand. An exit that already has a
gate waiting for the boss within three tiles of it keeps just that one. The
seal's colour and message are `SEAL_COLOR` and `SEAL_MESSAGE` at the top of
`src/world/room.gd`. A boss that only wakes later seals the room when it
wakes.

**The bosses.** Their pictures are in `assets/sprites/bosses/`
(section 11) and their scenes in `src/entities/bosses/`: Thornmaw, King
Pincer, Cinderhulk, Captain Vex and Thalassor. Any enemy with a **Boss Name** in the Inspector gets the health bar
at the top of the screen while it is in the room, and **Boss Title** is the
line of words under the name on the title card that comes up across the
middle of the screen when its fight starts (`src/ui/hud/boss_intro.gd`; keep
it short, about 30 letters). A boss's **Boss Id** is the name the game
remembers it by once beaten: `thornmaw`, `king_pincer`, `cinderhulk`,
`captain_vex` and `thalassor`. What the screen says when one falls is in
`BOSS_MESSAGES` in `src/main/game.gd`, by that id; the trophy cabinet in the
cottage waits for the same ids (`EARNED_BY` in
`src/entities/objects/trophy_shelf.gd`). Beating the boss named `FINAL_BOSS`
in `src/main/game.gd` (Thalassor) sets the flag `storm_broken`, shows THE
STORM BREAKS!, plays the victory fanfare and then the ending pages
(section 21) and the victory screen.

The game tests check that every energy gate has a Gate Id and an Opened By
list.

**A locked iron gate** (`src/entities/objects/locked_gate.tscn`) blocks a
doorway until the hero walks into it with a key. Its position is the bottom
middle; its **Picture** (`fort_gate.png`, two tiles wide) sets its size.
Give it a **Gate Id** no other thing uses, so it stays open. With **Opened
By** empty any common key opens it (and is used up); with an item id or a
flag there (`captains_key` for the keep gate of Blackgale Fort), only that
opens it, and no key is used. **Locked Message** is what the hero is told
at a locked gate, **Open Message** what is said when it opens.

**A cannon** (`src/entities/objects/cannon.tscn`) fires a cannonball
(`src/entities/projectiles/cannonball.tscn`) every **Interval** seconds in
the direction of **Aim** (`Vector2(0, 1)` is down, `Vector2(1, 0)` right),
but only while the hero is within **Reach** pixels; **Delay** puts cannons
side by side out of step. A fuse sparks just before each shot. The sword
can bat a cannonball back: it flies home and wrecks its cannon. A bomb
wrecks one too. Put cannons in a room's Actors node; Blackgale Rock and the
fort's yard and armory have them.

**Stormy rooms.** Tick **Stormy** on a room's top node (with **Outdoors**)
and rain falls there always, whatever the weather, until the flag
`storm_broken` is set at the end of the story. Blackgale Rock, the roof of
the keep and the Eye of the Storm are stormy.

**A boss asleep in plain sight.** A boss script can have a function
`is_asleep()`; while it returns true, the boss bar and the title card wait
(Thalassor sleeps under its whirlpool until the hero comes near). And in
every boss fight the camera leans towards the boss, so that a big one stays
on the screen with the hero (`BOSS_LEAN` and the values next to it at the
top of `src/entities/player/player.gd`).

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
drawn over it. A **Message** is shown when a stone drops in: useful when the
gate it opens is in another room (the Tide Temple's deep hall says so).

To make a puzzle, add stones and sockets to the room's Actors node, then an
energy gate (section 16) with every Socket Id in its Opened By list. Stones
that are not in a socket go back to where they started each time the hero
enters the room, so a stone pushed into a corner is never a dead end: leave
and come back. Say so on a sign. **Push Delay** (how long the hero must push)
and **Move Time** are in the Inspector.

The Jungle Temple's bow chamber and the Tide Temple's deep hall have one
(`raw_assets/maps/jungle_temple_02_bow.py` and `tide_temple_02_deep.py`).
The game tests check that every stone
and socket has an id and stands on the tile grid clear of walls, and that no
room has more sockets than stones.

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
  villager's **Sets Flag** is the usual way: Maren sets `maren_asked` when
  you first talk on Palm Shore, and the quest for the golden carp shows up.
- Each step has an `until` and a `text`. The page shows the text of the
  first step whose `until` has not happened yet. `until` is an item id or a
  flag, or a list of them in square brackets (`["star_shard_town",
  "star_shard_farm", "star_shard_shore"]`): the step is done once all of them
  have happened.
- A step's `where` is the `id` of a place in `data/world/world_map.json`
  (`sunhaven`, `shore` ...) where that step happens. The map in the
  pause menu marks it: a gold diamond for the main quest, a small dot for
  the others, and the QUESTS page names the place. Leave it out for no
  mark. A room "inside" another place on
  the map (the farm and every house are inside `sunhaven`) uses that place.
- `done` is shown once every step is done.

A flag is the **id** of something that happened: a chest's Chest Id, a
crystal's Barrier Id, a gate's Gate Id, a cracked wall's Wall Id, a boss's
Boss Id, a socket's Socket Id, a villager's Sets Flag or Gift Id, a quest
item's Item Flag, or `visited_` plus a room's file name without `.tscn`
(`visited_palm_shore_top`). Keep each text short: it must fit in two lines of 46
letters.

`secrets` lists the ids counted as SECRETS on the QUESTS page and on the
victory screen (cracked walls that hide places, hidden chests and the like;
the list is empty for now), and
`heart_pieces` the id of every piece of heart (its Pickup Id, or the Gift
Id, Sold Id or DigSpot Pickup Id of one given, sold or buried). Add a new secret or
piece of heart there too, and a hint for it to `hints`: Orla the seer in
Sunhaven sells these, the first one not found yet, so keep the list in the
order a player finds things (easiest first). Each hint must fit in one
dialogue box (four lines of 48 letters); write `{attack}`, `{jump}` (OK /
DASH) ... to name the player's buttons. Each hint also names its `where`: the id of the
place on the map (from `data/world/world_map.json`) where that thing is.
With the scout eye, the map puts a pink sparkle on every place that still
hides something. `gone_after` (optional) is an id after which that thing can
no longer be reached: after it, Orla does not sell that hint and the map
does not mark it (none of the hints of Hearth Isle needs one). The game tests check every `where` and `gone_after`. The victory screen's COMPLETE percentage counts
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
room. The base game has one on the town square of Sunhaven (`sunhaven`) and
one on Palm Shore (`palm_shore`).

**Adding a waystone:** in Godot, open the room, drag `waystone.tscn` onto
the Actors node and move it where it should stand (the node's position is
its foot). Then:

- Give it a **Stone Id** no other waystone uses, such as `verdant`.
- Add an entry point named `Waystone` under the room's `Entries` node, a
  tile below the stone and one to the side (so the hero does not hide the
  stone), clear of trees and walls: the hero arrives there.
- In `data/world/world_map.json`, add `"waystone": "verdant"` (its Stone Id) to
  the place of that room.

The game remembers an awake stone by the flag `waystone_` plus its Stone Id
(`waystone_verdant`). The game tests check that every waystone has an id of its
own, stands clear of walls, has its `Waystone` entry (with nothing solid
on it) and is listed for its
place on the map, and that waking one and travelling by the map works.

## 20. The creature book

The **CREATURES** page of the HERO screen (Tab, or CREATURES in the pause
menu) has a box for every kind of enemy, listed in `data/world/bestiary.json`
in the order shown (seven boxes to a row). Its tip shows the picture, the
name, how many were beaten and the `text`. Each entry has:

- `id`: the file name of the enemy's scene without `.tscn`
  (`sand_crab`). The game counts every enemy beaten by this name, and
  saves the counts with the adventure.
- `name`: shown once the hero has beaten one.
- `scene`: the enemy's scene. The page shows the picture of its `Sprite`
  node, at half size (one real pixel per picture pixel); a picture too big
  for its box (the largest bosses) is shown at a quarter.
- `frame`: which frame of that picture to show (0 is the first; the
  burrowing vine's frame 2 shows it out of the ground).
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
(the Sunhaven tune, started once the victory fanfare is over). The pictures
are drawn by `raw_assets/ui/make_isle_story_art.py`, like the opening ones.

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

- `id`: the item's id, as `src/core/items.gd` names it (`golden_hook`).
  The icon is the one that file gives the item.
- `name`: shown in the tip once the hero has found the item.
- `text`: what the item does, at most three lines of 46 letters. `{attack}`,
  `{shoot}`, `{bomb}`, `{grapple}`, `{jump}` (OK / DASH), `{dash}` or `{bag}` show the
  player's own buttons.
- `where`: where to look for it, shown in the tip while the item is not found
  yet (`SOLD IN TOBIN'S STORE IN SUNHAVEN.`). Every item needs one.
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
    `shards`: every bounty paid, every kind of fish caught, every piece
    of heart or secret found, one of every kind in the creature book beaten,
    the three Sun Shards gathered. No `goal`: the game counts them.
  - `flag`: a saved flag; `goal` is its name, such as the id of a boss
    (`thalassor`).
  - `item`: an item kept; `goal` is its id (`champion_crest`).
  - `hero_win`: the game won in Hero Mode.

The game looks at the feats twice a second (`src/core/feats.gd`) and shows a
banner the moment one is earned (`src/ui/hud/feat_banner.gd`). The game tests
check that every feat has its own id and a kind the game knows, that every
name and text fits, and that beating a first creature earns FIRST FOE.
