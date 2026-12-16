class_name Smugglers
extends RefCounted
## Smugglers at camps: after dusk, a smuggler may come to one of your lit campfires and sell
## contraband (goods with "contraband": true: brandy, silk, tobacco) cheap. Markets won't touch
## contraband; tavern keepers buy it under the counter (`fence`), at the good's base price times
## its "fence" multiplier for the town type, up to `smugglers.fence_per_day` units per town a day.
## Toll keepers and the watch seize it (Tolls.search), so the back way (fords, the fields) is
## where it pays.
##
## Whether a smuggler visits a fire on a night is a pure function of the seed, the night and
## the fire's tile (`smugglers.chance`); they turn up a little after dusk and leave at dawn,
## and only while the fire burns. A "night" is numbered by the day it began on. What you've
## bought from each visit is kept in memory for that night only (like Pedlars).

static var _sold: Dictionary = {}    ## "x,y:night" -> {good: qty sold to you}
static var _bought: Dictionary = {}  ## "x,y:night" -> units bought from you
static var forced := false            ## console: a smuggler comes to every lit fire at night


static func reset() -> void:
	_sold.clear()
	_bought.clear()
	forced = false


## The night in progress at game hour `hours` (numbered by the day 0.. it began), or -1 by day.
static func night_of(hours: float) -> int:
	var h := fposmod(hours, 24.0)
	var dusk := float(Content.cfg("time.dusk", [18, 20])[1])
	var dawn := float(Content.cfg("time.dawn", [5, 7])[0])
	if h >= dusk:
		return floori(hours / 24.0)
	if h < dawn:
		return floori(hours / 24.0) - 1
	return -1


static func _key(t: Vector2i, night: int) -> String:
	return "%d,%d:%d" % [t.x, t.y, night]


static func _hash(t: Vector2i, night: int, salt: int) -> float:
	return WorldModel.hash2(t.x * 31 + night, t.y * 17 - night, GameState.world.world_seed + salt)


## True if a smuggler is sitting at the campfire on tile `t` at game hour `hours`.
static func visits(t: Vector2i, hours: float) -> bool:
	var night := night_of(hours)
	if night < 0 or not GameState.structures.has(t):
		return false
	if not GameState.structure_def(t).has("safe_radius") or float(GameState.structure_at(t).get("lit_until", -1.0)) <= hours:
		return false
	if forced:
		return true
	if _hash(t, night, 501) >= Content.cfg_f("smugglers.chance", 0.55):
		return false
	var arr: Array = Content.cfg("smugglers.arrive_hours", [0, 3])
	var dusk := float(Content.cfg("time.dusk", [18, 20])[1])
	var arrives := night * 24.0 + dusk + lerpf(float(arr[0]), float(arr[1]), _hash(t, night, 502))
	return hours >= arrives


## The smuggler at a fire near `pos` (within `reach_tiles`): {"tile", "night", "pos"} or {}.
static func near(pos: Vector2, reach_tiles: float, hours: float = -1.0) -> Dictionary:
	if hours < 0.0:
		hours = GameClock.total_hours
	var w := GameState.world
	for t in GameState.fire_tiles():
		var c := w.tile_center(t)
		if c.distance_to(pos) <= reach_tiles * w.tile_size and visits(t, hours):
			return {"tile": t, "night": night_of(hours), "pos": c + Vector2(-22, 6)}
	return {}


static func name_of(t: Vector2i, night: int) -> String:
	var names: Array = Content.single("names").get("smuggler_names", ["Crowe"])
	return str(names[int(_hash(t, night, 503) * names.size()) % names.size()])


static func contraband() -> Array:
	return Content.ids("goods").filter(func(g): return Content.get_entry("goods", g).get("contraband", false))


## What tonight's smuggler at `t` carries: {good: {"qty", "price"}}.
static func stock(t: Vector2i, night: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, "smuggler", t.x, t.y, night])
	var pool := contraband()
	var out := {}
	var sold: Dictionary = _sold.get(_key(t, night), {})
	var qty: Array = Content.cfg("smugglers.qty", [3, 8])
	var pr: Array = Content.cfg("smugglers.price", [0.55, 0.75])
	for i in mini(Content.cfg_i("smugglers.goods", 2), pool.size()):
		var g: String = pool.pop_at(rng.randi() % pool.size())
		var n := rng.randi_range(int(qty[0]), int(qty[1])) - int(sold.get(g, 0))
		var p := maxi(1, roundi(float(Content.get_entry("goods", g).base_price) * rng.randf_range(float(pr[0]), float(pr[1]))))
		if n > 0:
			out[g] = {"qty": n, "price": p}
	return out


## What the smuggler gives for a unit of your contraband (they'll take it off your hands cheap).
static func offer(g: String) -> int:
	return maxi(1, floori(float(Content.get_entry("goods", g).base_price) * Content.cfg_f("smugglers.buys_at", 0.45)))


## You buy one unit. Returns a message ("" on success).
static func buy_from(t: Vector2i, night: int, g: String) -> String:
	var s := stock(t, night)
	if not s.has(g):
		return "Sold out of that."
	var p := int(s[g].price)
	if GameState.gold() < p:
		return "You can't afford it."
	if GameState.add_cargo(g, 1) < 1:
		return "Your pack is full."
	GameState.add_gold(-p, "Camp purchase", "", g, 1)
	var k := _key(t, night)
	var sold: Dictionary = _sold.get(k, {})
	sold[g] = int(sold.get(g, 0)) + 1
	_sold[k] = sold
	GameState.stats.smuggled = int(GameState.stats.get("smuggled", 0)) + 1
	Sfx.play("coin")
	return ""


## You sell one unit of contraband back. Returns a message ("" on success).
static func sell_to(t: Vector2i, night: int, g: String) -> String:
	if not Content.get_entry("goods", g).get("contraband", false):
		return "Only the goods they deal in."
	if GameState.cargo_qty(g) < 1:
		return "You have none."
	var k := _key(t, night)
	if int(_bought.get(k, 0)) >= 20:
		return "They won't carry any more."
	GameState.remove_cargo(g, 1)
	GameState.add_gold(offer(g), "Camp sale", "", g, 1)
	_bought[k] = int(_bought.get(k, 0)) + 1
	Sfx.play("coin")
	return ""


# --- Fencing in town taverns ------------------------------------------------------------

## What a tavern keeper here pays for one unit of contraband `g` today.
static func fence_price(town_id: String, g: String) -> int:
	var e := Content.get_entry("goods", g)
	var tt := str(GameState.world.town_by_id.get(town_id, {}).get("type", ""))
	var mult := float(e.get("fence", {}).get(tt, 1.0))
	var j := Content.cfg_f("smugglers.fence_jitter", 0.1)
	var wobble := 1.0 + (WorldModel.hash2(hash(town_id), GameClock.day(), GameState.world.world_seed + hash(g)) - 0.5) * 2.0 * j
	return maxi(1, roundi(float(e.base_price) * mult * wobble))


static func _fenced() -> Dictionary:
	if not GameState.player.has("fenced"):
		GameState.player["fenced"] = {}
	return GameState.player.fenced


## Units the keeper here will still take today.
static func fence_left(town_id: String) -> int:
	var f: Dictionary = _fenced().get(town_id, {})
	var used := int(f.get("n", 0)) if int(f.get("day", -1)) == GameClock.day() else 0
	return maxi(0, Content.cfg_i("smugglers.fence_per_day", 12) - used)


## Sell up to `qty` units of contraband `g` under the counter. Returns units sold.
static func fence(town_id: String, g: String, qty: int) -> int:
	if not Content.get_entry("goods", g).get("contraband", false):
		return 0
	var n := mini(qty, mini(GameState.cargo_qty(g), fence_left(town_id)))
	if n <= 0:
		return 0
	var p := fence_price(town_id, g)
	GameState.remove_cargo(g, n)
	GameState.add_gold(p * n, "Tavern sale", town_id, g, n)
	var f: Dictionary = _fenced().get(town_id, {})
	if int(f.get("day", -1)) != GameClock.day():
		f = {"day": GameClock.day(), "n": 0}
	f.n = int(f.n) + n
	_fenced()[town_id] = f
	GameState.stats.fenced = int(GameState.stats.get("fenced", 0)) + p * n
	Sfx.play("coin")
	return n
