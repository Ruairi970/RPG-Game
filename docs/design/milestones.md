# Milestones

| Milestone | Goal | Gate |
| --- | --- | --- |
| M1 Rules core | Headless rules for the side-view line, body parts, intents, actions, evidence, mutations, offers, saves | Scripted histories produce Borrowed Peal, Lantern Ribs, Hush Orchard and none correctly; same trace replays identically; save/reload mid-offer is safe |
| M2 Graybox room | One playable room with one threat, one terrain trick, one offer used immediately | Two opposite approaches recorded; Ruairi plays both |
| M3 The loop | Depot, prep, district, Resonance, wounds, retreat, death, second expedition | Loft and Garden each change the same district; a third route works; no duplicate payouts on reload |
| M4 Growth | Full creator, three bloodlines with forks and mutation thresholds, skills by use, two milestones and a hybrid | Three builds clear the climax differently on one seed; every origin, body and bloodline combination answers the first threat |
| M5 Look and sound | Two studies each, then one direction applied | Greyscale thumbnail test; motif revoiced for an evolved hero; captures saved |
| M6 Vertical slice | Polish, accessibility, export, outside playtests | A new player can explain why an offer appeared |

The worked examples (drowned bell orchard, Coppervein, Afterimage, Signal Loft, Rain Garden) and the
detailed test cases from the original spec move into docs/design/ as reference material. They are
examples, not requirements.

Plugin loading note: cloud project threads don't load third-party plugins from the repo's
.claude/settings.json. Keep them enabled at claude.ai/customize/plugins so new threads pick them up.
