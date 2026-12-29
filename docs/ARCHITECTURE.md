# Architecture

## Layout
```
data/            all content and tuning (JSON)            -> docs/ADDING_CONTENT.md
art/             PNGs found by convention                  -> docs/ART_SPEC.md
fonts/           the UI pixel font (Ark Pixel 12px, OFL)
scenes/main.tscn one node; main.gd builds the rest in code
src/
  main.gd        composition root: builds the scene tree, routes input, death, debug flags
  autoload/      global singletons (registered in project.godot, in this order)
    events.gd      signal bus
    content.gd     loads + validates data/*.json; cfg("a.b") for config.json
    game_clock.gd  game time, day/night darkness, phase events
    game_state.gd  the live game: world, markets, player, known prices, quests, stats
    save_system.gd JSON save/load + migrations
    sfx.gd         sound effects + day/night ambience; files in audio/ or synthesised fallbacks
  core/          stateless helpers: controls (input map), visuals (art lookup + placeholders),
                 tile_palette (TileSet from data), lights, ui_kit (theme + font), settings (user prefs)
  world/         world_model (pure data), world_gen (stages), chunk_manager (streams tiles),
                 map_renderer, day_night, vignette, town_node
  economy/       market.gd (per-town supply/demand pricing), market_events.gd (shortages, gluts, news)
  entities/      player, mob, mob_spawner, sprite_animator, pack_follower, pathfinder, click_marker
  sea/           sea_gen (world-gen stage: islands, harbour towns, harbours, lanes, coves),
                 harbour (the quay, pier and harbour buildings), sea_lanes (lanes, routes by sea),
                 ports (runtime: levels, passage, voyages, customs, warehouses, insurance,
                 lighthouses, havens, wrecks), fleet (ships you own; they run through TradingHouse)
  building/      structure_node (view), structure_layer (syncs nodes), build_mode (placement)
  quests/        quest_system, quest_template (base class), templates/*.gd
  ui/            hud, trade_window, map_window, journal_window, build_window, storage_window,
                 inventory_window (the Pack), pause_menu
tests/           test_runner (unit), smoke_test (real scene, simulated play)
audio/           optional sound files found by convention     -> docs/AUDIO.md
tools/           test.sh, shot.sh, world_preview, sound_preview, codex/ (art prompts, logs, results)
```

## Data flow
- **Content** loads in `_init`, before anything else, so every system can read it in `_ready`.
- **GameState.new_game(seed)** → `WorldGen.generate(seed)` → `WorldModel` (pure data) →
  one `Market` per town → `QuestSystem`.
- **main.gd** reads GameState and builds the nodes: ChunkManager, TownNodes, Player, MobSpawner,
  DayNight, UI. Nodes read state every frame; they hold no state that needs saving.
- **GameClock** ticks in `_process` (pauses with the tree). Each game hour it emits
  `Events.hour_changed` → GameState ticks every market and checks quest deadlines.
- **UI windows** pause the tree (`get_tree().paused`) and live on a CanvasLayer with
  `PROCESS_MODE_ALWAYS`.

## World
- Tiles 16px, chunks 16x16 tiles, world `size_chunks` chunks square (192 = 3,072 tiles ≈ 10 min
  to walk across; the design target is ~1,000 chunks for "massive". It's one number in config).
- `WorldModel.biome_at(x, y)`: elevation noise (minus an edge falloff that makes ocean) and
  moisture noise, matched against `rule` ranges in `biomes.json`, first match wins.
- Two tile layers: **ground** (biome tile) and **objects** (trees, rocks: tiles with
  `"layer": "object"`, transparent, drawn on top). Scatter rules in `biomes.json` place both.
  Roads and plazas are **overrides** that replace ground and clear objects.
- The macro layer (one biome per chunk) is generated up front. Towns and roads are placed on
  it (A* over chunks, Kruskal so everything connects, a few extra links for loops;
  unreachable towns are dropped). Roads are then rasterised to tiles, with bridges over water.
- `ChunkManager` loads chunks within `view_radius_chunks`, a few per frame, nearest first.
  `WorldModel.chunk_tiles()` is pure, so threading it later is easy.
- Soft biome edges (`TerrainBlend`): ground tiles with a `"blend"` priority spill a few pixels
  over lower-priority neighbours. Per cell, the 8-neighbour pattern for each higher terrain is
  reduced to one of 47 shapes (edges, rounded outer corners, filleted inner corners) x 4 cell
  parities (edge wobble spans two tiles; parity also picks the texture variant). The masks are
  generated at startup and cut from each terrain's own texture into atlas source 1, drawn on
  `blend.layers` TileMapLayers between ground and objects. `TerrainBlend.chunk_overlays()` is
  pure like `chunk_tiles()`. Visual only: collision and pathing stay per tile.
- Collision: non-walkable tiles get a full-square polygon on physics layer 1. Player = layer 2,
  mobs = layer 3; both collide only with layer 1.

## Props, clumps and mining
- `data/props.json`: big y-sorted things (large trees, pines, boulders, crags). `WorldModel`
  rolls at most one per `PROP_CELL` (3x3) block from the biome's `"props"` rules; the footprint
  sits anywhere in the block but never in its last row/column, so props never touch (forests
  stay walkable). `prop_in_block` is pure plus a cache (cleared after world gen and town layout);
  `prop_covering(t)` makes footprint tiles unwalkable (`is_walkable`) and clears scatter objects
  under them. `chunk_props(c)` lists props anchored in a chunk.
- `ChunkManager` makes a `PropNode` (sprite + small static body) per prop in the Entities node
  as chunks stream, and fades canopies the player stands behind (`fade`).
- Scatter and props have a `"clump"` strength: density times a low-frequency noise factor
  (`WorldModel.clump_factor`), so rocks and trees come in groups with bare ground between.
- `Mining` (static): anything with a `"mine"` block (object tiles, props). `Player.attack()`
  strikes `Mining.target()` when no mob is hit; clicking a rock walks up and swings. The last
  hit puts the tile (or prop anchor) in `WorldModel.removed` (saved, v5), adds the yield and
  emits `Events.world_changed`, which makes ChunkManager re-read that chunk.

## Things on the ground, felling and foraging
- `GameState.ground` (id -> {good, qty, x, y, t}, saved v6) holds pickups: whatever Mining breaks
  (stone, ore, logs, berries) and mob drops. Nothing goes straight into cargo any more.
  `drop_on_ground(g, qty, pos, from, delay)`, `pick_up(id)` (takes what fits), `can_pick_up(id)`.
  Items older than `pickup.expire_hours` rot away on the hour.
- `GroundItemLayer` (main) keeps a `GroundItem` node per item within 40 tiles of the player.
  An item hops out of `from` after `delay`, bobs, and once the player is within
  `pickup.magnet_radius` and a unit fits, accelerates to them and calls `pick_up`.
  `Events.item_picked_up` plays the `pickup` blip; the layer sums quick pickups into one log line.
- Felling: Mining emits `Events.tree_felled(key, dir)` before `world_changed`. ChunkManager makes a
  `FallingTree` from the PropNode's texture (or the object tile's atlas region) that pivots on its
  foot, lands (`thud`), lies a moment and fades. The logs are dropped along the trunk with
  `delay = pickup.fall_seconds`, so they appear as it lands. Trees fall away from the player.
- Foraging: a mine block with `"tool": ""` needs no tool; `"regrow_hours"` + `"bare"` put the
  tile in `WorldModel.regrowing` (tile -> hour, saved v6) instead of `removed`, and `_scatter`
  shows the bare tile meanwhile. `GameState._regrow()` (hourly) lets it fruit again.

## Rivers, roads and bridges (src/world/world_gen.gd)
Rivers are traced on the macro grid before towns (downhill from high chunks to the sea, or a
lake if stuck), then rasterised as smoothed water overrides 2 to 4 tiles wide. Towns avoid river
chunks; road A* pays `world.road_river_cost` extra per river chunk. `_lay_road` walks a whole road
as one tile line: a run over river water becomes one straight 3-wide deck (`bridge` north-south,
`bridge_ew` east-west, which is the bridge art rotated by TilePalette), reusing a deck another
road already laid. Sea and bog under a road are paved over.

## Towns (src/world/town_layout.gd, town_node.gd)
`TownLayout.build` runs per town at the end of world gen: clears the town's ground (no trees or
rocks; roads inside are taken up), paves a square and 2 to 4 streets (along arriving roads first),
rejoins each road to a street end, then fills lots round the square and down both streets with
the inn, tavern and houses (`towns.houses`), clutter by doors, and lamps spaced
`towns.lamp_spacing_tiles` apart. The result is plain data in `town.layout` (`buildings`,
`lamps`, `arms`, `walk`, `radius`), never saved. `town.radius` is the safe zone
(`WorldModel.town_radius_px`). `TownNode` builds sprites and colliders from it and runs
`Villager`s (no collision) between the `walk` points; most go indoors after dark.
`TownNode.footprints(town)` feeds the pathfinder.

## Tavern and pedlars
- `Tavern.drink(town)`: costs gold, refills stamina (`Events.tavern_drink`) and a little health,
  and gives a rumour: unheard market news, or a nearby town's prices (recorded via
  `record_prices`). `tavern.rumours_per_day` per player (`player.drinks`). The Tavern tab is the
  fifth tab of TradeWindow.
- `Pedlars` (static): N travelling traders whose position is a pure function of seed and
  `GameClock.total_hours` (rest in a town, walk a road to the next, repeat; a resume cache skips
  walked legs). Stock: the cheapest goods where they set out, at a markup; they buy at a cut of
  the next town's price. Trades are remembered per leg in memory only. `PedlarLayer` shows the
  ones near the player; E opens `PedlarWindow`.

## Debug console (src/ui/console.gd)
` or F1. `Console.run(line)` returns text; `--cmd="a;b"` runs commands at start (shots) and tests
call it directly. `teleport()` lives in main.gd.

## Economy (src/economy/market.gd)
Per good per town: stock, production/day, consumption/day, target. Hourly:
`stock += (prod - cons) * dt + (target - stock) * drift * dt`. Price =
`base * clamp((target / stock) ^ elasticity, min, max)`, ± spread for buy/sell. Each unit traded
moves stock by 1, so prices react to you. `economy.market_depth` (3) multiplies target,
production and consumption: town-to-town gaps are unchanged, but a unit moves the price a third
as far. Saves keep stock only, divided by depth; production is regenerated from town type +
seed, so tuning `town_types.json` affects existing saves.
`player.paid` holds the average gold paid per good in the pack (set by market buys only,
cleared when the last unit leaves). `GameState.quote_buy / quote_sell` simulate a trade without
making it; the trade window's Max and All buttons show those totals, and All
(`sell(..., above_cost = true)`) stops at the first unit that would fetch less than you paid.
The player only **knows** prices they have seen (`GameState.known_prices`, recorded on visiting
a market or trading); the map and "Best known elsewhere" use that.

## Market events (src/economy/market_events.gd)
`data/market_events.json`. `GameState.market_events` (a `MarketEvents`, recreated per game like
`QuestSystem`) holds the running events as plain Dictionaries and which ones the player has
heard of. On `Events.day_started` it ends expired events and rolls new ones (seeded by world
seed + day; towns near the player's last town are favoured). Starting one scales the town's
stock once; while running, `apply_modifiers()` gives each affected Market a modifier
(`prod_mult`, `cons_mult`, `cons_add`) that `Market.tick_hours` uses via `production_now` /
`consumption_now`. Modifiers aren't saved; they're rebuilt from the events on load.
News: `GameState.hear_news(town)` runs on entering a town (deferred, so it logs after "You
enter") and when an event starts while you're in one; it marks events within
`news_radius_tiles` as heard. The notice board, journal, map (rings) and market rows show them.

## Player movement and click-to-walk
- `Player._move` eases toward the wanted velocity (`player.accel` speeding up, `player.decel`
  slowing); knockback is added on top. `SpriteAnimator` advances the walk cycle by distance
  (speed / 64 px/s), works out the column count from the sheet width (3 = mobs/transports,
  8 = player, column 0 standing) and emits `stepped` on footfalls (step sound, sprint dust).
- `Pathfinder` (static): A* with `AStarGrid2D` over a box padded 12 tiles round start and goal
  (goals more than 96 tiles off are refused). Blocked = unwalkable tiles/objects, solid
  structures, and `TownNode.footprints` of nearby towns. The tile path is string-pulled using
  `clear_line` (checks the 8x6 feet box), so legs are straight where possible.
- The `click` action (left mouse) goes to `Player.click_at`: a mob under the cursor is struck
  (or walked up to, re-planning every 0.3 s), otherwise the player walks to the spot. Holding
  the button re-targets to the cursor. Re-plans when stuck, gives up after 3 tries. BuildMode
  handles `click` first while placing. `ClickMarker` draws the destination.

## Light and the vignette
- `DayNight` (CanvasModulate) tints the world; PointLights (town lamps, campfires, the torch, a
  faint glow at the player's feet) cut through it.
- `Vignette` is a CanvasLayer (layer 5; the UI is layer 10) with a ColorRect shader centred on
  the player's screen position. It blends `vignette.day` -> `vignette.night` by darkness, and
  toward `vignette.night_torch` (eased) while the player holds a torch, is in a town, or is by a
  lit campfire. Each is `[inner, outer, strength]` as fractions of screen height.
- The torch is the `torch` good; `GameState.player.torch_lit` says it's held. `Player.torch_held()`
  also requires owning one. Mobs multiply their sight by `torch.mob_sight_mult` (scaled by darkness).

## Danger and combat
- `GameClock.darkness()` 0..1 drives the CanvasModulate tint, the Vignette, torch and lamp energy, mob
  sight range and spawn rate/cap.
- `MobSpawner`: off-screen ring 16 to 24 tiles out, never near towns, less near roads, picks mobs
  whose `active` and `biomes` match.
- `Mob`: WANDER ↔ CHASE; gives up after `give_up_seconds` beyond 1.3x sight; never enters
  town safe zones; night mobs fade at dawn. The player out-sprints most mobs (stamina limited).
- No XP. Kills can drop goods (`drops`), nothing else. Death: lose cargo, wake at the last town
  at 07:00, health restored, gold kept.

## Transport (pack animals and carts)
`data/transports.json`. The player owns at most one (`GameState.player.transport`, an id or "").
`GameState.capacity()` = on-foot capacity + the transport's; `speed_mult(on_paved)` slows carts
off roads (`WorldModel.is_paved`: road, bridge or plaza). Stables are the Stable tab of the town
window; which town types sell what is `sold_by`. Buying trades the old one in at
`transport.resale_fraction`. Death keeps the transport. `PackFollower` is the visual only: it
walks the player's recent trail at a fixed gap and redraws on `Events.transport_changed`.

## Base building
`data/structures.json`. State: `GameState.structures` (tile Vector2i -> {id, x, y, lit_until?,
storage?}), saved as a list (save v3). One structure per tile; costs come out of cargo.
`build_blocker` holds the rules (walkable, no objects, not on roads unless `allow_on_road`, not
within town radius + 2, affordable); `BuildMode.placement_blocker` adds "not on the player".
`StructureLayer` keeps a `StructureNode` per entry inside the y-sorted Entities node (solid ones
get a 16x16 StaticBody on layer 1, so player and mobs collide). Campfires: `lit_until` is in
`GameClock.total_hours`, so fuel burns while you sleep or travel. `GameState.camp_at(pos)` is the
fire safe zone: mobs are pushed out of it (like towns), the spawner skips 2x its radius, mobs
give up the chase on a player inside it, and health regenerates faster. Tents skip to morning
only if a lit fire covers them with enough fuel. Chests survive death (a bank for cargo).
Input: B opens BuildWindow, picking an entry starts BuildMode (Space/click place, X take down,
B/Esc stop; the player can't attack meanwhile). E near a structure uses it (main.gd).

## UI
- `UiKit.install_theme()` (first thing in main) merges the pixel theme into Godot's default
  theme and sets `ThemeDB.fallback_font`, so every Control and `draw_string` uses the pixel
  font. Font sizes snap to multiples of 12 (see DECISIONS.md); use `UiKit.BODY` / `UiKit.TITLE`.
- Windows are full-screen Controls on the UI CanvasLayer (layer 10) that pause the tree while
  open and close on Esc. With nothing open, Esc reaches main.gd and opens `PauseMenu`.
- `PauseMenu` emits save/load/new/quit signals; main.gd does the scene work. Settings changes go
  through `Settings.set_value`, which applies (Sfx volumes, window mode) and saves at once.
- `InventoryWindow` reads `GameState.cargo()`; slots are Buttons (keyboard-navigable), sprites
  from `Visuals.item()` (art/items, 32x32) with the 16x16 icon as a fallback.

## Audio
`Sfx` autoload, see docs/AUDIO.md. It listens on `Events` for game sounds (trade, hurt, mob
alert/hit/kill, quests, dawn); the player calls `Sfx.play` for steps and swings. Playback is
skipped in headless runs.

## Personal stories

`src/quests/first_mile.gd` runs the guided opening from `data/finch.json`. Only the title, the pause menu and main's `--new` start it, never `GameState.new_game()`. State is `GameState.player.finch` (save v25). It listens to trades, quests, dawn and the hourly tick, and holds the quoted prices until the goods are bought and sold. `FinchLayer` draws Copper Finch and the stranded cart. `TalkWindow.open_named` shows pages of `{line, buttons}` for anyone who isn't a resident. `Legacies.objective()` asks `FirstMile.goal()` while the opening is tracked.

`src/quests/stories.gd` reads dialogue and tuning from `data/legacies.json` under `stories`. Save v18 keeps one record per story in `GameState.community.stories`. Town and villager index survive regenerated worlds and replacement contact records. The return day, approach and final choice determine the current stage. TalkWindow handles visits and confirmation, JournalWindow reads hints and Community.dawn applies town effects once per day.

## Quests
`QuestSystem` makes 2 offers per town per day (seeded, so stable within a day). A quest is a
plain Dictionary (saves as JSON). Behaviour comes from a `QuestTemplate` script named in
`quests.json`: `generate`, `on_accept`, `can_complete`, `complete`, `on_fail`, `on_event`,
`describe`. GameState forwards game events (`mob_killed`, `entered_town`, `trade`,
`player_died`) to every active quest's template.

## Deeper gameplay (v0.8): stale prices, standing, growing towns, workshops, traders
- **Stale prices**: `known_prices[town].t` is the GameClock hour a price was seen.
  `GameState.price_age/age_text/price_text/staleness/age_color` turn it into "3 d ago", a range
  once stale (`knowledge.stale_days`) and a fading colour in the market, map and tavern.
- **Event quests**: `QuestSystem.event_offers_for(town)` builds an urgent supply offer for each
  running dear/scarce event there (`generate_for_event` in the supply template), cached per event uid. The
  deadline is the event's end. `event_taken` (saved) stops a taken one reappearing.
- **Standing** (`src/economy/standing.gd`, static): `player.standing` town -> points; ranks are
  config data. Hooks: `trade_done` (curve-capped per day), quest complete/fail. `Market.buy_price`
  / `sell_price` use `Standing.spread(town)`. Credit: `player.debts` town -> {amount, due, late},
  used by `GameState.buy` when gold runs short, checked hourly. First refusal:
  `Standing.reserve_left` lets a Trusted buyer take a few units past empty during an event.
- **Prosperity** (`src/economy/prosperity.gd`, static): `GameState.growth` town -> {p, band,
  supplied}. Sales into consumed goods (`note_supply`, from the player and hired traders) and
  quests raise `p`; `on_day` scores, fades and moves a town one band at most. `set_band` calls
  `WorldGen.relayout_town` (restores the town's `pre_layout` ground, then `TownLayout.build` at
  that band), sets `Market.scale`, emits `town_changed` (TownNode rebuilds) and `world_changed`
  per chunk. A town the player is in gets `pending` and changes on `player_left_town`.
  `TownLayout.build(w, town, rng, band)` lays everything out at `max_band` and keeps the first
  `buildings_for(band)` buildings (nearest the square first); `max_radius` is the largest extent.
  Saves hold the band; `WorldGen.generate(seed, bands)` lays grown towns out at load.
- **Workshops** (`src/building/workshops.gd`, static): structures with a `workshop` recipe. State
  `{inputs, output, ready_at}` lives on the structure (camp) or in `GameState.plots[town]` (town
  plot, Honoured only). `update()` catches up lazily; `tick()` runs hourly. Views:
  `WorkshopPanel` (shared), `WorkshopWindow` (camp, E), the town window's Workshop tab.
- **Trading house** (`src/economy/trading_house.gd`, static): `GameState.traders`, plain
  Dictionaries. `path(a, b)` is Dijkstra over the road graph (cached). `tick()` hourly processes
  departures and arrivals in order: risk roll for the leg (night hours, guard), sell what this
  stop doesn't buy, buy its good up to the top price, `record_prices`, send everything above the
  stake home. `on_day` pays wages. `position()` places a trader for `TraderLayer` (world sprites
  near the player) and the map (blue dots). Hire on the town window's Traders tab (Trusted);
  manage in the journal.

## Wilds and weather (v0.9)
- **Rare finds**: object tiles with a `mine` block (tiles.json), like berry bushes. `night_only`
  makes `Mining.open_now` refuse by day. `GlowLayer` (main) scans the tiles round the player a
  few times a second for tiles with a `glow` colour and keeps a pool of PointLights on them.
- **Sites** (`src/world/sites.gd`, static; data/sites.json): `Sites.place(w)` is WorldGen's last
  stage, from its own RNG, writing `w.sites` / `w.site_by_id` and clearing a small disc of
  overrides. `SiteNode` (one per site, built in main like TownNode) is the sprite, collider and
  shrine lamp. `GameState.sites` (saved) holds seen / looted / prayed. main checks
  `Sites.near` for the E prompt and `Sites.look_around` twice a second for "you come across".
  `Sites.use` drops loot with `GameState.drop_on_ground` and returns `wake` for night ruins.
- **Bounties** (`src/quests/templates/bounty_quest.gd`, `BountyQuest`): data `{mob, need,
  killed, lair, road_to}`; counts `mob_killed` events near the lair. `MobSpawner._bounty_packs`
  keeps up to `pack` of them alive at the lair (group `bounty_<uid>`, `Mob.home` leash) while
  the player is within the despawn range. The map draws a red cross per open lair.
- **Weather** (`src/world/weather.gd`, static): `state_at(hour)` hashes the 6-hour block with
  the seed; `now()` blends into a new state over an hour. Read by DayNight (tint), Mob (sight),
  `GameState.speed_mult` (mud for `wheels`), Hud (label) and `WeatherLayer` (CanvasLayer 4:
  rain streaks, fog rect, lightning flash + `thunder`). `Weather.forced` is the console override.

## Perishables, tolls, map fog, smugglers (v0.9.1)
- **Perish** (`src/economy/perish.gd`, static): goods with `perish_days`. A freshness map
  (good -> mean hour made) sits beside each store: `player.fresh`, a chest's `fresh`, a ground
  item's `made`. `GameState.add_cargo(g, n, made)` and `buy` merge into it; `store`/`take`/
  `pick_up` carry it; emptying a good erases it. `Perish.price` scales your sale price
  (`GameState.sell`, pedlars); `Perish.tick` (hourly) throws out lots past their age.
- **Tolls** (`src/economy/tolls.gd`, static): `WorldGen._bridge` records each deck in
  `w.bridges` and `w.bridge_tiles`; `_place_fords` (after towns) turns river water into `ford`
  tiles far from bridges (`w.fords`). `WorldModel.ground_speed` (tiles.json `speed`,
  `wheels_speed`) slows the player there. main: `_check_bridge_toll` each frame and the gate in
  `_update_town_presence`, both only on a real step (`_stepped`: not a teleport, respawn or
  load); not paying = `_turn_back` to last frame's position. `Tolls.pay/search/sneak_in` take
  the dice roll as an argument.
- **Fog** (`src/world/fog.gd`, static): `GameState.explored` (byte per chunk, saved deflated
  + base64). main reveals round the player twice a second and on teleport. `Fog.town_known`
  decides what the map draws, hovers and cycles; `overlay_image()` is drawn over the base map
  and roads, under the markers. `buy_map` from the Tavern tab.
- **Smugglers** (`src/economy/smugglers.gd`, static): `visits(tile, hours)` is a pure function
  of seed, night and fire tile (lit fires only); `near()` feeds main's `_update_smuggler` (one
  Node2D) and the E prompt; `PedlarWindow.open_smuggler`. Contraband goods (`contraband: true`)
  are skipped by `Market.create`; `fence` sells them in the Tavern tab (`player.fenced`).

## Saving
`user://save_1.json`: seed, player (incl. position), market stock, known prices, visited towns,
active quests, stats, structures, market events and clock (save v4); mined/regrowing tiles and
ground items (v6); price ages, standing and debts, town growth, plots and traders (v7); sites found and searched (v8); explored map, perishables' ages, maps bought (v9). F5 saves, F9 loads, autosave on entering a town, continue on
launch. Bump `SaveSystem.VERSION` and add to `_migrate()` when the format changes.

Slots: `user://save_N.json`, N = 1..`SaveSystem.MAX_SLOTS` (8). `SaveSystem.slot` / `save_path` is
the current one; `use_slot(n)` switches it, and every save, autosave and load goes there.
`latest_slot()` (newest file) is what Continue and a plain launch load; `free_slot()` is where a new
world goes. `slot_info(n)` feeds `SaveSlotsPanel` (title and Esc menu), which only picks a slot and
emits `picked`. Tests set `slot_prefix` so they never touch real saves.

## Art
`Visuals` and `TilePalette` look for PNGs by id (see ART_SPEC.md) and fall back to coloured
placeholders. `SpriteAnimator` uses a 3x4 walk sheet if present. PNGs load whether or not the
editor has imported them (Image.load_from_file fallback). Before exporting a build, open the
project in the editor once so PNGs are imported.

## Extension points (where future features plug in)
| Feature | Where |
|---|---|
| New town type, good, mob, biome, tile | data only, see ADDING_CONTENT.md |
| New quest type | `src/quests/templates/*.gd` + `quests.json` |
| New structure | data only (`structures.json`); a new behaviour = GameState Structures section + `main._interact_structure` |
| Gear and affixes | new `data/items.json` + `affixes.json`, inventory in GameState.player, hooks in Player.attack/take_damage |
| Town services (smith, stable) | another tab in TradeWindow |
| NPCs walking around towns | `Villager` children of TownNode (walk points in `town.layout.walk`) |
| New town building or clutter | a sprite + `visuals.json` fallback; `towns.houses` or a town type's `clutter` |
| New big prop / mineable thing | data only (`props.json`, a `"mine"` block) |
| World features (ruins, dungeons) | a new stage in `WorldGen.generate` + overrides/objects |
| Market events (shortages, festivals) | data only (`market_events.json`); a new kind of effect = `MarketEvents.apply_modifiers` + `Market.add_modifier` |
| Controller support | `Controls.BINDINGS` (add joypad events) |

## The sea (v0.12)
- **World gen**: `SeaGen.add` runs after `Sites.place`, from its own RNG. Islands are
  `WorldModel.isles` entries that `elevation()` blends in, so they're as pure as the rest of the
  terrain. Town harbours are `town.harbour` (planned once, cached) plus buildings appended to
  `town.layout.buildings`; `WorldGen.relayout_town` re-lays them after growth. Lanes live in
  `WorldModel.lanes` / `lanes_of` and are never saved.
- **What a port has** is `Harbour.level_for(town, band)`: flags jetty / harbour / shipyard /
  customs. `Ports.has(town_id, "customs")` reads it at the town's current band. The town window
  hides the Harbour, Shipyard, Warehouse and Customs tabs a port doesn't have.
- **Passage** is `Ports.book` -> `Events.voyage_booked` -> `VoyageWindow` (the card) ->
  `Ports.sail` (advances the clock, applies the card, customs) -> `Events.player_sailed` ->
  `main._on_sailed` (teleport to `Ports.quay_px`).
- **Ships** are `GameState.traders` entries with `"kind": "ship"`. `TradingHouse` asks `Fleet`
  for anything that differs (leg by sea, hold, upkeep, `leg_risk`, `self_mend`). State
  "moored" = in port with no route. A sinking calls `Ports.add_wreck`, which adds a runtime
  shipwreck site (`GameState.sea.wrecks`, re-registered on load, `Events.site_added`).
- **State**: `GameState.sea` (charts, sailed lanes, stabled animals, warehouses, bond, lights,
  cleared havens, claims, wrecks). Save v11.
