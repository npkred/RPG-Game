# raw_assets/

Editable working files: the originals you draw and compose in. Godot ignores
this folder completely, so nothing in here is imported or shipped with the
game. Any file type is fine, and the lowercase naming rule does not apply
here. Names Windows cannot store (such as `aux.psd`, or a name with `?`) and
two names that differ only in capital letters are still rejected.

**Goes here:**

- `sprites/`, `tilesets/`, `ui/`: Aseprite, Photoshop, Krita and similar files
- `audio/`: audio project files. Keep long masters as FLAC (much smaller than
  WAV) or outside the project.
- `reference/`: reference pictures, mood boards, concept sketches
- `palette/`: the game's shared bright palette (`starfall_palette.gpl`, open
  it in your paint program) and `apply_palette.py`, which moves pictures in
  `assets/` onto it. Run it after changing a picture (see
  [docs/ASSET_GUIDE.md](../docs/ASSET_GUIDE.md), section 11).
- `maps/`: the room plans of the Starfall Isles, one `.py` file per room (a
  map drawn with letters, and who and what stands where), and
  `build_rooms.py`, which turns them into the room scenes in `src/world/`.
  Run `python3 raw_assets/maps/build_rooms.py <room>` after changing a plan.
  It writes the whole scene again, so change a built room in its plan, not
  in the Godot editor (or stop building that room).
- Windows (`.ico`) or Mac (`.icns`) icon files, if you ever make one: an
  export preset may point at them here. Godot does not need them: it makes
  the Windows icon from `icon.svg` by itself.

**Never goes here:**

- Anything the game has to load. Export the finished PNG, OGG or WAV into the
  matching folder under `assets/`.
- Files larger than 95 MB. The health check rejects them (and warns from
  50 MB on), and GitHub refuses files over 100 MB.

Do not delete the hidden `.gdignore` file in this folder. It is what makes
Godot skip the folder.

Full guide: [docs/ASSET_GUIDE.md](../docs/ASSET_GUIDE.md)
