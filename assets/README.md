# assets/

Finished, game-ready media. Godot imports everything in here and ships it
with the game. Files always go in a sub-folder, never loose in `assets/`.

| Sub-folder | For |
|---|---|
| `sprites/` | Characters, enemies, items, weapons, objects, effects (PNG) |
| `tilesets/` | Tile sheets (PNG) and the TileSet resources built from them, for example `overworld/islands_top.png` and `islands_top.tres` for the island rooms |
| `backgrounds/` | Skies, parallax layers, backdrops (PNG) |
| `ui/` | HUD, menu, icon, portrait and map art (PNG) |
| `audio/` | `music/` and `ambience/` (OGG), `sfx/` (WAV), or your own sub-folder such as `voice/` |
| `video/` | Cutscene and intro videos (OGV) |
| `branding/` | Versions of the game icon, the boot splash, store pictures (PNG) |
| `fonts/` | Fonts (TTF, OTF) |
| `shaders/` | Shader files (`.gdshader`) and the pictures they use |

A new folder directly in `assets/` (next to the ones above) needs an entry in
the folder plan first: see "How to add a new folder" in
[docs/PROJECT_STRUCTURE.md](../docs/PROJECT_STRUCTURE.md). Your own
sub-folders further down, such as `sprites/enemies/slime/`, need nothing.

**Never goes here:**

- Working files (`.aseprite`, `.psd`, `.kra`, audio projects): use `raw_assets/`.
- Scripts and scenes (`.gd`, `.tscn`): use `src/`.
- Names with capital letters, spaces or hyphens. Write `player_walk.png`.

The licence or credits file that came with an asset made by someone else may
stay right next to it (`ofl.txt`, `license.txt`, `credits.txt` ...). List the
asset in [docs/CREDITS.md](../docs/CREDITS.md) too.

Rename and move files only inside Godot's FileSystem dock. Commit the
`.import` file Godot writes next to each asset.

Full guide: [docs/ASSET_GUIDE.md](../docs/ASSET_GUIDE.md)
