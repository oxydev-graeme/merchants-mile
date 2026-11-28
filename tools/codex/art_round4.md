Round 4 of the pixel art for this game. Rounds 1 to 3 (see art/ART_LOG.md) are live in the
Godot game and look great. Two screenshots are attached: a player-built camp at night (campfire,
tent, chest, two palisade segments on the left, two stone wall segments on the right, all still
flat placeholder blocks), and the new Build menu.

The game now has base building: the player places structures one per 16x16 tile out in the
wilds. docs/ART_SPEC.md has been updated. Please re-read it, then add, keeping your palette and
style (transparent background, bottom-centre anchored, true resolution, 3/4 view like the
town buildings):

1. art/sprites/campfire.png 14x12: ring of stones, crossed logs, bright flame. The game adds a
   warm light on top, so don't paint a big glow halo.
2. art/sprites/campfire_out.png 14x12: the same ring, burnt logs and grey ash, no flame.
3. art/sprites/tent.png 22x18: small canvas A-frame travel tent, opening facing the camera.
4. art/sprites/chest.png 14x12: iron-banded wooden storage chest, lid closed.
5. art/sprites/palisade.png 16x20 and art/sprites/stone_wall.png 16x18: wall segments. Each is
   drawn once per tile, so copies placed side by side must join seamlessly into a continuous
   wall, and copies stacked vertically (the sprite is taller than the tile, so it overlaps the
   tile above by 4 or 2 px) must read as a wall running away from the camera. Use the full
   16px width.
6. Update your verify script for these, regenerate art/contact_sheet.png (show a 3x2 block of
   each wall type so the joins are visible) and append a "Round 4" section to art/ART_LOG.md.

Same rules as before: only write inside art/ (scripts in art/_work/), true-resolution pixel
art, one palette, verify dimensions, look at your contact sheet and fix what reads badly.
Reply with a short summary.
