# RPG-Game

A single-hero, turn-based survival RPG in isometric 2.5D. The System has remade modern Earth into
something closer to a medieval fantasy realm, and one survivor claims a place of power on Rathlin
Island, off Ballycastle, and grows it into a hub. The bones are Caves of Qud and Cataclysm: Dark Days
Ahead (grid, line of sight, body parts, one seamless world); growth follows LitRPG books like Path of
Dragons; the look aims for an HD-2D feel. Every character is invented.

Status: Q2 isometric graybox built; Q3 (the world's bones and Rathlin) in design. See `docs/STATE.md`.

## Requirements
- Godot **4.7.1-stable** ([download](https://github.com/godotengine/godot/releases/tag/4.7.1-stable))
- GdUnit4 v6.2.3 is vendored in `addons/gdUnit4`

## Play the graybox
Open the project folder in Godot 4.7.1 and press **F5**. You get one grid fight:
- Click a tile beside you to step, or an enemy beside you to strike. Red tiles show exactly what each
  enemy will do next.
- Keys: **1-6** aim at a body part, **R** throw a rock, **N** throw a noisemaker, **A** your archetype
  action, **Space** wait, **Esc** cancel. Hover anything to see what it is.
- Run arguments pick the site: `--site=platform` (rail hounds) or `--site=east_light` (the East
  Lighthouse yard on Rathlin: a seal bull that hunts sound; sound the foghorn or throw noise to pull
  it away), plus `--origin=` and `--archetype=`.

## Run the tests
```bash
GODOT_BIN=/path/to/Godot_v4.7.1-stable scripts/test.sh
```
On Windows, run `addons\gdUnit4\runtest.cmd --godot_binary C:\path\to\godot.exe -a res://test` from the
project folder, or open the project in Godot and use the GdUnit4 panel.

## Layout
- `rules/` scene-free game rules (grid and tactics, body, hero, progression, saves)
- `game/iso/`, `scenes/` isometric presentation
- `content/` authored data (creation options, classes)
- `test/` GdUnit4 tests
- `docs/` state, decisions, research log, design notes and specs
- `CLAUDE.md` standing rules for AI agents
