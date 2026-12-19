# RPG-Game

A single-hero, turn-based, side-view expedition RPG on modern Earth after the System arrives. Inspired by Darkest Dungeon, Caves of Qud, Cataclysm: Dark Days Ahead and LitRPG books.

Status: **M3 the loop** (playable placeholder, no art). See `docs/STATE.md`.

## Requirements
- Godot **4.7.1-stable** ([download](https://github.com/godotengine/godot/releases/tag/4.7.1-stable))
- GdUnit4 v6.2.3 is vendored in `addons/gdUnit4`

## Play the graybox
Open the project folder in Godot 4.7.1 and press **F5** (or run `godot --path .`).

1. **Depot.** Choose a pack, then **Depart**. You start with no salvage.
2. **District.** Click exits to move between rooms. Take salvage (it fills pack slots). Your goal is the
   **Conservatory Sluice**. Go home from the Depot Gate to bank what you carry.
3. **Fights** start when you enter a red room. Pick an action button, then click a slot. 2 actions per
   turn; **Space** ends the turn.
   - Red lines show exactly where each enemy hit will land.
   - **Throw noise [T]**, **Move [M]**, **Guard ally [G]**, **Brace [B]**, **Strike [S]**.
   - Walk to slot 8 to slip through. **Break away** returns you to the last room, costs Resonance and drops your last item.
   - Wounds stay until you **Rest** at the depot. If your head or torso is destroyed, that survivor dies and a new one arrives.
4. **Homecoming.** The System offers evolutions based on what you did, and names the deeds.
5. **Build.** 3 salvage buys the **Signal Loft** or the **Rain Garden**. Only plot 1 has power, and only
   the powered building changes the next expedition. Try each and see how the district changes.
6. **Save/Load** at the depot.

## Run the tests
```bash
GODOT_BIN=/path/to/Godot_v4.7.1-stable scripts/test.sh
```
On Windows, run `addons\gdUnit4\runtest.cmd --godot_binary C:\path\to\godot.exe -a res://test` from the project folder, or open the project in Godot and use the GdUnit4 panel.

## Layout
- `rules/` scene-free game rules
- `game/`, `scenes/` graybox presentation and play flow
- `content/` authored data (evolutions, structures)
- `test/` GdUnit4 tests
- `docs/` state, decisions, research log and design notes
- `CLAUDE.md` standing rules for AI agents
