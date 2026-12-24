# Q7 rework: Qud healing and sleep, buildings to scale

Ruairi, 2026-12-24 00:19: "Overrule all of your calls, healing should follow caves of Qud where you
regenerate outside of battle at a variable rate, you can sleep anywhere just like in Qud, and
buildings should be more complex and to scale than just requiring one tile." On the stations
card (00:23) he chose "Tinker anywhere, like Qud": stations are removed.

## Qud's rules (wiki.cavesofqud.com/wiki/HP, /Regeneration)
- Natural regeneration each turn: (20 + 2 x (Willpower modifier + Toughness modifier)) / 100 HP.
- Taking damage stops natural regeneration for 5 turns.
- You can rest or sleep anywhere (Ctrl+Space), for a time or until healed; the game fast-forwards and
  enemies can interrupt it.

## Our version
1. **Healing** (`rules/world/healing.gd`, routed from zone's turn tick). Every creature with a body
   regenerates. Rate in hundredths of a point a turn: 20 + 2 x ((Constitution - 4) + (Regeneration - 4)),
   at least 5 (our Toughness and Willpower; a creature without attributes uses 20). Progress builds
   up; each whole point heals the most hurt part (lowest share of its maximum, ties in body order).
   Paused for 5 turns after taking damage and while anything hostile to it is in its sight ("outside
   of battle"). A bleeding part does not regenerate; a crippled part does, and comes back with a scar (ruled
   during the build). A part back at full loses "critical".
   Within 2 tiles of an infirmary the rate is doubled. No dice: the rate varies with attributes.
2. **Sleep anywhere** (`rules/world/rest.gd`, Ctrl+Space): you sleep until healed, or until 06:00 if
   nothing needs healing, at most a day (12 hours at first; the play-through found an afternoon sleep woke at 02:49), a turn at a time (fast-forwarded when nothing in the zone is hostile); you wake when something hostile comes
   into sight or you are hurt. Refused with something hostile in sight. Beds are where islanders live.
3. **Buildings to scale.** A BuildingDef has a footprint (rows of characters) and a legend of pieces:
   `#` a timber wall (new terrain: blocks movement and sight, AV 3, 12 HP, breakable like any wall),
   `+` a doorway, `.` floor, letters for furniture blueprints (bunk, crate, bench, hearth, cot). One
   piece is the building's core (it holds the Building part: residents, worker, note); the others
   point to it. The footprint can be turned (R). Every tile must be open floor, the glow rule holds for
   every tile, and you must stand beside the footprint, outside it. Costs and build time scale with
   size. Taking it down restores the ground, spills what it held and gives half back.
   - Shelter 4x4: walls, a doorway, 2 bunks inside. Timber 6, cloth 2.
   - Stockpile 2x2: a crate and stacked logs on open ground. Timber 3.
   - Workbench 3x2: a back wall, the bench, an open front. Timber 3, scrap iron 1.
   - Forge 3x2: a back wall, the hearth, an open front; outside the glow. Scrap iron 2, timber 2, leather 1.
   - Infirmary 4x3: walls, a doorway, 2 cots; in the glow. Cloth 3, timber 3.
   Residents sleep on a bunk, work from the tile in front of the bench or hearth.
4. **Salvage** is raised to pay for every building and a day's work (test checks the sum).

## Tasks (each test-first)
1. Healing. 2. Sleep anywhere (and remove bed-only sleep). 3. Footprints, timber walls, doorways,
pieces, turning, take-down. 4. Hub people and dawn work on pieces. 5. View: footprint preview, R,
Ctrl+Space, drawing. 6. Salvage, gate, docs, captures, review, play-through.

## Review focus
1. Regeneration during catch-up (a frozen zone) and while asleep.
2. A footprint that overlaps the heart, a person or the zone edge.
3. Breaking one wall of a shelter, then taking the shelter down.
4. A resident whose bunk is blocked; a worker whose front tile is blocked.
5. Saves: footprint tiles, the ground they replaced, pieces and regeneration progress.

## Rulings made during the build
- Crippled parts regenerate and heal with a scar; a worked infirmary mends them at dawn without one.
  Costs if wrong: crippling stops being lasting without a hub.
- The glow went from 3 to 4 tiles so the 4x3 infirmary fits wholly inside it beside the heart.
- Sleep fast-forwards with the frozen-zone catch-up when nothing in the zone is hostile; otherwise a
  turn at a time so whatever comes can wake you. Costs if wrong: none in rules; only speed.
- Striking any tile of your own building takes it down (it is not smashed as a wall); you cannot see
  through your own timber walls.
- The Healing tests were written just before the code, so their failing run showed only the missing
  class: a weak RED.
