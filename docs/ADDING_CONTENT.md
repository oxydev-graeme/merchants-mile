# Adding content

Everything below is data-only unless noted. After any change, run `tools/test.sh`.
Content is validated on load: a bad reference (a town type that consumes an unknown good, for
example) shows in the test output and the Godot debugger.

## A good: `data/goods.json`
```json
{ "id": "honey", "name": "Honey", "base_price": 20, "weight": 1, "color": "#e8b030",
  "desc": "Combs and jars from the hill apiaries. Sweet, light and always wanted." }
```
- `base_price` is the price at target stock; `weight` uses cargo space (capacity 60).
- Optional: `"target_stock": 30`, `"tradeable": false` (quest-only items like `parcel`).
- Optional: `"perish_days": 4`: it loses value in the pack and is thrown out at that age
  (floor in config "perish").
- Optional: `"contraband": true` with `"fence": {town_type: mult}`: never in markets; smugglers
  sell it at camps, taverns buy it at base price x mult; toll keepers seize it.
- Then make some town type produce it and another consume it, or it'll be flat-priced everywhere.
- `desc`: one or two sentences shown in the Pack (inventory) window.
- Icon: `art/icons/honey.png` (16x16), or a placeholder square in `color` is used.
- Pack sprite: `art/items/honey.png` (32x32), or the icon is shown at 4x.

## A town type: `data/town_types.json`
```json
{ "id": "apiary", "name": "Apiary village", "rarity": 0.7,
  "biome_weights": { "grassland": 3, "forest": 1 },
  "produces": { "honey": 6, "wax": 3 },
  "consumes": { "grain": 4, "tools": 1 } }
```
- `produces`/`consumes` are units per game day. A producer's price sits well below base, a
  consumer's well above. Numbers between 2 and 10 work.
- `biome_weights`: where it can appear. `"coastal": true` restricts it to towns near the sea.
- `rarity` scales how often it's picked. The generator also favours variety.
- The town name comes from `names.json` (prefix + suffix).

## A mob: `data/mobs.json`
```json
{ "id": "bandit", "name": "Bandit", "active": "night", "spawn_weight": 2,
  "biomes": ["grassland", "forest"],
  "hp": 35, "speed": 60, "damage": 10, "attack_cooldown": 1.0, "reach": 14,
  "sight_day": 0, "sight_night": 120, "give_up_seconds": 3.0,
  "color": "#704050", "size": [12, 16],
  "drops": [ { "good": "cloth", "qty": 1, "chance": 0.4 } ] }
```
- `active`: `day`, `night` or `always`. Night mobs fade away at dawn.
- Keep `speed` below the player's sprint (64 x 1.75 = 112) so escape stays possible. Faster mobs
  should hit weakly or give up quickly.
- Art: `art/sprites/bandit.png` (+ optional `bandit_walk.png`).

## A pack animal or cart: `data/transports.json`
```json
{ "id": "donkey", "name": "Donkey", "price": 150, "capacity": 30,
  "road_speed": 1.0, "offroad_speed": 1.0,
  "description": "Small, stubborn, cheap.",
  "sold_by": ["farming_village"], "color": "#7a6a5a", "size": [12, 11] }
```
- `capacity` is added to the on-foot capacity (`player.cargo_capacity`, 60).
- `road_speed`/`offroad_speed` multiply walking speed on roads/bridges/plazas and elsewhere.
  Keep `offroad_speed x 112` (sprint) above most mob speeds or night trips off-road get deadly.
- `sold_by` lists town types with a stable that sells it. One transport at a time; buying
  another trades the old one in at `transport.resale_fraction` (config).
- Art: `art/sprites/<id>.png`, optional `<id>_walk.png`; else a `color`/`size` placeholder.

## A structure (base building): `data/structures.json`
```json
{ "id": "watchtower", "name": "Watchtower", "cost": { "timber": 6, "stone": 2 },
  "solid": true, "description": "Shown in the build menu.",
  "color": "#7a5532", "size": [16, 28], "map_color": "#c98a4a" }
```
- `cost`: goods taken from cargo (validated). Dismantling refunds half, rounded down.
- `solid`: blocks the player and mobs (one tile). `allow_on_road`: may sit on roads (campfire).
- Behaviour comes from optional fields, any combination:
  - `storage`: weight it holds (a chest; E opens it; survives death).
  - `fuel_good`, `start_fuel_hours`, `hours_per_fuel`, `max_fuel_hours`: burns fuel (E feeds it).
  - `safe_radius` (tiles, needs fuel fields): while lit, mobs stay out and don't spawn nearby.
  - `light_radius` (px): a light that follows the fuel.
  - `rest`: E sleeps until morning if a lit fire covers it and lasts the night.
  - `workshop`: makes goods while you're away (E opens it). A recipe:
    `{"inputs": {"iron_ore": 2, "timber": 1}, "output": "tools", "qty": 1, "hours": 8, "cap": 12, "hold": 6}`
    (`cap` = output units it holds before it stops; `hold` = batches of inputs it takes). Every
    workshop can also go on a town plot (Workshop tab, Honoured only). Keep the margin at base
    prices near zero so workshops feed trading instead of replacing it.
- `map_color`: show it on the map. Art: `art/sprites/<id>.png` (+ `<id>_out.png` for an unlit fire).
- A new *kind* of behaviour goes in `GameState` (Structures section) and `main._interact_structure`.

## A market event: `data/market_events.json`
```json
{ "id": "wedding", "name": "Wedding", "weight": 1, "effect": "dear",
  "goods": ["wine", "cloth"], "all_goods": true, "town_types": ["market_city"],
  "days": [2, 3], "cons_add": { "wine": 8, "cloth": 4 }, "stock_mult": 0.6,
  "headline": "A lord's wedding in {town}: they want {goods}.",
  "ended": "The wedding in {town} is over." }
```
- `goods`: candidates. `needs`: `used` (the town consumes it), `made` (it produces it) or `any`.
  `all_goods: true` applies to every candidate that fits; otherwise one is picked.
- Effects while it runs: `prod_mult`, `cons_mult` (multiply the town's rates), `cons_add`
  (units per day, a number or `{good: n}`; works where the town normally uses none).
  `stock_mult` hits stock once at the start.
- `effect`: `dear` (sells high there), `cheap` (buy there) or `scarce`. UI only.
- `weight`: how often it's picked; `town_types` limits where. `{town}`/`{goods}` fill the text.
- Global tuning: `market_events` in config.json (daily chances, cap, news radius).
- Try it: `tools/shot.sh wedding --event=wedding --open=notices` (or `--event=id@I` for town I).

## A biome: `data/biomes.json`
Order matters: the first entry whose `rule` matches wins, and the last entry is the fallback.
```json
{ "id": "tundra", "name": "Tundra", "tile": "snow", "rule": { "elev_min": 0.3, "moist_max": -0.1 },
  "danger": 1.2, "road_cost": 2.0, "scatter": [ { "tile": "rock", "density": 0.05 } ] }
```
- `rule` keys: `elev_min/max`, `moist_min/max` (noise values, roughly -1..1).
- `scatter`: tiles placed at random; object-layer tiles go on top of the ground.
- Preview the result: `godot --headless --path . res://tools/world_preview.tscn -- --seed=777 --out=/abs/path.png`.

## A big prop (large tree, boulder, crag): `data/props.json`
```json
{ "id": "willow", "name": "Willow", "size": [32, 40], "variants": 3, "footprint": [1, 1],
  "color": "#3f6a3a", "shape": "tree", "fade": true, "collider": [10, 7] }
```
`size` is one variant; art is `art/sprites/<id>.png`, a strip of `variants` frames (else a
greybox silhouette from `shape`: tree, pine, boulder, crag). `footprint` (tiles, at most 2x2)
blocks walking; `collider` (px) is a smaller physics box at the base, else the footprint. `fade`
makes it see-through when you walk behind it. `any_ground` lets it stand on unwalkable ground
(crags on mountains). Add a `"mine"` block (below) to make it mineable. Then place it from a
biome: `"props": [ { "id": "willow", "density": 0.3, "clump": 0.8 } ]` (density is per 3x3 block;
`clump` 0..1 groups it into thickets with bare ground between).

## Something mineable
Any object tile (`tiles.json`) or prop can take a `"mine"` block:
`{ "tool": "pickaxe", "hits": 3, "yield": { "stone": [1, 2] }, "chance": { "iron_ore": [0.15, 1, 1] } }`
(`yield` = [min, max] always; `chance` = [probability, min, max]). The tool is a good id the
player must carry. Optional text and sound: `"verb"` (prompt, default "mine"), `"done"` (default
"break"; trees use "fell") and `"material"` (default "stone"; "wood" plays `chop` / `timber_fall`).
Trees: `{ "tool": "axe", "hits": 6, "yield": { "timber": [2, 4] }, "verb": "chop", "done": "fell", "material": "wood" }`.
Yields land on the ground and fly to the player (`config.json` "pickup").

## Something forageable (bushes, herbs, mushrooms)
An object tile with a no-tool mine block that regrows, plus a "bare" tile shown meanwhile:
```json
{ "id": "berry_bush", "layer": "object", "name": "Berry bush", "color": "#3d7a34", "walkable": false, "pattern": "bush",
  "mine": { "tool": "", "hits": 1, "yield": { "berries": [2, 4] }, "verb": "pick", "done": "pick",
            "material": "leaf", "regrow_hours": 72, "bare": "berry_bush_bare" } },
{ "id": "berry_bush_bare", "layer": "object", "name": "Picked bush", "color": "#3d7a34", "walkable": false, "pattern": "bush_bare" }
```
Then scatter it from a biome. **Append new scatter rules at the end of a biome's list**: the
first roll that hits wins, so appending only fills empty tiles and existing worlds keep their
trees and rocks where they were.

## Town look: `town_types.json` "size" and "clutter", config "towns"
`size` 1..3 sets the square, street length and building count; `clutter` lists the small
sprites dropped by doors (barrel, crates, bench, planter, haybale). New house sprites go in
config `towns.houses`. Building art sizes come from the PNGs, so a bigger house just works.

## A tile: `data/tiles.json`
```json
{ "id": "snow", "name": "Snow", "color": "#e6ecf0", "walkable": true, "pattern": "speckle" }
```
- `"layer": "object"` makes it a transparent overlay (trees, rocks); otherwise it's ground.
- `pattern` (placeholder only): `speckle`, `waves`, `blades`, `flowers`, `tree`, `rock`,
  `planks`, `cobble`.
- `road`, `bridge` and `town_floor` are required by the generator.
- `"blend": N` (ground only) gives it soft edges: where it touches ground with a lower `blend`,
  it spills over the border. Priorities must be unique; leave `blend` out to keep hard edges
  (bridges do). Current order, low to high: deep water, water, mountain, town square, swamp,
  bog water, sand, desert sand, hills, forest floor, grass, road. Depth, wobble, inner-corner
  fillet and the dithered rim are tuned in `config.json` "blend".

## A quest type (code + data)
1. `src/quests/templates/bounty_quest.gd`:
```gdscript
extends QuestTemplate

func generate(ctx: Dictionary) -> Dictionary:
	var rng: RandomNumberGenerator = ctx.rng
	var n := rng.randi_range(3, 6)
	return {"title": "Cull %d ghouls" % n, "reward_gold": n * 15, "duration_hours": 72,
		"data": {"mob": "ghoul", "need": n, "have": 0}}

func on_event(q: Dictionary, event: String, args: Dictionary) -> void:
	if event == "mob_killed" and args.mob_id == q.data.mob:
		q.data.have += 1

func can_complete(q: Dictionary, town_id: String) -> bool:
	return town_id == q.town_id and int(q.data.have) >= int(q.data.need)

func describe(q: Dictionary) -> String:
	return "Kill %d %ss (%d so far), then return." % [q.data.need, q.data.mob, q.data.have]
```
2. `data/quests.json`: `{ "id": "bounty", "name": "Bounty", "script": "res://src/quests/templates/bounty_quest.gd", "weight": 1, "params": {} }`
3. Add a test in `tests/test_runner.gd` (copy `test_quests_supply`).

Events available in `on_event`: `mob_killed {mob_id, position}`, `entered_town {town_id}`,
`trade {town_id, good, qty, total, is_buy}`, `player_died {}`. To add more, emit from
`Events` and forward in `GameState._ready`.

## Reputation, growing towns, traders: `data/config.json`
- `standing.ranks`: name, points, `spread_cut`, `credit`, `reward_mult` per rank (four ranks; the
  code names Known/Trusted/Honoured by index 1/2/3). Trade points: `trade_cap_per_day`, `trade_scale`.
- `growth`: `band_names`, `thresholds` (prosperity above the starting size for +1, +2 bands),
  `decay_per_day`, `supply_gain`, `market_per_band`, `stable_band`. A town type's `size` is its
  starting band; it can grow `bands_up` bands, to at most `top_band`.
- `traders`: fees, wages, risk, speed, capacity. `knowledge`: when a price counts as stale.
- `weather`: `block_hours`, `chances` per state, `mud_slow` (wheeled transports off-road in rain).
  The states themselves (rain, darkening, fog, creature sight) are in `Weather.STATES`.
- `sites`: `count`, `spacing_tiles`. Bounty tuning is in quests.json `bounty.params`.

## A ship: `data/ships.json`
`{ "id", "name", "price", "hold", "speed" (tiles/h), "crew" (gold/day), "mooring" (gold/day),
"coastal_only" (true: coastal lanes only), "moor": "customs" (only port cities), "fish_per_day"
(a smack that fishes while moored), "sprite" (moored sprite id), "description" }`. Prices and
upkeep should come out of `tools/route_sim.sh --fleet`: payback 20-30 days on a good loop, a lazy
route losing money.

## Ports and island towns: `town_types.json`
`"harbour": true` marks a harbour-town type (placed by SeaGen, never by the main pass: give it
`"rarity": 0`); `"island": true` an island-port type. Both need `"coastal": true`. Goods only
islands make: give them `"island": true` and a low `target_stock`; foreign goods (`"foreign": true`)
come in only with the merchant fleet event (`"stock_add"`). Sea tuning lives in config "sea".
Market events can filter by `"port": "harbour"|"customs"`, add stock with `"stock_add"`, raise
demand with `"wants"` and shut a harbour with `"closes_harbour": true`.

## Places of interest: `data/sites.json`
`{"id", "name", "weight", "biomes": [...] or "near_road": true, "size", "color", "map_color",
"action": "search" | "pray", "loot": {good: [min, max]}, "chance": {good: [p, min, max]},
"gold": [min, max], "cargo": [kinds min, max] + "cargo_qty": [min, max] (random trade goods),
"night_wakes": [mob, n], "light": colour, "desc"}`. Art: `art/sprites/<id>.png`, optionally
`<id>_searched.png`. Count and spacing: config "sites". Placed from their own RNG, so adding one
never moves towns or roads (it can move other sites).

A forageable that only opens at night: add `"night_only": true` to its `mine` block; a `glow`
colour on the tile makes it shine in the dark.

## Tuning: `data/config.json`
World size and town density, day length, player speed/stamina/cargo, economy curve, mob
rates. Each key is read where it's used (`Content.cfg("section.key", default)`).

## Art
Drop PNGs at the paths in `docs/ART_SPEC.md`. Nothing else is needed. To commission more from
Codex, see `docs/ART_PIPELINE.md`.
