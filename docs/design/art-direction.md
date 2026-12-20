# Art direction (first notes)

Ruairi, 2026-12-20: isometric 2.5D, similar in feel to Octopath Traveler, but less cartoony.
- Pixel-art characters and props as Sprite3D billboards in a lit 3D world of chunky tiles.
- Fixed angled camera (isometric framing), tilt-shift depth of field, warm point lights, bloom, soft
  shadows. Godot 4 has these built in (WorldEnvironment glow, camera attributes DOF, SSAO); no add-on.
- Less cartoony: grounded proportions (about 1:6 heads rather than chibi), muted modern-Earth palette,
  System light as the saturated accent.
- Readability first (pillar 5): silhouettes, outlines on interactive things, a tile highlight for every
  shown enemy action.
- Known Godot pitfalls to test in Q2: pixel jitter on moving sprites, sprites and far depth of field.
