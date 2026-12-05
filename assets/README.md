# assets/

Finished, game-ready media. Godot imports everything in here and ships it
with the game. Files always go in a sub-folder, never loose in `assets/`.

| Sub-folder | For |
|---|---|
| `sprites/` | Characters, enemies, items, weapons, objects, effects (PNG) |
| `tilesets/` | Tile sheets (PNG) and the TileSet resources built from them |
| `backgrounds/` | Skies, parallax layers, backdrops (PNG) |
| `ui/` | HUD, menu, icon, portrait and map art (PNG) |
| `audio/` | `music/` and `ambience/` (OGG), `sfx/` (WAV) |
| `fonts/` | Fonts (TTF, OTF) |
| `shaders/` | Shader files (`.gdshader`) |

**Never goes here:**

- Working files (`.aseprite`, `.psd`, `.kra`, audio projects): use `raw_assets/`.
- Scripts and scenes (`.gd`, `.tscn`): use `src/`.
- Names with capital letters, spaces or hyphens. Write `player_walk.png`.

Rename and move files only inside Godot's FileSystem dock. Commit the
`.import` file Godot writes next to each asset.

Full guide: [docs/ASSET_GUIDE.md](../docs/ASSET_GUIDE.md)
