# Status

Update this at the end of every session: what changed, what's next, known issues.

## Current version: v0.8 "deeper gameplay" (2026-11-29)

### What works
- **Prices go stale** (v0.8, save v7): every known price carries the hour it was seen. The
  market's "Best known elsewhere" says "3 d ago" and fades; past 4 days it shows a range
  ("~28-40"). Map towns fade from yellow to grey as your prices age.
- **Urgent notices**: a shortage, festival, sickness, cold snap or mine collapse posts an urgent
  supply notice in that town (better pay, deadline = the end of the event). News lines say so.
- **Standing per town**: Stranger, Known, Trusted, Honoured, earned by trading (capped per day),
  quests and supplying shortages; lost by failing quests or paying late. Known: a slightly
  better spread. Trusted: credit at the market (pay within 5 days; Repay in the town window) and
  first refusal on a few units in a shortage. Honoured: a plot in town, quests pay 25% more.
  Shown in the town window header, the map and the journal.
- **Towns grow and decline**: prosperity rises when goods a town uses are sold into it (by you
  or your traders) and with quests, and fades daily. A town moves up to two size bands (village,
  town, city, great city): more houses further out, longer streets, a bigger market, more notices,
  a stable once it's a city. Nothing already built moves. Never below its starting size.
- **Workshops**: forge, loom, brewery, smokehouse. Build at a camp (B) or on a town plot
  (Workshop tab, Honoured). Load inputs from your pack; it works while you're away and holds
  up to 12 output. New good: smoked fish.
- **Hired traders** (Traders tab, Trusted): a route of 2-4 towns, what to buy and the top price
  at each stop, a stake, optional guard. They walk the roads (you can meet them; blue dots on
  the map), trade through the real markets, refresh your prices for each town they visit, send
  profit home, draw wages, and can be robbed on night legs. The journal is the trading house:
  status, profit a day, losses, Dismiss.
- Console: `wait <h>`, `standing <n>`, `grow <band>`, `prosper <n>`, `hire`, `find trader`.
- **Towns** (v0.7): generated layouts (`TownLayout`): a cobbled square, 2 to 4 streets along the
  roads, 10 to 30 buildings (inn, tavern, three kinds of house) round the square and down the
  streets, barrels/crates/benches/planters/haybales by the doors, lamps spaced 8 tiles apart
  (no more wash-out), villagers walking between the square and the streets (most go in at
  night). Size by town type (hamlet to city). Safe zone covers the streets.
- **Tavern** tab: a drink (3 gold) refills stamina and tells you a rumour: unheard market news
  or a nearby town's prices. Three rumours a day.
- **Pedlars**: 8 lone traders walk the roads town to town, resting in squares. E to trade:
  they sell what was cheap where they set out and buy at a cut of the next town's price.
- **Big trees, boulders, crags** (`props.json`): y-sorted, canopies fade when you walk behind;
  forests are dense clumps of oaks and pines but always walkable; hills have boulder fields;
  mountains have crags. Rocks, trees and grass come in clumps instead of evenly.
- **Mining**: carry a pickaxe (new good: forge towns make them, mining towns want them) and strike
  a rock (3 hits) or boulder (6) with Space or a click: stone, sometimes iron ore. Mined rocks
  stay gone (save v5).
- **Felling** (v0.7.1): carry an axe (forge towns make them, logging camps want them) and chop
  a tree: oak 6 hits (2-4 timber), pine 5 (2-3), small tree 3 (1). Chop/fall sounds are
  synthesised; axe art not drawn yet.
- **Pack follower** glides behind you at every speed (the ox wagon used to stop and lurch).
- **Things on the ground** (v0.7.2, save v6): everything you break, fell, pick or kill drops its
  goods on the ground; they fly into your pack when you come near (with a soft blip), stay put
  if it's full, are saved, and rot after 2 days. Felled trees topple away from you and leave
  their logs along the trunk.
- **Foraging**: berry bushes in meadows and forests. Space picks one (no tool), it shows bare
  for 3 days, then fruits again. Berries are a cheap light good (cities want a few); they're
  meant as food for hunger (planned: vault note "Hunger and Thirst").
- **Market Max / All** buttons: buy as many as you can afford and carry, sell all you have.
- Console: `drop <good> [qty]` (on the ground beside you), `strike [n]` (swing at the nearest
  tree/rock/bush, tool lent).
- **Rivers**: ~18 per world from the hills to the sea (or a lake), impassable except by the
  bridges where roads cross: straight plank decks, rotated for east-west crossings.
- **Debug console** (` or F1): tp to a town or tile, find a biome/bridge/pedlar, give, gold,
  time, god, mobs, reveal. `--cmd=` and `--zoom=` for screenshots.
- **World**: seeded procedural continent (192x192 chunks, 3,072 tiles square), 9 biomes,
  ocean edges, ~30 towns of 9 types, a road network connecting every town (with bridges),
  chunk streaming, ground + object tile layers.
- **Economy**: per-town supply/demand for 14 goods, hourly drift, prices react to your trades.
  You only know prices you've seen; the map and the market show your best known prices.
- **Market events** (`market_events.json`): shortages, bumper harvests, festivals, sickness,
  cold snaps, mine collapses. Up to 6 at once, a few new each morning, 2 to 7 days each. They
  change a town's production/consumption, so prices move through the normal maths. News reaches
  you in towns within 700 tiles; heard events show on the notice board ("News from the road"),
  in the journal, as rings on the map (green = glut) and as "(in demand!)" / "(glut!)" tags in
  the market.
- **Trading UI**: market tab (buy/sell 1, Shift 10, Ctrl max), cargo by weight (capacity 60).
- **Day/night**: 10-minute days, dusk/night tint, town lamps. A screen vignette (`Vignette`)
  is gentle by day and closes in hard at night; a torch, a lamplit town or a lit campfire eases
  it back (`config.json` "vignette"). Without a torch you have only a faint glow at your feet.
- **Soft biome edges**: higher-priority ground (`"blend"` in tiles.json) spills ~5 px over its
  neighbours with wobbly edges, round outer corners, filleted inner corners and a 1 px dithered
  rim, cut from the terrain's own texture (no extra art). Coasts, forest edges, ponds and
  diagonal roads no longer stair-step. Tuning in `config.json` "blend".
- **Movement**: eased (exponential accel/decel, `player.accel`/`decel`); 8-frame player walk
  cycle that advances with distance walked, so feet don't skate; footsteps fire on the footfall
  frames; dust puffs when sprinting off-road.
- **Click to walk**: left-click the ground to walk there by A* (`Pathfinder`: terrain, trees,
  rocks, solid structures, town buildings), with string-pulled smooth paths, an ease-in at the
  end, a destination marker, and drag-to-steer. Click a creature to walk up and strike it. Any
  movement key cancels. Space still attacks; click places in build mode.
- **Torch**: a cheap good (0.5 weight) every market stocks; logging camps and ports make them,
  mines use them. T holds one up (only if you have one in your pack): a flickering warm light,
  drawn in your hand per facing, but creatures see you from 1.3x further at night
  (`torch.mob_sight_mult`). Selling or losing your last torch puts it out. Saved as
  `player.torch_lit` (no migration needed).
- **Danger**: 5 mob types (wolf, ghoul, night hound, bog lurker, sand scorpion), spawn rules by
  biome and time, more at night, fewer near roads, none near towns. Chase/give-up AI. Sprint
  with stamina to escape. Optional melee (Space/click). Kills can drop pelts.
- **Death**: lose cargo, wake at the last town at 07:00.
- **Towns**: safe zones, inn (rest until morning), notice board.
- **Quests**: framework plus two types: Supply (bring N of a good the town needs) and Courier
  (carry a parcel to another town by a deadline). Daily offers per town. Journal (J).
- **Map** (M): biomes, roads, towns, you; hover/cycle towns for known prices.
- **Transport**: pack mule, camel, hand cart, ox wagon (`transports.json`), bought in a town's
  Stable tab, trade-in at 50%. +50 to +220 cargo; carts are slow off-road. Follows you around.
- **Sound**: synthesised placeholders for coins, steps, swings, hits, hurt, mob alert sting, kill,
  death, quests, dawn; day/night ambience loops that cross-fade. Real files drop into `audio/`
  (docs/AUDIO.md). F8 mutes.
- **Base building** (B): campfire, tent, storage chest, palisade, stone wall
  (`structures.json`), paid for with timber/stone/cloth/tools from your cargo. Ghost placement
  in front of you or at the mouse; X takes things down for half the materials back. Lit fires
  keep creatures out (5 tiles) and burn 6 h per timber (E feeds them). Tents sleep you until
  morning if the fire will last. Chests hold 120 weight and survive death. Camps show on the map.
- **Saving**: autosave on entering a town, F5/F9, continue on launch.
- **UI**: pixel font throughout (Ark Pixel 12px, crisp at 12/24/36), square pixel-style theme
  for buttons, tabs, sliders, checkboxes. HUD has Pack and Menu buttons; over-world text
  (log, hints, prompts, town names) sits on dark strips.
- **Pack** (I or the HUD button): cargo as a slot grid with 32x32 item sprites and quantities,
  a detail panel (description, weight, best known price), hold/put away a torch, drop 1, drop
  all (asks twice). Shows capacity and your pack animal or cart.
- **Menu** (Esc or the HUD button): resume, save, load last save, settings (sound and ambience
  volume, mute, fullscreen, key hints; kept in `user://settings.cfg`), controls list, new world,
  save and quit, quit without saving. Load, new world and quit-without-saving ask twice.
- **Art**: Codex rounds 1 to 5 are live: all terrain, buildings, player (8-frame walk), 5 mobs with walk cycles, held torch, 16 icons (see ART_PIPELINE.md).
- **Tests**: 844 unit checks + ~52 smoke checks, all passing (`tools/test.sh`). A test that
  crashes before its first check now counts as a failure.

### Next steps (suggested order)
0. **Playtest v0.8 alongside v0.7** (Graeme): become Trusted somewhere (console: `standing 60`),
   buy on credit, hire a trader (`hire` is the quick way), grow a town (`prosper 200` then
   `wait 24`), build a forge at a camp. Tune config "standing", "growth", "traders",
   "workshops". Then the v0.7 list:
   **Playtest v0.7** (Graeme): walk a town at dusk, drink in a tavern, find a pedlar
   (console: find pedlar), mine a boulder field (give pickaxe 1), cross a river. Tune
   config "towns", "pedlars", "tavern" and biome densities by feel.
1. **Playtest the loop** (Graeme): is hauling goods through danger fun? Do carts make the
   road/off-road choice interesting? Do the placeholder sounds help or grate? Tune
   `config.json` and `transports.json` by feel.
2. **Real sounds**: replace the synth placeholders (see docs/AUDIO.md for ids and specs).
3. **Caravan risk** (optional): mobs that target the animal, or losing it on death, once
   the base loop is proven fun.
4. **Playtest camps** (Graeme): is a fire worth carrying timber for? Is a chest depot between
   towns useful? Tune fuel hours, safe radius and costs in `structures.json`.
5. **Playtest market events** (Graeme): is chasing a shortage worth the trip? Are there too
   many or too few? Tune `market_events` in config.json and the multipliers per event.
6. **Gear and affixes** (`items.json`, `affixes.json`), with a smith tab in towns (a grown
   town opening a smith is the plan's next growth unlock).
6b. **Deeper gameplay side additions** (vault note "Deeper Gameplay"): perishables (with Hunger
   and Thirst), tolls, points of interest, rare finds, map fog, night-only finds, bounties,
   weather. Codex round 10: workshop sprites and smoked fish (ART_SPEC.md).
7. **More quest types**: bounty, escort, find a lost caravan, deliver to a specific NPC.
8. **Title screen and new-game options** (seed, world size). The pause menu already has New
   world; a title screen can reuse PauseMenu's page style.
9. Scale the world to ~1,000 chunks, then thread chunk generation if it stutters.

### Known issues / rough edges
- (v0.7) Pedlar trades aren't saved (they're per leg, in memory), and pedlars ignore danger.
- (v0.7) Villagers walk through each other and through clutter (no collision, by design).
- (v0.7) Town buildings all face the camera, so south-side houses on east-west streets show
  their front away from the street.
- (v0.7) A town's cleared ground is a visible disc in forests (no trees inside the town radius).
- (v0.7) Mountains are flat impassable ground with crags on top; no cliff edges yet.
- (v0.7) World generation takes ~1.3 s (was ~0.7 s) with rivers and town layouts.
- The market and stable lists still use the 16x16 icons; the 32x32 item sprites are only in
  the Pack.
- Only one save slot. The menu's Load loads it; there's no slot picker yet.
- 12px body text is small on big monitors (it's 1x of a 12px pixel font at 1280x720). If it's
  too small, the next step is a UI scale setting (render UI at 2x a 640x360 base).
- Click paths are planned once (and re-planned if stuck), so a mob stepping into the way can
  nudge you; the pack animal still ignores collision.
- Clicking a chest or fire walks you next to it but doesn't open/use it (E still does).
- The night vignette is screen-space, so it doesn't know about other light sources out in the
  world (a distant town still sits in the dark band until you're in it).
- Torches never burn out. If that feels too cheap, a burn time per torch is the next step.
- Mobs have no pathfinding (only the player's click-to-walk does), so a wall pins a chasing mob against it rather than routing round.
- You can wall yourself in completely (X takes a wall down again).
- Placeholder sounds are untested by ear (levels were checked numerically; see AUDIO.md to
  export and listen).
- The pack animal has no collision and walks through trees (it follows your exact trail).
- No title screen; new game = `godot --path . -- --new` (or delete the save).
- Mobs walk straight at you (no pathfinding); they can get stuck on trees. Fine for now.
- Mobs can overlap each other (no mob-to-mob collision).
- Market rows don't show the per-unit price creep when buying 10 at once (the total is correct).
- Prices for the current town in "Best known elsewhere" exclude the current town by design.
- (v0.8) Workshops in the wild face no risk yet (no raids). Town workshops are a tab, not a
  building you can see in the town.
- (v0.8) Pedlars' trades don't count toward a town's prosperity (they never touch the markets).
- (v0.8) Hired traders sell everything their stop doesn't buy, even at a loss: the route you
  set is the whole strategy. They use your standing's spread at each market.
- (v0.8) A grown town's layout changes the shape of existing worlds slightly: towns are now laid
  out at their largest size and show a part of it, so v0.7 towns look a little different.
- (v0.8) Workshop sprites and the smoked fish icon are greybox until Codex round 10.
- News only arrives in towns. Camping in the wild, you hear nothing until you next arrive.
- Soft edges are visual only: collision is still per tile, so a coast's sand lip overhangs water
  you can't walk on (up to ~5 px), and a 1-tile gap can look narrower than it is.
- Bridges don't blend, so on roads over bog the plank tiles sit inside the soft road like rafts.
  A road-edged bridge art piece (or letting bridges blend under roads) would fix it.
- The exported build won't include unimported PNGs: open the project in the editor once before exporting.

## Session log
- **2026-11-29 (session 10)**: v0.8 "deeper gameplay", all six build steps of the vault plan
  "Deeper Gameplay" with its recommended answers (see DECISIONS.md): stale prices, event quests,
  `Standing`, `Prosperity` + band-aware `TownLayout` + `WorldGen.relayout_town`, `Workshops` +
  `WorkshopPanel`/`WorkshopWindow`, `TradingHouse` + `TraderLayer`, Workshop and Traders tabs,
  journal sections, map dots, save v7 with migration, console commands. 7 new unit tests
  (110 checks). Smoke test's campfire check now puts the wolf on open ground (the larger town
  clearing had put a tree behind it).
- **2026-11-29 (session 9)**: axe and tree felling (generalised Mining text/sound: `verb`,
  `done`, `material`; `rock_struck` now carries the material), chop and timber_fall synth
  sounds, pack follower stop-and-lurch fixed (smoke test counts stalled ticks). Windows setup:
  Godot 4.7.2 at `~/.local/bin/godot.exe` + `godot_console.exe`, with a bash `godot` wrapper.
  Axe art: Codex round 8 (Sol, medium). Then: ground pickups with magnet + pickup blip, falling
  trees, berry bushes with regrowth (save v6), market Max/All, console drop/strike. Codex round 9
  for the bush tiles and berries. Hunger/thirst planned in the vault, not built.
- **2026-11-28 (session 8)**: v0.7 from Graeme's "new features" note: console, props + clumping,
  mining + pickaxe (save v5), rivers and straight bridges, town layouts with streets, tavern,
  villagers, pedlars, lamp spacing. Codex round 7 (props, town sprites, people, street, rock
  redraw, pickaxe). Fixed a flaky smoke check (a leftover mob could kill the player mid-test).
- **2026-11-28**: Project created. Godot 4.7.2 installed to `~/.local/bin/godot`. Built v0.1 as
  above. Codex art rounds 1 and 2 done and live.
- **2026-11-28 (session 2)**: v0.2. Pack animals and carts (Stable tab, speed on/off road,
  follower, save v2 with migration). Sound system with synthesised fallbacks and ambience.
  Town prompt moved under the player (it overlapped the log). Test runner now catches crashed
  tests. Codex art round 3 (transport sprites) done and live.
- **2026-11-28 (session 3)**: v0.3. Base building: structures.json, GameState Structures API,
  StructureLayer/StructureNode, BuildMode placement, Build and Storage windows, campfire safe
  zones (mobs, spawner, regen), tent rest, chests, map markers, 4 new synth sounds, save v3 with
  migration, `--build=`/`--place=`/`--open=build|storage` debug flags. Codex art round 4 (camp structures) done and live.
- **2026-11-28 (session 4)**: v0.4. Market events: `market_events.json` (6 kinds), `MarketEvents`
  system on `day_started`, Market modifiers (`production_now`/`consumption_now`), news heard in
  towns within range, News on the notice board and in the journal, map rings, market row tags,
  save v4 with migration, `--event=id[@I]` debug flag, 29 new unit checks + 1 smoke check.
  Map says "You are here." for the current town.
- **2026-11-28 (session 5)**: v0.5 polish. Eased movement, distance-driven walk animation with
  N-column sheets (`SpriteAnimator.stepped`), click-to-walk (`Pathfinder`, `ClickMarker`,
  `click` action; `attack` is Space only now), torch good + T to hold (`torch` action, light,
  mob sight), `Vignette` CanvasLayer (UI moved to layer 10), `--torch` / `--walk=dir` debug
  flags, `TownNode.BUILDINGS`/`footprints`. Codex art round 5 (8-frame player walk, held torch,
  torch icon) done and live; Codex hit its usage limit just after writing the files, so the
  result file is empty but ART_LOG.md has its notes.
- **2026-11-28 (session 6)**: v0.6. Pixel font (Ark Pixel, after auditioning seven; see
  DECISIONS.md) and pixel theme (`UiKit.install_theme`), `world_label` strips, town tags moved
  to the Hud. `InventoryWindow` (Pack), `PauseMenu` (settings, controls, save/load/new/quit),
  `Settings` (user://settings.cfg), Sfx volume controls, goods `desc`, `Visuals.item()`,
  `inventory` action (I), `--open=pack|menu|settings|controls`, `tools/font_preview.gd`.
  Codex round 6 (16 item sprites at 32x32) on gpt-6.2-sol.
- **2026-11-28 (session 7)**: Soft biome edges: `TerrainBlend` (47 shapes x 4 parities generated
  from the ground textures, atlas source 1), blend TileMapLayers in `ChunkManager`,
  `WorldModel.ground_at`, `TilePalette.strip`, `"blend"` priorities in tiles.json, config
  "blend", `test_terrain_blend` (12 checks). ~2 ms per chunk.
