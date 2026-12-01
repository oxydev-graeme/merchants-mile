# HD art round 3: Town

Merchant's Mile is getting a major graphics update: every piece of world art is being redrawn at
**1.5x the pixel density** (24 px per 16 px world tile instead of 16). Four Codex runs are doing
this in parallel; you are run 3 of 4 and own only the files listed in "Your files" below. The
engine side is already done: a PNG at `art/hd/<path>` replaces `art/<path>` with no code change,
drawn at exactly the same size in the world, so the extra pixels become extra detail. It must
**not** look like the old art scaled up. Redraw each asset from scratch at the new resolution.

The owner wants the game to look **premium**. Pay close attention to detail: careful shading,
material texture, small storytelling details, clean silhouettes, readable at game scale.

## Read first
- `docs/ART_SPEC.md`: what every asset is and its gameplay rules (seamless tiles, transparent
  object tiles, bottom-centre anchors, walls that join, prop variants differing in silhouette...).
  Those rules all still apply; only sizes, palette and frame counts change (below).
- `art/<path>` (the current 16 px art): the reference for each asset's identity, colours and
  layout. Keep what people know (the blue-hooded merchant, the red-roofed cottage, the inn's
  sign...), but add the detail the old resolution couldn't hold.
- `art/ART_LOG.md`: how earlier rounds were made (Python/Pillow, hand-placed pixels).
- The attached screenshots show the game today at its normal zoom (each art pixel is 3 screen
  pixels at 1080p; at HD density each HD pixel will be 2 screen pixels at 720p and 3 at 1080p).

## Style (all four runs share this so the set stays coherent)
- Top-down 3/4 view, light from the **top-left**, daylight (the engine does night and lights).
- Palette: **`art/hd/PALETTE.md` / `art/hd/palette.png`, 48 colours** (the original 32 plus 16
  in-between ramp steps). Every opaque pixel must be one of them. Transparency is fully clear or
  fully opaque, except soft ground shadows (see below).
- Shading: 3 to 5 step ramps per material, hue-shifted (shadows cooler/purpler, highlights
  warmer), not just darker/lighter of one hue. Selective outlines (sel-out): a dark outline that
  takes the colour of the material it borders, darkest at the bottom and right, broken or lighter
  on lit top-left edges. No pillow shading, no banding, no orphan single pixels of noise, no
  anti-aliasing to transparent, sparing ordered dither only for large soft areas.
- Detail budget: wood grain and plank ends, roof tiles or shingles in staggered rows, mortar and
  individual stones, cloth folds, rope and buckles, rivets on iron, moss in crevices, chipped
  edges, a bird on a roof ridge, a cat by a door, laundry, flower boxes: small, specific,
  believable. Detail must stay readable at game scale: group it, don't scatter it.
- Ground contact: sprites that stand on the ground get a small soft shadow under them, drawn in
  `#262532` (Ink) at alpha 60-90 (the only semi-transparent pixels allowed), flattened ellipse,
  offset slightly right (light is top-left).
- Size rule: every width and height is a multiple of 3 (the engine divides by 1.5). Use exactly
  the sizes in the table.

## Walk cycles
Sheets are N columns x 4 rows (rows top to bottom: facing **down, left, right, up**), each frame
the same size as the static sprite. The engine reads N from sheet width / static width and plays
the columns as one loop (column 0 also serves as the standing pose, so it must read as standing
still on its own). Footsteps sound on column 0 and column N/2.
- **8 frames (people, ghoul)**: contact (right foot forward), down, passing, up, contact (left
  foot forward), down, passing, up. Arms counter-swing to the legs; the body dips 1 px on "down"
  and rises 1 px on "up"; hair, hood, cloak hems, packs and hanging pots lag one frame behind
  (secondary motion). Left and right rows are true profiles, not one mirrored blindly (the
  player's held hand and pack straps differ); down and up show the correct side of the body.
  The player's right hand (screen-left facing down) stays clear: a torch is drawn there separately.
- **6 frames (four-legged animals, creatures)**: a proper quadruped walk (diagonal leg pairs),
  head bob, tail and ears with follow-through; the bog lurker heaves and drips, the scorpion
  scuttles with its tail swaying.
- **4 frames (hand cart)**: wheel spokes turn a quarter step per frame, a 1 px bounce on the load.
- The static sprite is the standing pose (the same drawing as column 0, row 0).

## Process
1. Write scratch scripts in `art/hd/_work/run3/` (Python + Pillow; you may build small helper
   libraries for ramps, outlines and shapes, but finish by hand-placing pixel clusters: the
   result must look hand-pixelled, not procedural).
2. For each asset, draw, then render a 4x preview and look at it critically: silhouette,
   readability at 1x, value contrast against its usual ground (grass, cobbles, sand, forest floor),
   consistency with the reference identity. Iterate at least once per asset. Fix anything that
   reads as noise.
3. Tiles: check seams by tiling each variant 3x3 and mixing variants; ground must show no grid.
4. Animations: export a preview GIF or a strip per row and check the loop for pops and sliding.
5. Write `art/hd/_work/run3/verify.py` that checks every file in your table: exact size,
   RGBA, palette membership, transparency rules (tiles opaque except object tiles; shadows only in
   Ink), multiple-of-3 sizes, frame counts. Run it until it passes.
6. Make `art/hd/contact_sheet_run3.png`: every asset you made, labelled, at 3x, each beside its
   old 16 px version at 4.5x (same display size) so the improvement shows. Walk sheets shown whole.
7. Append a section "HD run 3" to `art/hd/ART_LOG.md` (create it if missing; other runs append
   too, so append, never rewrite): method, what you're proud of, anything not done.

## Rules
- Write only your files in the table, plus `art/hd/_work/run3/`, your contact sheet and your
  ART_LOG section. Do not touch `art/` outside `art/hd/`, code, data or docs. Other runs are
  writing other files in `art/hd/` at the same time; leave them alone.
- Don't stop early: every file in your table must be delivered. If you run short of budget,
  deliver simpler versions of the remaining files rather than none.

## Your brief: town
Timber-framed medieval frontier town, one consistent architecture: plastered panels between dark
beams, stone footings, roofs in staggered tiles or slate with ridge caps, chimneys with a wisp of
smoke, windows with mullions and a glint of sky, doors with planks, hinges and a step. Each
building gets at least two small storytelling details (flower box, hanging lantern, a cat, a
broom, barrels, a sign bracket, ivy, a bird on the ridge). Door faces the camera, bottom-centre
anchored, the footprint stays where the old one was (same world size).
- `house` (red tile roof), `house_b` (stone cottage, slate roof), `house_c` (narrow two-storey
  townhouse, tall gable), `inn` (two-storey, hanging sign), `tavern` (hanging tankard sign,
  bench by the door), `smithy` (open forge front with a glowing hearth, anvil, quench barrel),
  `stable` (barn doors, hay in the loft hatch, horseshoe, trough), `trading_house` (coin/scales
  sign, strongbox, shutters), `workshop_hall` (open shed, workbench, planks, sawhorse).
- `market_stall` (striped awning with scalloped edge, produce crates you can tell apart: apples,
  cabbages, bread), `notice_board` (pinned papers with tiny text lines, a wanted poster),
  `well` (stone, little roof, rope and bucket), `lamp_post` (iron, ornate lantern),
  `toll_booth` (new: a small keeper's hut beside a bridge: plank walls, a shuttered window with a
  counter, a coin box, a striped barrier pole leaning on it; 24x30), and clutter: `barrel`,
  `crates`, `bench`, `planter`, `haybale`.

## Your files
| File (under art/hd/) | Size (px) | Layout |
|---|---|---|
| `sprites/house.png` | 48x48 | static |
| `sprites/house_b.png` | 48x48 | static |
| `sprites/house_c.png` | 60x60 | static |
| `sprites/inn.png` | 72x60 | static |
| `sprites/tavern.png` | 84x66 | static |
| `sprites/smithy.png` | 60x60 | static |
| `sprites/stable.png` | 60x60 | static |
| `sprites/trading_house.png` | 48x48 | static |
| `sprites/workshop_hall.png` | 48x48 | static |
| `sprites/market_stall.png` | 48x36 | static |
| `sprites/notice_board.png` | 24x30 | static |
| `sprites/well.png` | 24x24 | static |
| `sprites/lamp_post.png` | 9x27 | static |
| `sprites/toll_booth.png` | 24x30 | static |
| `sprites/barrel.png` | 15x18 | static |
| `sprites/crates.png` | 24x21 | static |
| `sprites/bench.png` | 27x15 | static |
| `sprites/planter.png` | 24x15 | static |
| `sprites/haybale.png` | 21x15 | static |
