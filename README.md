# RPG-Game

A single-hero, turn-based, side-view expedition RPG on modern Earth after the System arrives. Inspired by Darkest Dungeon, Caves of Qud, Cataclysm: Dark Days Ahead and LitRPG books.

Status: **M1 rules core** (no playable scenes yet). See `docs/STATE.md`.

## Requirements
- Godot **4.7.1-stable** ([download](https://github.com/godotengine/godot/releases/tag/4.7.1-stable))
- GdUnit4 v6.2.3 is vendored in `addons/gdUnit4`

## Run the tests
```bash
GODOT_BIN=/path/to/Godot_v4.7.1-stable scripts/test.sh
```
On Windows, run `addons\gdUnit4\runtest.cmd --godot_binary C:\path\to\godot.exe -a res://test` from the project folder, or open the project in Godot and use the GdUnit4 panel.

## Layout
- `rules/` scene-free game rules
- `content/` authored data (evolutions)
- `test/` GdUnit4 tests
- `docs/` state, decisions, research log and design notes
- `CLAUDE.md` standing rules for AI agents
