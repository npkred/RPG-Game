# Sound and music makers

The game's sound effects and music were made with these Python scripts, not
recorded: every sound is built from plain waves and noise, and every tune is
written note by note in `make_music.py`.

- `make_sfx.py` writes the sound effects into `assets/audio/sfx/`.
- `make_music.py` writes the music into `assets/audio/music/`.
- `synth.py` holds the pieces both use (waves, envelopes, echo).

They need Python 3 with numpy (`pip install numpy`); the music also needs
[ffmpeg](https://ffmpeg.org/) to write `.ogg` files. Run them from the project
folder:

```
python3 raw_assets/audio/synth/make_sfx.py .
python3 raw_assets/audio/synth/make_music.py .
python3 raw_assets/audio/synth/make_music.py . beach_theme
```

The last line makes only the beach music. To change a tune, edit its
`melody` (one line per bar, `NOTE:beats`, `r` for a rest) or `chords` in
`SONGS`, run the script, then open Godot so it imports the new file.
Your own recorded or bought sounds work just as well: put them in
`assets/audio/` and name them in `src/autoload/sound.gd` or a room's Music.
