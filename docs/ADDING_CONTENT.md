# Adding content

Everything below is data-only unless noted. After any change, run `tools/test.sh`.
Content is validated on load: a bad reference (a town type that consumes an unknown good, for
example) shows in the test output and the Godot debugger.

## A good: `data/goods.json`
```json
{ "id": "honey", "name": "Honey", "base_price": 20, "weight": 1, "color": "#e8b030" }
```
- `base_price` is the price at target stock; `weight` uses cargo space (capacity 60).
- Optional: `"target_stock": 30`, `"tradeable": false` (quest-only items like `parcel`).
- Then make some town type produce it and another consume it, or it'll be flat-priced everywhere.
- Icon: `art/icons/honey.png` (16x16), or a placeholder square in `color` is used.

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

## A biome: `data/biomes.json`
Order matters: the first entry whose `rule` matches wins, and the last entry is the fallback.
```json
{ "id": "tundra", "name": "Tundra", "tile": "snow", "rule": { "elev_min": 0.3, "moist_max": -0.1 },
  "danger": 1.2, "road_cost": 2.0, "scatter": [ { "tile": "rock", "density": 0.05 } ] }
```
- `rule` keys: `elev_min/max`, `moist_min/max` (noise values, roughly -1..1).
- `scatter`: tiles placed at random; object-layer tiles go on top of the ground.
- Preview the result: `godot --headless --path . res://tools/world_preview.tscn -- --seed=777 --out=/abs/path.png`.

## A tile: `data/tiles.json`
```json
{ "id": "snow", "name": "Snow", "color": "#e6ecf0", "walkable": true, "pattern": "speckle" }
```
- `"layer": "object"` makes it a transparent overlay (trees, rocks); otherwise it's ground.
- `pattern` (placeholder only): `speckle`, `waves`, `blades`, `flowers`, `tree`, `rock`,
  `planks`, `cobble`.
- `road`, `bridge` and `town_floor` are required by the generator.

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

## Tuning: `data/config.json`
World size and town density, day length, player speed/stamina/cargo, economy curve, mob
rates. Each key is read where it's used (`Content.cfg("section.key", default)`).

## Art
Drop PNGs at the paths in `docs/ART_SPEC.md`. Nothing else is needed. To commission more from
Codex, see `docs/ART_PIPELINE.md`.
