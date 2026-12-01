# HD art round 7: Town life, birds, falling leaves, smoke

Merchant's Mile just had a full HD redraw (HD runs 1 to 4: `art/hd/`, 24 px per 16 px world tile,
48-colour palette in `art/hd/PALETTE.md`). Now we're adding the small things that make it feel
premium and alive: randomised ground details, town life, ambient creatures. Four Codex runs work in
parallel; you are run 7 and own only the files listed below. The engine code that uses these files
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
1. Scratch scripts in `art/hd/_work/run7/` (Python + Pillow), finished by hand-placed clusters.
2. Review every asset at 4x and composited on the ground or building it belongs to; iterate.
3. `art/hd/_work/run7/verify.py` checks every file: exact size, RGBA, palette, transparency rules,
   frame counts. Run until it passes.
4. `art/hd/contact_sheet_run7.png`: everything you made, labelled, at 3x, composited in context.
5. Append a section "HD run 7" to `art/hd/ART_LOG.md` (append only; other runs append too).

## Rules
- Write only your files, `art/hd/_work/run7/`, your contact sheet and your ART_LOG section.
  Don't touch other files, code, data or docs. Don't stop early: deliver every file.

## Night windows: `art/hd/sprites/<id>_night.png`
For each building, the **same size as its HD sprite** (`art/hd/sprites/<id>.png`), transparent
everywhere except the **window panes** (and any open doorway, lantern glass or hearth glow that should
light up at night). Paint those pixels as warm lamplight: Saffron/Amber core, Wheat/Chaff edges, a
mullion bar left dark. The engine fades this overlay in at dusk, unaffected by the night tint, so
windows glow. Not every window should be lit: leave one or two dark per building so it looks lived in.
Buildings: house, house_b, house_c, inn, tavern, smithy, stable, trading_house, workshop_hall,
toll_booth, forge, brewery, smokehouse, apothecary, loom.

## Anchors: `art/hd/anchors.json`
For the engine: where smoke comes out. Pixel coordinates in the HD sprite, origin top-left:
```json
{"house": {"chimneys": [[x, y]]}, "smithy": {"chimneys": [[x, y]]}, ...}
```
`[x, y]` is the centre of the chimney top opening. Include every building and workshop above that
has a chimney or smoke outlet (smithy and forge: the forge chimney; smokehouse: the roof vent).

## Colour swaps: `art/hd/swaps.json`
The engine randomises townsfolk clothes and building roofs per instance by swapping colour ramps.
For each sprite list the palette hex colours (exactly as used in the PNG, darkest to lightest) of
each swappable part, and two or three alternative ramps of the same length from the 48-colour
palette that would look right:
```json
{"villager_a": {"dress": {"from": ["#..", "#..", "#.."], "to": [["#..", "#..", "#.."], [...]]},
                "scarf": {...}},
 "house": {"roof": {"from": [...], "to": [[...], [...]]}}}
```
Cover villager_a, villager_b, villager_c (and their walk sheets use the same colours), house,
house_b, house_c, inn, tavern. A swap must change only that part: check no other part of the
sprite uses the same colours (if it does, say so in ART_LOG and pick a ramp that's unique, or
nudge the art so the part has its own colours). Roof alternatives: red clay, slate blue-grey,
weathered brown shingle, mossy green-grey.

## Ambient creatures and particles (sprites, transparent)
| File | Size | Layout |
|---|---|---|
| `art/hd/sprites/bird_sparrow.png` | 36x27 | 4 columns x 3 rows of 9x9 frames. Row 0 idle/peck (stand, peck down, peck, look), row 1 hop (4), row 2 flying (4 wingbeat frames). Facing **right** (the engine flips). Small brown sparrow |
| `art/hd/sprites/bird_crow.png` | 48x36 | 4x3 frames of 12x12, same rows. Black crow with a blue-black sheen |
| `art/hd/sprites/bird_gull.png` | 48x36 | 4x3 frames of 12x12, same rows. White-grey gull with a yellow beak (coasts) |
| `art/hd/sprites/leaf_fall.png` | 24x24 | 4 columns (tumble frames: flat, tilted, edge-on, tilted back) x 4 rows (green, yellow, orange, brown) of 6x6 leaves |
| `art/hd/sprites/smoke_puff.png` | 72x12 | 6 frames of 12x12: a small puff growing and loosening, pale grey Chalk/Pewter with a darker underside. Opaque pixels; the engine fades it |
| `art/hd/sprites/butterfly.png` | 24x12 | 4 columns (wings open, half, closed, half) x 2 rows (white, orange) of 6x6 frames |
