# raw_assets/

Editable working files: the originals you draw and compose in. Godot ignores
this folder completely, so nothing in here is imported or shipped with the
game. Any file type and any file name is fine.

**Goes here:**

- `sprites/`, `tilesets/`, `ui/`: Aseprite, Photoshop, Krita and similar files
- `audio/`: audio project files and uncompressed masters
- `reference/`: reference pictures, mood boards, concept sketches

**Never goes here:**

- Anything the game has to load. Export the finished PNG, OGG or WAV into the
  matching folder under `assets/`.
- Files larger than 50 MB. The health check rejects them, and GitHub refuses
  files over 100 MB.

Do not delete the hidden `.gdignore` file in this folder. It is what makes
Godot skip the folder.

Full guide: [docs/ASSET_GUIDE.md](../docs/ASSET_GUIDE.md)
