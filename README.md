# RPG-Game

A single-hero, turn-based, side-view expedition RPG on modern Earth after the System arrives. Inspired by Darkest Dungeon, Caves of Qud, Cataclysm: Dark Days Ahead and LitRPG books.

Status: **M2 graybox room** (playable placeholder, no art). See `docs/STATE.md`.

## Requirements
- Godot **4.7.1-stable** ([download](https://github.com/godotengine/godot/releases/tag/4.7.1-stable))
- GdUnit4 v6.2.3 is vendored in `addons/gdUnit4`

## Play the graybox
Open the project folder in Godot 4.7.1 and press **F5** (or run `godot --path .`).

1. **Fight 1.** The blind bronze warden (red) attacks the moths' warm light (amber) or the last sound it heard. Its red line shows exactly where the next hit lands.
2. Pick an action button, then click a slot. You get 2 actions per turn; **Space** ends the turn.
   - **Throw noise [T]** at the bell's slot to make the warden strike the bell.
   - **Move [M]** next to the moths, then **Guard ally [G]** on their slot to take the hit for them.
   - **Brace [B]** halves the next hit. **Retreat** ends the fight and keeps what you learned.
3. **Offer.** The System offers evolutions based on what you did, and says which deeds earned them.
4. **Fight 2.** Try the new power: **Cast sound [C]**, **Shelter swarm [L]** or **Plant silence [P]**.
5. **R** resets. Try the opposite approach and compare the offers.

## Run the tests
```bash
GODOT_BIN=/path/to/Godot_v4.7.1-stable scripts/test.sh
```
On Windows, run `addons\gdUnit4\runtest.cmd --godot_binary C:\path\to\godot.exe -a res://test` from the project folder, or open the project in Godot and use the GdUnit4 panel.

## Layout
- `rules/` scene-free game rules
- `game/`, `scenes/` graybox presentation and play flow
- `content/` authored data (evolutions)
- `test/` GdUnit4 tests
- `docs/` state, decisions, research log and design notes
- `CLAUDE.md` standing rules for AI agents
