# RPG-Game

A single-hero, turn-based, side-view expedition RPG on modern Earth after the System arrives. Inspired by Darkest Dungeon, Caves of Qud, Cataclysm: Dark Days Ahead and LitRPG books.

Status: **M3 the loop** (playable placeholder, no art). See `docs/STATE.md`.

## Requirements
- Godot **4.7.1-stable** ([download](https://github.com/godotengine/godot/releases/tag/4.7.1-stable))
- GdUnit4 v6.2.3 is vendored in `addons/gdUnit4`

## Play the graybox
Open the project folder in Godot 4.7.1 and press **F5** (or run `godot --path .`).

0. **Creator.** Pick an origin, a body, a bloodline and up to 3 points of traits (bad traits give
   points back). Hover a button to read what it does, then **Begin**.
1. **Depot.** You have 4 salvage. Spend it on provisions (torch, bandage, noisemaker, crowbar, static
   tonic) or save it for a building. Unused provisions are lost when you come home. Then **Depart**.
2. **District.** Click exits to move. Each room costs light; at 0 light every fight is an ambush.
   Take loose salvage, and search curios bare-handed or with the right provision. Your pack has
   8 stacked slots; when it is full, drop a stack. Your goal is the **Conservatory Sluice**. Go home
   from the Depot Gate to bank what you carry.
3. **Fights** start in red rooms. Your side is on the left, theirs on the right, 4 ranks each.
   Everyone acts once a round in speed order (shown at the top). Red lines show exactly where each
   enemy attack will land before your next turn.
   - Pick an action, then click a slot. **Strike [S]** works from your rank 1-2 at their rank 1-2.
   - **Throw noise [T]** lures sound hunters. **Guard ally [G]**, **Brace [B]**, **Move [M]**, **Pass [Space]**.
   - **Break away** returns you to the last room, costs Resonance and drops an item.
   - At **Death's Door** the next blow to your head or torso kills. Bandages and rest pull you back.
4. **Growth.** Skills grow by use and unlock techniques at rank 2. Using your bloodline and coming
   home at high Resonance push it to awaken, one of two ways depending on how you fight.
   Deeds, wins and discoveries also give experience. Each level adds a little toughness. At
   levels 3 and 6 the System opens a **Skill Selection** built from what you did.
5. **Build.** 3 salvage buys the **Signal Loft** or the **Rain Garden**. Only plot 1 has power.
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
