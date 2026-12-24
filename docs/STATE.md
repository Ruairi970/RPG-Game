# STATE

**Milestone:** Generated histories and names, built 2026-12-24 from docs/plans/histories.md after
Ruairi's "Move to the next step" (17:28), his steer (17:34: a sophisticated, sensible generated history,
not tied to Rathlin, no hand-written names) and his card (17:36: only the history; maps stay).
Branch claude/project-thread-ifz6jk from main. Q6 (PR 9) and Q7 (PR 10) are merged into main.
**Last verified:** 2026-12-24, `scripts/test.sh` with Godot 4.7.1: 400 tests, 0 failures, incl.
test/rules/architecture_test.gd.

## New (docs/design/qud-parity.md, row "Generated histories and names")
- **Naming languages** (`rules/history/naming_language.gd`): Martin O'Leary's method; each people has
  its own sounds, syllable shape, spelling and morphemes tied to meanings ("the grey ford").
- **Simulated legends** (`rules/history/history_sim.gd`): 3 peoples, 12 sites, notable figures, 400
  years; founding, trade, disputes, raids, wars, peace, marriages, shrines, artifacts, succession and
  usurpation, abandonment, the Integration. Every fight names its cause.
- **Two accounts** (`history_writer.gd`, content/history/texts): a chronicle and a boastful carving.
- **Finding it** (`rules/world/lore.gd`): 5 carved standing stones (Brockley 2, Church Bay, East
  Light, Ballycastle seafront), one hidden relic (East Light south shore), the salt rite (Cathal,
  Niamh). Each fragment is a secret (25 XP once). Journal: J.
- A fresh world seed per game, shown in the journal; the history is saved in world.json; a Q7 save
  writes one from its master seed.

## Gates
- [x] Q3 to Q7 gates still pass
- [x] Histories gate as an automated walk (test/rules/histories_gate_test.gd): two seeds, every stone
      and the relic read, journal oldest first, different pasts and names
- [ ] Ruairi reads a few generated pasts (stills: docs/evidence/histories)

## Next action
Ruairi reviews the histories pull request. Q8 (LitRPG depth) needs his go-ahead.
