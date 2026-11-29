Round 7 of the pixel art for this game. Rounds 1 to 6 (see art/ART_LOG.md) are live in the
Godot game. The game is getting bigger towns with streets, villagers walking about, a tavern,
travelling pedlars, clumped forests with big trees, boulder fields that can be mined with a
pickaxe, and crags on the mountains. The attached screenshot shows a town as it is today (small,
one square).

docs/ART_SPEC.md has new "round 7" sections; please re-read the whole spec, then, keeping your
palette and style, draw:

1. Big props as variant strips (art/sprites/): tree_large (3 x 32x40 = 96x40), pine (3 x 24x40 =
   72x40), boulder (3 x 32x22 = 96x22), crag (2 x 40x48 = 80x48). Bottom-centre anchored per
   variant; the variants must differ in silhouette. Trees grow in clumps with canopies
   overlapping, so the canopy edge should look good against another tree's canopy.
2. Town sprites: tavern (56x44), house_b (32x32), house_c (40x40), barrel (10x12), crates (16x14),
   bench (18x10), planter (16x10), haybale (14x10). Match the scale of the existing house, inn
   and market stall.
3. People: villager_a, villager_b, villager_c, pedlar: static 12x16 plus a 3x4 walk sheet
   (36x64; columns left foot / standing / right foot; rows facing down, left, right, up), same
   proportions as the player sprite so they stand at the same scale.
4. Tiles: street (64x16 ground, seamless, four variants) and a redrawn rock object tile (64x16,
   four clearly different variants: small stone, pebble cluster, medium rock, split rock;
   transparent background).
5. Pickaxe: art/icons/pickaxe.png (16x16) and art/items/pickaxe.png (32x32), matching the other
   icons and item sprites.
6. Update your verify script for the new files and strip sizes, regenerate
   art/contact_sheet.png and append a "Round 7" section to art/ART_LOG.md.

Same rules as before: only write inside art/ (scripts in art/_work/), true-resolution pixel
art, one palette, verify dimensions, look at your contact sheet and fix what reads badly.
Reply with a short summary.
