# Research log

Checked 2026-12-19. Each entry: need, source, version, licence, decision, risk. Re-check versions before adopting anything marked "candidate".

## Adopted for M1

| Need | Tool | Version | Licence | Decision | Risk |
| --- | --- | --- | --- | --- | --- |
| Engine | [Godot](https://github.com/godotengine/godot/releases) | 4.7.1-stable (pinned) | MIT | Adopted. 4.8 shipped 10 Dec 2026 but GdUnit4's compatibility table stops at 4.7.1. Move to 4.8 once GdUnit4 lists it. | Version bumps need a re-run of all tests. |
| Tests | [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) | v6.2.3 (vendored in addons/gdUnit4) | MIT | Adopted. CLI runner works headless; supports 4.5 to 4.7.1. | Must move in step with Godot. GUT (MIT) is the fallback. |

## Candidates by milestone (free, not installed)

| Need | Candidate | Licence | When | Notes |
| --- | --- | --- | --- | --- |
| 2D lighting | Godot built-in 2D lights (PointLight2D, LightOccluder2D, normal/specular maps, CanvasModulate) | MIT | M5 | First choice. Built-in lights have a per-item light limit (about 15), fine for a few amber pools per room. |
| 2D lighting, many lights | [Lit - 2D Lighting Engine](https://www.godotengine.org/asset-library/asset/5303) | MIT | M5, only if needed | Replaces built-in 2D lights, no per-object light cap, soft shadows, stacked post-processing. Listed for Godot 4.4; check 4.7 support. |
| Shaders | [Godot Shaders library](https://godotshaders.com), GDQuest shader library | Per shader (often MIT/CC0) | M5 | Dissolve, outline, palette-swap, CRT. Check each shader's licence. |
| Camera | Phantom Camera | MIT | M2 | Framing, push-in on heavy hits, shake. |
| Enemy AI | LimboAI (behaviour trees + state machines) or Beehave | MIT | M2-M3 | Our intents are simple and deterministic; start hand-written, adopt only if enemies outgrow it. |
| Dialogue / System notices | Dialogue Manager or Dialogic 2 | MIT | M3 | Survivor exchanges and field reports. System notices can stay plain data. |
| Sprite import | Aseprite Wizard, or Importality (Aseprite, Krita, Piskel, Pixelorama) | MIT | M2 | Keeps animation tags and timing in sync. |
| Pixel art editor | Pixelorama (free) or Aseprite (paid, ~$20) | MIT / proprietary | M2 | Ruairi to choose. |
| Maps | Godot TileMapLayer | MIT | M2 | Built-in; no importer needed for side view. |
| Music | Furnace (tracker), LMMS | GPL (tools only; output is yours) | M5 | Keep editable sources in repo. |
| SFX | jsfxr / ChipTone for prototypes, Audacity for editing | Free | M2-M5 | Generated sounds are ours to use. |
| Placeholder assets | Kenney (CC0), OpenGameArt (filter CC0/CC-BY), Freesound (filter CC0) | CC0 / CC-BY | M2 | Credit everything in CREDITS.md; replace before release. |
| Palettes | Lospec palette list | Free | M5 | Starting point for a ~32-colour palette. |
| Dev console | Limbo Console | MIT | M2 | Debug commands for seeds and evidence. |
| Templates | Maaack's Game Template (menus, pause, scene loading) | MIT | M6 | Saves time on menus. |

Sources: [Godot 2D lights docs](https://docs.godotengine.org/en/4.8/tutorials/2d/2d_lights_and_shadows.html), [awesome-godot](https://github.com/godotengine/awesome-godot), [Best Godot plugins 2026](https://ziva.sh/blogs/best-godot-plugins-2026), [GdUnit4 compatibility table](https://github.com/godot-gdunit-labs/gdUnit4).

## 2026-12-20: HD-2D in Godot
- Godot 4.7.1 built-ins cover it: Sprite3D billboards in a 3D scene, WorldEnvironment glow, camera depth of field, SSAO. Licence MIT (engine). No add-on needed, so no new dependency.
- Risks from forum reports: pixel jitter on moving sprites (https://forum.godotengine.org/t/145750), sprites and far depth of field (https://forum.godotengine.org/t/78070). Test both in Q2.

## 2026-12-20: gamedev-claude-plugins
- sponticelli/gamedev-claude-plugins v1.2.0, commit fa5e0422ce4f5482863cce1268ceccf69d81f8e8, MIT. Plain markdown agents and commands, no code, no tool grants in frontmatter; scanned for URLs and shell commands before vendoring (none that act).
- Risk: prompt files can drift from our pillars or over-produce documents; mitigated by the routing table and the 4-consult cap. Decision: vendor 16 of 24 plugins.

| 2026-12-20 | Caves of Qud deep dive (wiki.cavesofqud.com gameplay and modding pages, developer interviews) | Qud 1.0 | research only, no dependency | none | Basis for the Qud bones design; docs/research/caves-of-qud-deep-dive.md |
