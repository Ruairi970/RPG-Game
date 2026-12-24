# Generated histories and names: design

## What Ruairi asked
- 2026-12-22 01:12 (card): plan generated histories and names after the hub; text only, maps stay
  hand-built.
- 2026-12-24 17:28: "Move to the next step".
- 2026-12-24 17:34: "ignore the premise of starting on rathlin island and use a sophisticated, sensical
  randomly generated history using tried and tested techniques, but avoid hard coding any names of
  people or places".
- 2026-12-24 17:36 (card): "Only the history". The five hand-built places and the start stay.

## Intent
Every new game has its own deep past: peoples, their places, their notable people and the things they
made, linked by causes a player can follow ("the war came from a dispute over the ford"). The player
finds it in pieces, trades the pieces as secrets and reads them in date order in a journal. Nothing in
it is written by hand except the sounds, meanings and sentence patterns it is built from.

## Setting
It is the past of the realm the System laid over Earth: the peoples whose ruins, relics and stories
came through with it. The history ends with the Integration, the moment their world met ours. It
explains why a carved stone or a relic from a world no one on Earth remembers turns up in Ballycastle.

## Tried and tested techniques used
1. **Simulated legends** (Dwarf Fortress world generation). Before play, a coarse simulation runs
   centuries in steps: peoples found sites, grow, trade, quarrel, fight, make peace, raise shrines,
   craft artifacts, lose them, and abandon sites. Historical figures are born, take roles (leader,
   smith, priest, champion), marry, inherit, hold grudges and die. Each event is chosen from what the
   state allows, weighted by the people's temperament, and records its cause, so causes chain.
2. **Naming languages** (Martin O'Leary, "Generating naming languages"). Each people gets a generated
   language: a subset of consonants and vowels, a syllable shape such as CVC or S?CVF, a spelling
   style, banned clusters, and morphemes. One syllable is one morpheme; morphemes are kept in pools so
   names reuse them and a people's names sound alike. Our addition: morphemes are tied to meanings from
   content (ash, ford, grey, hill), so a place can be shown as "Tashkel (the grey ford)", as Dwarf
   Fortress translates names. Names of 5 to 12 letters, no duplicates.
3. **Two accounts of each event** (Caves of Qud's sultan histories, Grinblat and Bucklew 2017). A
   replacement grammar writes a plain account (the chronicle) and a carving in the winner's voice that
   praises them and leaves out what went badly, so the two can disagree.

## What is generated, and its limits
- 3 peoples, each with a temperament from content (builders, raiders, traders, devout), a language
  and a home terrain kind.
- About 12 sites on an abstract graph of neighbours (no map); kinds from content (hold, village,
  shrine, ford, mine, tower) and terrains (coast, moor, forest, hills).
- Notable figures only (leaders, smiths, priests, champions and their kin), not whole populations.
- About 400 years in 10-year steps, then the Integration.
- Event types (rules, one each): founding, growth, hard years, trade, dispute, raid, war and conquest,
  peace, marriage alliance, succession (heir or usurper), shrine raised, artifact made, artifact given,
  taken or lost, abandonment. Outcomes compare strength (population and champions), with a small draw
  from the history stream; no dice shown to the player.
- Artifacts: an item kind and a material that map to the game's blueprints and mods, named in their
  maker's language. One artifact that history lost is in the world as a relic.

## Finding it in the game
- Carved stones (a history mark) in the hand-built places: each tells the next untold carving.
- The relic, hidden (Hidden part and searching): its generated name, description and mods; examining
  it gives its chronicle.
- The salt rite: a person who knows old stories tells one chronicle for 50 rite balance (Qud's water
  ritual gives sultan gospels).
- Every fragment is a secret: 25 XP the first time, shareable in the rite for +50.
- Journal (J): known fragments in date order with their place and people, the names' meanings, and
  the world seed.

## Determinism and saves
A world seed per new game and a new "history" random stream; the same seed gives the same history
to the byte. The generated history is saved in the world file. A save from before this milestone
generates one from its saved master seed.

## Non-goals and anti-goals
- Not: generated maps or places to walk (Ruairi, 17:36), whole populations,
  history continuing during play, relics that shift standing, Markov-chain books.
- Anti-goal: an event with no cause or a text that names nothing concrete. Every war names its cause,
  every artifact its maker, material and fate.

## Qud differences to list in qud-parity.md
Qud simulates five sultans with random events and invents causes afterwards; this simulates peoples
and figures whose events need a cause first (closer to Dwarf Fortress). One relic a game. Fragments
come in date order per carving rather than at random.

## Sources
- Caves of Qud sultan histories: https://wiki.cavesofqud.com/wiki/Sultan_history
- Grinblat and Bucklew, "Subverting historical cause and effect", PCG workshop 2017:
  https://pcgworkshop.com/archive/grinblat2017subverting.pdf
- Martin O'Leary, "Generating naming languages": https://www.mewo2.com/notes/naming-language/
- Dwarf Fortress world generation and legends: https://en.wikipedia.org/wiki/Dwarf_Fortress
