# HD art round 5: Ground decals I: roads, streets, grass, forest, hills

Merchant's Mile just had a full HD redraw (HD runs 1 to 4: `art/hd/`, 24 px per 16 px world tile,
48-colour palette in `art/hd/PALETTE.md`). Now we're adding the small things that make it feel
premium and alive: randomised ground details, town life, ambient creatures. Four Codex runs work in
parallel; you are run 5 and own only the files listed below. The engine code that uses these files
is being written at the same time from the contract in this brief, so follow names, sizes and
layouts exactly.

## Read first
- `docs/ART_SPEC.md` (sections "HD art" and "Style") and `art/hd/ART_LOG.md` (how runs 1-4 worked).
- The HD art itself in `art/hd/` (tiles, sprites, contact sheets `art/hd/contact_sheet_run1-4.png`):
  your work must sit in the same world, same light, same palette, same outline and shading rules.
- Attached screenshots show the game now.

## Style (shared)
- Top-down 3/4 view, light from the top-left, daylight colours (the engine does night).
- Palette: only the 48 colours in `art/hd/PALETTE.md`. Fully transparent or fully opaque pixels,
  except where a section below says otherwise.
- Hand-pixelled: clusters, not noise. 3-5 step hue-shifted ramps, selective outlines. Readable at
  game scale (one HD pixel is 2-3 screen pixels).
- Sizes: every width and height a multiple of 3 (the engine divides by 1.5). Use the sizes given.

## Process
1. Scratch scripts in `art/hd/_work/run5/` (Python + Pillow), finished by hand-placed clusters.
2. Review every asset at 4x and composited on the ground or building it belongs to; iterate.
3. `art/hd/_work/run5/verify.py` checks every file: exact size, RGBA, palette, transparency rules,
   frame counts. Run until it passes.
4. `art/hd/contact_sheet_run5.png`: everything you made, labelled, at 3x, composited in context.
5. Append a section "HD run 5" to `art/hd/ART_LOG.md` (append only; other runs append too).

## Rules
- Write only your files, `art/hd/_work/run5/`, your contact sheet and your ART_LOG section.
  Don't touch other files, code, data or docs. Don't stop early: deliver every file.

## Ground decals (randomness)
The engine scatters decals at random (seeded, so the same world always looks the same) on ground
tiles whose neighbours are all the same ground, between the ground and the objects. They break up
repetition: a crack here, a puddle there. Each decal file is `art/hd/tiles/decal_<name>.png`,
**96x24: four 24x24 variants side by side**, transparent background, one small detail per variant
(not a full-tile pattern). Rules:
- Each variant must look different (shape, size, position within the cell); keep each detail
  inside the cell with a 2 px margin so it never touches a cell edge (no seams).
- Subtle: they sit on the ground and are walked over, so contrast is gentle and the shapes read as
  part of the ground, not stickers. Use the ground's own ramps (look at the tile it belongs to) plus
  darker or lighter steps. No drop shadows except where an object has height (a mushroom, a bone).
- Draw at most about 30% of the cell's pixels; most of each variant is transparent.

| File | Ground | What |
|---|---|---|
| `decal_road_crack` | road | Dry cracks in packed earth: branching hairline cracks, one with a small sunken chip |
| `decal_road_puddle` | road | A shallow puddle in a dip: dark water with a sky-blue glint along the top-left edge, a muddy rim. Two variants small, two larger |
| `decal_hoofprints` | road | A few horseshoe/ox prints and a boot print pressed into the dirt |
| `decal_road_pebbles` | road | A scatter of 3-6 small pebbles and grit |
| `decal_ruts_h` | road | Two parallel cart-wheel ruts running **left to right**, crossing the full cell width edge to edge (the one exception to the margin rule: they must join seamlessly with the next cell's ruts at the same height; keep the ruts at the same rows in every variant, vary the texture inside them) |
| `decal_ruts_v` | road | The same, running **top to bottom** (ruts at the same columns in every variant, joining edge to edge) |
| `decal_cobble_crack` | street, town_floor | A cracked cobble, a split stone, a chipped corner |
| `decal_cobble_moss` | street, town_floor | Moss and a weed or two growing in the gaps between cobbles |
| `decal_cobble_stain` | street, town_floor | A dark stain (spilled ale, oil, a wet patch) or a scatter of straw |
| `decal_cobble_missing` | street, town_floor | One or two cobbles missing, earth showing in the hole |
| `decal_clover` | grass | A clover patch with a white clover flower or two |
| `decal_molehill` | grass | A small mound of fresh dark earth |
| `decal_grass_pebbles` | grass | A few stones half hidden in the grass |
| `decal_daisy_specks` | grass | A few tiny daisies or buttercups, 1-3 px flowers |
| `decal_fairy_ring` | grass, forest_floor | A small ring or arc of tiny pale mushrooms |
| `decal_fallen_leaves` | forest_floor | A drift of fallen leaves in browns, ambers and a few greens |
| `decal_twigs` | forest_floor | Fallen twigs and a small branch |
| `decal_toadstools` | forest_floor | Two or three small toadstools (one red-capped with white spots), tiny shadow |
| `decal_pinecones` | forest_floor | A few pine cones and needles |
| `decal_scree` | hills, mountain | A spill of small angular stones |
| `decal_dry_crack` | hills | A crack in dry ground with a tuft of dead grass |
