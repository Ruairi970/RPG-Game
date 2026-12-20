# Milestones

M1-M4 built a side-view Darkest Dungeon-style game (PRs 1-4). On 2026-12-20 Ruairi pivoted twice:
growth follows his progression brief (docs/design/progression.md), and gameplay becomes Caves of Qud
and Cataclysm style in isometric 2.5D with an HD-2D feel, still in Godot. The world stays Earth, with a
hub you claim and grow, like Elijah's start in Path of Dragons. The old milestones are history; the
cycle below replaces them. Every milestone still stops for Ruairi before the next one starts.

| Milestone | Goal | Gate |
| --- | --- | --- |
| P0 Growth rules | Attributes, aspects, archetypes, deed journal, classes earned at the level 5 gate (view-independent) | Done: test/rules/progression_test.gd |
| Q1 Grid rules core | Tile grid with walls, water, rubble and height; line of sight; paths; a speed timeline; enemies that show their next action; body-part attacks, throwing and the archetype actions using the attributes and energy | A hand-built site plays end to end in headless tests; the same trace replays identically; every shown attack is exactly what happens |
| Q2 Isometric graybox | Godot 3D scene with an angled camera, block tiles, placeholder pixel billboards, light, depth of field and bloom; click to move and act; hover explains every tile, enemy and action | Ruairi plays one fight and says whether it reads clearly; screenshots in docs/evidence/q2 |
| Q3 The hub | Wake alone, find a place of power, claim it; build on its tiles; its power density feeds cultivation; survivors arrive; incursions to defend; outings to sites and back; 100 XP per resolved site | Two different hub layouts change the next outing; nothing pays twice on reload |
| Q4 Qud and Cataclysm depth | Equipment by body part, salvage and crafting, terrain interactions (fire, water, current), mutations and bloodlines on the grid, skills by use, the class gate and My Path screens | Two survivors with the same start reach different classes through play; three builds clear a site three ways |
| Q5 Later decisions | Cultivation ranks and Core, feats, affinities, specialisation at 9, evolution at 12, a finale with several ways through | An evolved action is used before the credits on a martial, a support and a crafting route |
| Q6 Look, sound and first hour | Art direction applied (HD-2D feel, less cartoony), audio, onboarding that teaches in play, accessibility, save export, outside playtests | A newcomer finishes the first hour without help |
