# Art spec (contract between the game and whoever makes the art)

The woodland set in `art/hd/woodland/` takes precedence for oak and pine props, saplings, tall grass, grass, forest floor, hills and the scythe pickup. Keep all nine frames of each large tree in one horizontal strip. Each 16 world units spans 24 art pixels. The title layers, shadows and animal sheets are direct dependencies. See `art/hd/ART_LOG.md` for regeneration.

The game runs fully greyboxed (coloured squares). Any PNG placed at the paths below is picked up
automatically on the next run: **no code or data edits needed**. Missing files fall back to the
placeholder, so art can arrive one file at a time.

New art is drawn by Claude with Pillow scripts; see `docs/ART_PIPELINE.md`. Codex drew runs 1 to 10.
HD runs are logged in `art/hd/ART_LOG.md`.

## HD art (v0.11): `art/hd/`
World art is being redrawn at **1.5x density**: 24 px per 16 px tile. A PNG at `art/hd/<path>`
wins over `art/<path>` (tiles, sprites, walk sheets, props; not icons, Pack items or the title).
The engine draws it at the same world size, so layouts, colliders and gameplay are unchanged:
sprites through `HdTexture` (reports its size in world px), tiles through a TileSet built at
24 px on layers scaled by 2/3. Old 16 px tiles still mix in (scaled up) until replaced.
- Every HD size is the world size (rounded up to even) x 1.5, so always a multiple of 3. Tiles are
  96x24 strips; the player is 18x24; a 32x32 house is 48x48.
- Palette: `art/hd/PALETTE.md` (48 colours: the 32 below plus 16 in-between ramp steps).
- Walk sheets: people 8 columns, four-legged animals and creatures 6, the hand cart 4 (the engine
  reads the count from sheet width / static width and loops them; see the briefs).
- Config `art.density` (1.5). At default zoom an HD pixel is 2 screen px at 720p, 3 at 1080p.
- Terrain edges: the engine shades where one ground spills over another (config `blend.edge`, or a
  tile's own `"edge"`): a rim just inside the border and a soft shadow just outside it. The road
  has a darker worn verge; sand a wet rim and a foam line. Don't draw edges into tiles.
- Briefs: `tools/codex/hd_round1.md` to `hd_round4.md` (terrain, people and creatures, town,
  wilds/camp/transport). Contact sheets: `art/hd/contact_sheet_run*.png`.

## Copper Finch (HD run 11)
Used by the opening (`src/entities/finch_layer.gd`, the talk window and the journal).
- `art/hd/sprites/copper_finch.png` (18x24) and `copper_finch_walk.png` (144x96): the rival merchant.
  Plumed hat, gunmetal long coat, copper waistcoat, cane.
- `art/hd/sprites/stranded_cart.png` (42x27): a cart with a wheel off and sacks spilled.
- `art/items/debt_ledger.png` (32x32) and `art/icons/debt_ledger.png` (16x16): a bound account book.

## Detail and randomness (v0.11, HD runs 5-8)
All optional: each falls back to a greybox or simply doesn't show until its file exists.
- **Ground decals** `art/hd/tiles/decal_<name>.png` (96x24, 4 variants, transparent): tiles.json
  entries with `"layer": "decal"`; a ground tile's `"decals"` maps decal id to chance per cell. Placed
  at random but seeded by position (no save data), only where no neighbour's soft edge spills over
  the cell. Roads also get `decal_ruts_h` / `decal_ruts_v` in runs along their length
  (`world.rut_chance`). They draw on their own layer between the blends and the objects.
- **Bridge rails** `bridge_rail_w|e|n|s` (object tiles) on every deck edge facing water;
  `bridge_rail_we` / `_ns` are composed from two (tiles.json `"compose"`).
- **Water**: `art/hd/sprites/water_glint.png` (6 frames of 12x6) winks on open water; land meeting
  water (`"foam": true` tiles) gets a foam line instead of a shadow (`blend.foam`).
- **Night windows** `art/hd/sprites/<id>_night.png` (same size as the building): faded in at dusk,
  drawn unshaded so the night tint doesn't touch them; some go dark after 23:00.
- **Chimneys** `art/hd/anchors.json` (HD px from the sprite's top-left): smoke puffs
  (`smoke_puff.png`, 6 frames of 12x12) drift with the wind. Towns and workshops.
- **Colour swaps** `art/hd/swaps.json`: per sprite, parts with `from` ramps and `to` alternatives;
  each house gets a random roof and each villager random clothes (shader `palette_swap`), stable per
  instance.
- **Ambient life** (`AmbientLife`): birds (`bird_sparrow|crow|gull.png`, 4x3 frames: idle/peck, hop,
  fly; facing right) that take off when you come close, falling leaves in woods (`leaf_fall.png`),
  butterflies (`butterfly.png`), fireflies on dry nights, cloud shadows (shader). Tuning: `ambient`.
- **Wind** (`Wind`, config `wind`): one gusting breeze drives tree and grass sway (props.json and
  tiles.json `"sway"`), smoke, leaves and cloud drift.
- **Props** get a slight random shade each (`props_tint_jitter`).
- **Pickups** `art/hd/pickups/<good>.png` (18x18): goods lying on the ground.
- **Particles** (`FxLayer`): chips when chopping and mining, dust on dirt and sand, ripples in
  water, leaves kicked up in woods. Rain is drawn on the HD pixel grid.

## Style
- Top-down 3/4 view (like classic 16-bit RPGs: you see the top and the front face of objects).
- Crisp pixel art: hard pixel edges, **no anti-aliasing, no blur, no gradients beyond dithering**.
- One shared limited palette (about 32 colours) used by every asset. Record it in `art/PALETTE.md`
  (hex list) and `art/palette.png` (1px per colour).
- Mood: grounded medieval frontier, slightly muted. Night is handled by the engine (it darkens
  everything and adds lights), so draw everything in **daylight**.
- Light comes from the top-left.

## Technical rules
- PNG, RGBA. Sprites: transparent background. Tiles: fully opaque.
- Exact pixel sizes as listed. No scaling up (the engine zooms 3x with nearest-neighbour).
- Sprites are anchored **bottom-centre** (the feet / base sit on the bottom row).

## Tiles: `art/tiles/<tile_id>.png`
Size **64x16**: four 16x16 variants side by side (the engine picks one per cell so ground
doesn't look repetitive). A single 16x16 is also accepted.

There are two layers:
- **Ground tiles** are fully opaque and must **tile seamlessly** with themselves and the other variants.
  Don't draw edge or corner transition tiles: the engine cuts soft biome edges out of the ground
  textures themselves (`TerrainBlend`), so a new ground tile blends with every other one for free.
- **Object tiles** (`tall_grass`, `flowers`, `tree`, `rock`, `cactus`) are drawn **on top of
  whatever ground is there** (a tree can stand on grass, forest floor or swamp). They must have a
  **transparent background**: draw only the object, plus at most a small soft shadow in a dark
  palette colour. They don't need to tile.

| tile_id | Description | Ground under it |
|---|---|---|
| deep_water | Dark open sea, subtle wave marks | - |
| water | Lighter shallow water | - |
| sand | Beach sand | - |
| grass | Short grass | - |
| tall_grass | OBJECT: a few tufts of taller grass, transparent background | any |
| flowers | OBJECT: a few small flowers, transparent background | any |
| forest_floor | Darker grass, leaf litter, moss | - |
| tree | OBJECT: one tree in 3/4 view (canopy fills most of the tile, trunk at the bottom), transparent background | any |
| hills | Dry rough grass and dirt | - |
| rock | OBJECT: boulder, transparent background | any |
| mountain | Impassable rocky cliff/peak texture | - |
| desert_sand | Warm desert sand, ripples | - |
| cactus | OBJECT: one cactus, transparent background | any |
| swamp | Muddy, mossy ground | - |
| bog_water | Murky green water | - |
| road | Packed dirt road (no edges; it is drawn tile by tile) | - |
| bridge | Wooden planks running horizontally | - |
| town_floor | Town square paving: small, light, warm-grey cobbles, low contrast. It is walked on, so it must read as flat **floor**, not as a wall (avoid big bricks with dark mortar) | - |

## Sprites: `art/sprites/<id>.png`
Static image at the listed size, transparent background, bottom-centre anchored.

| id | Size | Description |
|---|---|---|
| player | 12x16 | Travelling merchant: hooded cloak, backpack, facing down (towards camera) |
| market_stall | 32x24 | Market stall with striped awning and crates |
| house | 32x32 | Timber-framed house with a roof, door facing the camera |
| inn | 48x40 | Larger two-storey inn with a hanging sign, door facing the camera |
| lamp_post | 6x18 | Iron lamp post with a lantern on top |
| notice_board | 16x20 | Wooden notice board on two posts with pinned papers |
| well | 16x16 | Stone well with a little roof and bucket |
| wolf | 14x10 | Grey wolf, side-ish view |
| ghoul | 12x16 | Gaunt pale-green undead, hunched |
| night_hound | 14x9 | Lean black-purple hound, glowing eyes |
| bog_lurker | 16x14 | Swamp creature, mossy and bulky |
| sand_scorpion | 12x9 | Orange-brown scorpion |
| pack_mule | 14x12 | Brown mule with saddlebags/packs strapped on, no rider |
| camel | 16x16 | One-humped camel with bundles tied on, no rider |
| hand_cart | 14x10 | Small two-wheeled wooden cart piled with sacks, handles forward, no one pulling it |
| ox_wagon | 22x16 | Ox pulling a four-wheeled covered wagon (canvas top) |
| campfire | 14x12 | Player-built: ring of stones around burning logs, bright flame (the game adds a light) |
| campfire_out | 14x12 | Same ring of stones, burnt-out logs and ash, no flame (shown when the fuel runs out) |
| tent | 22x18 | Player-built: small canvas A-frame travel tent, opening facing the camera |
| chest | 14x12 | Player-built: iron-banded wooden storage chest, lid closed |
| palisade | 16x20 | Player-built wall segment: sharpened upright stakes lashed together. Must join seamlessly with copies left, right, above and below (one per tile) |
| stone_wall | 16x18 | Player-built wall segment: dry-stone wall, stacked grey stones. Same seamless-joining rule as palisade |
| torch_held | 15x12 | The torch the player holds: a strip of **3 frames, 5x12 each** (flame flicker). A short wooden stick (bottom ~6 px) with a small bright flame on top. Bottom-centre anchored; the engine places it in the player's hand and adds the light, so no glow halo |

Pack animals and carts follow behind the player (they're shown in the Stable tab at 3x too).

## Walk cycles (optional but wanted): `art/sprites/<id>_walk.png`
For `player`, each mob, and the four transports above. A sheet of **N columns x 4 rows** of frames, each frame the same size
as the static sprite above. The engine works out N from the sheet width.
- **3 columns** (mobs, transports): left foot, standing, right foot; played 1-0-1-2. The mob sheet is 3x the
  sprite width (the ox wagon sheet is 66x64). For carts, "steps" can be wheel turns and a slight bounce.
- **8 columns** (the player, 96x64): a full looping walk cycle, in order: contact (right foot forward),
  down, passing, up, contact (left foot forward), down, passing, up. **Column 0 doubles as the standing
  pose**, so it should read as standing when shown alone. Arms swing opposite to the legs; the body dips
  1 px on the "down" frames and rises on the "up" frames; the cloak trails a frame behind.
- Rows, top to bottom: facing **down, left, right, up**.
If present, the engine animates it; otherwise it uses the static sprite.
The player's right hand (screen-left when facing down) may hold a torch drawn separately (`torch_held`), so keep that
hand visible and not covered by the cloak.

## Item icons: `art/icons/<good_id>.png`
16x16, transparent background, used in the trade window.
grain, fish, ale, wool, cloth, timber, stone, iron_ore, tools, salt, spices, wine, pelts, medicine, parcel, torch.

## Item sprites: `art/items/<good_id>.png`
32x32, transparent background, shown in the inventory (Pack) window at 2x and in its detail
panel at 3x. One per good in `data/goods.json` (all 16 icon ids above, including `parcel` and
`torch`). Same subject as the 16x16 icon but with room for detail: material, wear, a highlight
from the top-left, a dark 1px outline so it reads on the dark slot. Fill most of the 32x32,
leaving a pixel or two of margin. Missing files fall back to the icon drawn at 2x.

## Deliverables checklist
- All files above at exact sizes (a script should verify dimensions).
- `art/contact_sheet.png`: every asset laid out with labels, scaled 4x, for review.
- `art/PALETTE.md` and `art/palette.png`.
- `art/ART_LOG.md`: method used, problems hit, anything not done.

## Big props (round 7): `art/sprites/<id>.png` as a variant strip
Things larger than a tile that stand in the world and are y-sorted with the player (you can walk
behind a tree's canopy). Each file is a **horizontal strip of N variants**, each variant the
listed size, transparent background, bottom-centre anchored: the base (trunk foot, boulder
bottom) sits on the bottom row, centred. The game picks a variant per prop and may nudge it a few
pixels, so variants must differ in silhouette, not just colour. A small soft shadow in a dark
palette colour under the base is fine. Only the base blocks movement (one or two tiles), so
canopies and overhangs can be wide.

| id | Variant size | Variants (strip size) | Description |
|---|---|---|---|
| tree_large | 32x40 | 3 (96x40) | Broadleaf oak/beech: full rounded canopy ~30 px wide, short visible trunk (~6 px wide) at the bottom centre. Grown in clumps, so canopies overlap neighbours |
| pine | 24x40 | 3 (72x40) | Tall conifer, layered dark-green tiers, narrow trunk foot |
| boulder | 32x22 | 3 (96x22) | Big grey boulder (two tiles wide at the base), moss or lichen on top, cracks. Mineable |
| crag | 40x48 | 2 (80x48) | Mountain rock spire / outcrop, lit face top-left, dark face right. Stands on the impassable mountain ground |

## Town additions (round 7): `art/sprites/<id>.png`
| id | Size | Description |
|---|---|---|
| tavern | 56x44 | Two-storey tavern, timber and plaster, hanging tankard sign, door facing camera, a bench by the door |
| house_b | 32x32 | Stone cottage, slate roof, door facing camera (variety next to `house`) |
| house_c | 40x40 | Narrow two-storey townhouse, tall gabled roof, door facing camera |
| barrel | 10x12 | Wooden barrel with iron hoops |
| crates | 16x14 | Two stacked wooden crates |
| bench | 18x10 | Wooden street bench, seen from the front |
| planter | 16x10 | Wooden planter box with flowers |
| haybale | 14x10 | Round-ish bound hay bale |
| villager_a | 12x16 | Townswoman: long dress, apron, headscarf |
| villager_b | 12x16 | Older townsman: tunic, cap, walking stick |
| villager_c | 12x16 | Labourer: rolled sleeves, sack over the shoulder |
| pedlar | 12x16 | Travelling pedlar: wide-brimmed hat, enormous framed backpack hung with pots and bundles |

Villagers and the pedlar also get `_walk` sheets (3 columns x 4 rows, 36x64), like the mobs.

## Tiles (round 7)
| tile_id | Description |
|---|---|
| street | GROUND: town street paving, small cobbles in loose rows, a touch darker and warmer than `town_floor` so streets read as paths leading off the square. Same low contrast (it's floor) |
| rock | OBJECT (redraw): four clearly different variants: a single small stone, a pebble cluster, a medium rock, a split rock. They now come in clumps around boulders |

## Item (round 7)
`pickaxe`: icon `art/icons/pickaxe.png` (16x16) and item sprite `art/items/pickaxe.png` (32x32). An iron pick head on a wooden haft.

`axe`: icon `art/icons/axe.png` (16x16) and item sprite `art/items/axe.png` (32x32). A felling
axe: broad iron head on a long wooden haft. (Round 8.)

## Round 9: foraging
| tile_id | Description |
|---|---|
| berry_bush | OBJECT (64x16, four variants): a low, round bramble bush, waist-high on the player, dotted with dark purple-red berries so it reads as "pick me" at 3x. Transparent background, small soft shadow. Grows in meadows and forests |
| berry_bush_bare | OBJECT (64x16, four variants matching berry_bush): the same bushes picked clean, no berries, leaves a little duller. Shown for a few days until it fruits again |

`berries`: icon `art/icons/berries.png` (16x16) and item sprite `art/items/berries.png` (32x32).
A small heap of dark purple-red brambleberries (a few loose ones, a leaf or two).

Pickups on the ground use the 16x16 icons drawn at 0.75x, so icons must read small.

## Round 10: workshops (v0.8; not drawn yet, greybox meanwhile)
| id | Size | Description |
|---|---|---|
| forge | 20x18 | Player-built: a squat stone forge with a chimney, an anvil beside it, a red glow in the mouth |
| loom | 18x16 | Player-built: a wooden floor loom under a little lean-to roof, a half-woven cloth on it |
| brewery | 20x18 | Player-built: a timber shed with two barrels and a copper kettle on a fire |
| smokehouse | 18x18 | Player-built: a small plank hut with a smoke-blackened roof and wisps of smoke |

`smoked_fish`: icon `art/icons/smoked_fish.png` (16x16) and item sprite `art/items/smoked_fish.png`
(32x32). Two or three golden-brown smoked fish tied by the tails with twine.

`hired_trader` (12x16, plus a `_walk` sheet 36x64 like the pedlar): a trader you hired, walking
the roads with a laden pack. Must read apart from the pedlar at a glance: a blue tabard or hood
(the map shows your traders as blue dots), a sturdy pack frame, a walking staff. Falls back to
the pedlar sprite while missing.

## Round 11: wild finds, places, apothecary (v0.9; greybox meanwhile)
Object tiles (64x16, four 16x16 variants, transparent background, like `berry_bush`):
| tile_id | Description |
|---|---|
| herb_patch | A low clump of wild herbs: feathery and broad leaves, a few pale cream flower heads. Reads as "worth picking" next to tall_grass and flowers |
| herb_patch_bare | The same clumps cropped short (same silhouette footprint, no flowers, stubby stems) |
| glowcap | A ring or cluster of pale mushrooms with cyan-white caps and gills, on swamp and forest floor. Drawn in daylight; the engine adds a cyan glow at night |
| glowcap_bare | The same spot with only stalk stubs and a few broken caps |
| gem_rock | A small grey outcrop (like `rock`) split open with blue crystals jutting out of it. Solid, mined with a pickaxe |

Goods (icon 16x16 + Pack sprite 32x32): `herbs` (a tied bundle of green sprigs), `glowcap` (two or three
pale cyan-capped mushrooms), `gems` (two or three rough blue crystals, one cut facet catching the light).

Sprites (transparent, bottom-centre anchored):
| id | Size | Description |
|---|---|---|
| apothecary | 18x18 | Player-built workshop: a small timber hut with bundles of herbs hung under the eaves, jars on a shelf, a mortar by the door |
| ruin | 28x36 | A broken stone watchtower: one tall jagged wall with an arched window, rubble and weeds at its foot |
| shrine | 16x24 | A weathered stone saint in a little roofed niche on a plinth, a lamp at its feet (the engine adds the light at night) |
| wreck | 28x18 | A trader's wagon on its side, one wheel off, spilled crates and sacks |
| wreck_searched | 28x18 | The same wagon with the crates broken open and empty |
| abandoned_camp | 24x18 | A cold fire ring, a collapsed torn tent and a bedroll |
| abandoned_camp_searched | 24x18 | The same, bedroll gone, things kicked about |

A searched ruin looks the same (it dims a touch in game).

## Round 12: town service buildings, steel tools, swords (v0.10; stand-ins meanwhile)
Every town now has a building per service; you walk up to it and press E. Until drawn, the new
buildings borrow a house sprite (`"stand_in"` in visuals.json), so **keep each one the size of its
stand-in** (town lots are laid out from sprite sizes).

Sprites (transparent, bottom-centre anchored, timber-framed town style like inn/tavern/houses):
| id | Size | Stand-in | Description |
|---|---|---|---|
| smithy | 40x40 | house_c | A stone forge-front with an open side, a glowing hearth, an anvil and a quench barrel out front, a chimney with smoke. Reads as "the smith" across a square |
| stable | 40x40 | house_c | A barn with a wide double door, hay in the loft hatch, a horseshoe over the door, a water trough |
| trading_house | 32x32 | house | A narrow, well-kept counting house: a hanging sign with a coin or scales, a strongbox by the door, shuttered windows |
| workshop_hall | 32x32 | house_b | A builder's yard with an open-fronted shed, a workbench, stacked planks and a sawhorse: where you rent a plot |

Goods (icon 16x16 + Pack sprite 32x32): `steel_axe`, `steel_pickaxe` (the iron ones redrawn with
bright blue-grey steel heads, clearly a tier above), `sword` (plain iron sword), `steel_sword`
(brighter, longer blade with a fuller and a brass guard), `letter` (a folded letter with a red wax seal).

## Round 13: the sea (v0.12; greybox and stand-ins meanwhile)
Harbour buildings borrow house sprites until drawn (`"stand_in"`), so **keep each the size given**.

Sprites (bottom-centre anchored):
| id | Size | Stand-in | Description |
|---|---|---|---|
| harbour_master | 32x32 | house_b | A small office on the quay: a slate board of sailings by the door, a lamp, a flag on a short mast |
| warehouse | 40x32 | house_c | A long timber store with a loading door, a hoist beam over it, sacks and barrels stacked outside |
| shipyard | 48x36 | house_c | An open slipway shed with a half-built ribbed hull, timber stacked, a sawpit |
| customs_house | 40x36 | inn | A sober stone building with a crest over the door, barred windows, scales on a bench outside |
| lighthouse | 16x44 | (greybox) | A white stone tower with a red band and a lantern room; `lighthouse_night.png` with the lantern lit |
| ship_smack / ship_coaster / ship_cog / ship_carrack | 24x20 / 32x26 / 40x34 / 52x42 | (greybox) | Moored ships seen from above at the town's angle: one mast, one broad mast, a high-sided cog, three masts. Sails furled; a sail that can sway in `Wind` is welcome |
| fishing_boat | 18x12 | (greybox) | A small open boat with oars and nets |

Tiles: `pier`, `pier_ew`, `pier_end` (they borrow the bridge planks until drawn: `"art_as"` / `"art_rotated"`).
Goods (icon 16x16 + Pack sprite 32x32): `rope`, `tar`, `coffee`, `dyes`, `pearls`, `amber`, `tea`,
`porcelain`, `indigo`. Mob: `pirate` (12x16, walk cycle welcome). Site: `shipwreck` (40x24),
`pirate_cove` (32x24).

## Title

The title art uses the 48-colour [HD palette](../art/hd/PALETTE.md). All shipping PNGs are native-resolution RGBA.

| File | Size | Use |
|---|---:|---|
| `logo.png` | 392x132 | Hand-drawn brass serifs, ribbon and engraved road motif |
| `sky.png` | 1040x490 | Opaque dithered dusk, moon and halo |
| `stars.png` | 1040x490 | Star field with altitude fade and twinkle in Godot |
| `clouds.png` | 1040x490 | Drifting cloud banks with sunset-lit edges |
| `far.png` | 1040x490 | Parallax snow ridges and atmospheric rock faces |
| `mid.png` | 1040x490 | Fields, river, bridge, roads, town and camp |
| `bridge_front.png` | 100x42 | Near timber railing and stone arch, drawn in front of travelers |
| `lights.png` | 1040x490 | Registered HD night windows and lanterns |
| `glow.png` | 1040x490 | Soft additive spill around the town and wayside lamps |
| `near.png` | 1040x490 | Grass, flowers, rocks, waystone and foreground lamp |
| `canopy.png` | 1040x490 | Swaying foreground trees |
| `caravan.png` | 672x560 | Motion atlas with 12 columns and 14 rows of 56x40 cells |

The panorama has a 640x360 composition inside a larger painted area. Godot composites the visible area in a native-pixel viewport, then scales it by a whole number to fill the window. The wider framing uses painted overscan. The road runs to both edges of the painted area, with the foreground tree crowns positioned to leave both approaches visible at the window edges. The dirt road texture continues across the bridge deck, and the stone arch opens onto the river below it. Far and near layers use a four-neighbour blur. The logo uses 1x below 920 px window height and 2x on larger windows with room for it.

The left menu derives its width, padding, spacing and button heights from the panorama scale. Its font sizes use whole multiples of UiKit's 12-pixel grid. Button labels use 24 px at 720p and 1080p and 36 px at 1440p. The tagline and version use 12 px at 720p and 1080p and 24 px at 1440p.

The motion rows are player (8), ox wagon (6), pedlar (8), pack mule (6), hand cart (4), crow (12), gull (12), sparrow (12), leaves (4), smoke (6), butterfly (4), water glint (6), campfire (4), and hired trader (8). Cels are bottom-centred so the actors stay on the road. Sunset lighting, lamp spill, campfire flicker and the wordmark glint run in Godot. The textures are assembled offline.

Run `python -B art/_work/title_art.py` with Pillow and NumPy to rebuild the art. Regenerate the sheet with `python -B art/_work/catalogue.py --title-only` and verify the title files and sheet placements with `python -B art/_work/verify.py --title-only`. The [wordmark comparison](../art/_work/title_wordmarks.png) is the native lettering at 2x over a shared backdrop.
