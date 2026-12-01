# HD art round 6: Ground decals II, bridge rails, water glints

Merchant's Mile just had a full HD redraw (HD runs 1 to 4: `art/hd/`, 24 px per 16 px world tile,
48-colour palette in `art/hd/PALETTE.md`). Now we're adding the small things that make it feel
premium and alive: randomised ground details, town life, ambient creatures. Four Codex runs work in
parallel; you are run 6 and own only the files listed below. The engine code that uses these files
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
1. Scratch scripts in `art/hd/_work/run6/` (Python + Pillow), finished by hand-placed clusters.
2. Review every asset at 4x and composited on the ground or building it belongs to; iterate.
3. `art/hd/_work/run6/verify.py` checks every file: exact size, RGBA, palette, transparency rules,
   frame counts. Run until it passes.
4. `art/hd/contact_sheet_run6.png`: everything you made, labelled, at 3x, composited in context.
5. Append a section "HD run 6" to `art/hd/ART_LOG.md` (append only; other runs append too).

## Rules
- Write only your files, `art/hd/_work/run6/`, your contact sheet and your ART_LOG section.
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
| `decal_shells` | sand | Two or three seashells and a pebble |
| `decal_driftwood` | sand | A bleached bit of driftwood or a rope end |
| `decal_seaweed` | sand | A strand of dark green-brown seaweed |
| `decal_bones` | desert_sand | Bleached bones: a rib pair, a small skull, a jawbone, a horn |
| `decal_desert_scrub` | desert_sand | A low dry scrub tuft |
| `decal_cracked_earth` | desert_sand | Sun-cracked clay polygons |
| `decal_swamp_puddle` | swamp | A stagnant puddle with green scum and a bubble |
| `decal_reed_stubs` | swamp | Broken reed stubs and a cattail |
| `decal_rotting_log` | swamp, forest_floor | A small mossy rotting log or stump stub (this one may have a small soft shadow in Ink at alpha 60-90) |
| `decal_lily_pads` | water, bog_water | Two to four lily pads, one with a pale flower (drawn over water: no shadow) |
| `decal_bog_bubbles` | bog_water | Rising bubbles and a scum ring |
| `decal_water_weed` | water | A dark patch of waterweed under the surface (use the water ramps, darker) |
| `decal_rock_crack` | mountain | A deep crack with a lichen spot |

## Bridge rails: object tiles, `art/hd/tiles/<id>.png`, 96x24 (four 24x24 variants)
Bridges are 1-3 tiles wide wooden decks (`art/hd/tiles/bridge.png`: planks running left to right,
so the bridge runs north-south; the engine rotates it 90 degrees for east-west bridges). The engine
puts a rail on every bridge tile edge that faces water. Transparent except the rail.
| File | What |
|---|---|
| `bridge_rail_w` | North-south bridge, rail along the **left** edge of the cell: a top rail and a lower rail on posts, posts at the top and bottom of the cell (so cells join into a continuous railing). Seen in 3/4 view from the south: the rail is a thin vertical run with post tops |
| `bridge_rail_e` | The same on the **right** edge |
| `bridge_rail_n` | East-west bridge, rail along the **top** (far) edge: you see the rail's front face from above, posts at the left and right of the cell, joining edge to edge |
| `bridge_rail_s` | East-west bridge, rail along the **bottom** (near) edge: front face of the rail, taller-looking, posts at left and right, joining edge to edge |
Variants differ in wear (a split rail, a rope lashing, a missing rail slat, moss on a post), never in
where the rail and post tops sit (they must join with neighbours).

## Water glints: `art/hd/sprites/water_glint.png`
Sunlight glints and little wave crests the engine scatters over open water and animates. A
**horizontal strip of 6 frames, each 12x6** (72x6 total): frame 0 nothing yet (1-2 faint pixels),
frames 1-3 a glint/crest brightening and widening (pale Linen/Chalk/Verdigris pixels), frames 4-5
fading out. Transparent background. Small and crisp: 2-6 lit pixels at peak.
