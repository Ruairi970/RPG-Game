# Generated histories and names: plan

> For agentic workers: execute with superpowers:executing-plans, task by task, test first.

**Goal:** each new game writes its own past (peoples, sites, figures, artifacts and the events
between them), and the player finds it as carvings, a relic and salt-rite stories, read in order in a
journal.

> Ruling (2026-12-24 17:34, Ruairi): the first draft below Tasks 3 and 4 (five keepers across
> Rathlin's real eras) was replaced: the history is a Dwarf Fortress-style simulation with naming
> languages and no written names, not tied to Rathlin. Tasks 3 and 4 were built as: content in
> content/history (sounds, meanings, kinds, temperaments; texts per event key), NamingLanguage,
> HistorySim, HistoryWriter, History. See the spec. Task 5's carvings tell their own people's
> boasts (HistoryMark.slot counts round the peoples).
**Spec:** docs/superpowers/specs/2026-12-24-histories-design.md
**Architecture:** content/history holds eras, domains and event types (Resources, validated on load).
rules/world/history_grammar.gd expands templates; rules/world/history.gd generates and saves the
history from the "history" stream; rules/world/lore.gd reveals it (examine, relic dressing) and takes
the examine rule out of zone.gd; rite.gd sells one gospel; the view gets a journal (J).

## Global constraints
- Godot 4.7.1, typed GDScript; rules/ never touches scenes; no new dependency.
- Deterministic: one seed gives the same history to the byte; only the "history" stream is drawn.
- Systemic: no rule names a keeper, era, place or person; everything comes from content.
- No placeholders; real people are never characters; all keepers and rivals invented.
- A Q7 save loads (no history saved: generate one from the saved master seed).

## Review focus
1. A domain or era with an empty word list: validation must refuse it on load, not crash mid-game.
2. A template naming a slot the event never fills: validation must catch it.
3. Two carvings for one era found out of order: each reveals the next unknown fragment, never a repeat.
4. All fragments of an era known: the carving says it has nothing new, gives no XP.
5. The relic picked up, carried to another zone and saved: keeps its generated name and mods.

## Tasks
1. **Seed and stream.** Add "history" to RngStreams.NAMES. The creation screen gives each new game a
   seed (unix time mixed with ticks); `--seed=N` for captures. Tests: a new stream does not change the
   other streams' first draws for a seed; an old save without it loads.
2. **Grammar.** `HistoryGrammar.expand(template: String, ctx: Dictionary, rng) -> String`: `#slot#` reads
   ctx (a String, or an Array to pick from), `#slot.cap#` capitalises, unknown slots are an error string
   validation catches. `slots(template) -> PackedStringArray`. Tests alone.
3. **Content.** `EraDef` (id, name, year, year_label, syllables first/second, rival_roles, places,
   events allowed), `DomainDef` (id, adjectives, nouns, practices, relic_item, relic_mods),
   `HistoryEventDef` (id, kind origin/life/taking/death, needs, gives cognomen, makes or loses relic,
   gospel and carving templates). ContentDB loads content/history/{eras,domains,events} and validates
   (non-empty lists, slots known, items and mods exist). Write 5 eras, 8 domains, 12 events.
4. **Generator.** `History.generate(db, rng) -> History` with keepers [{name, era, pronouns, domain,
   cognomen, rival, events: [{id, year, gospel, carving}]}] and relics [{id, name, item, mods, keeper,
   event}]. Origin, 6 life events, a taking if none, a death; rationalise rival, place and relic.
   to_dict/from_dict. Tests: same seed same dict; two seeds differ; each keeper has a death last;
   carving differs from gospel; years ascend within a keeper.
5. **Finding.** `Lore.examine(zone, hero_entity, thing)` (moved from zone.gd) handles Secret, the new
   HistoryMark part (era) and the Relic part. `Lore.dress(zone, history)` names relic items when a
   zone is built. Place marks and the relic cache in zones.gd. Fragments are secrets "history:k:e".
   Tests: review focus 3, 4, 5; examine still reveals the old secrets.
6. **Salt rite.** Conversation `lore_era`; rite offers "Ask about the old keeper (-50)" while that era
   has a gospel the hero lacks. Test: buying gives the next gospel and 25 XP; shareable afterwards.
7. **Journal (J).** A panel: fragments by keeper and year, then secrets, then the seed. Hover help.
   Screen test.
8. **Gate, evidence, docs.** Gate: two seeds, a scripted walk finds every carving and the relic and
   reads different lives. Captures; qud-parity, decisions, STATE, ARCHITECTURE; worker play-through.
