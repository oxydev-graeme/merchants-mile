class_name Prosperity
extends RefCounted
## Towns that grow and decline (GameState.growth: town_id -> {"p", "band", "supplied", "pending"}).
## Each town's prosperity `p` is nudged every morning by how well its wants were met the day
## before: the value of goods it consumes that anyone sold into its market (you, and your hired
## traders), against what it uses in a day, plus quests done for it. It also fades a little
## every day, so a town left alone drifts back to its starting size (never below it).
## Past the thresholds in config "growth" a town moves up or down one size band per day:
## TownLayout shows more (or fewer) houses and longer streets, its market makes and uses more,
## it posts more notices, and a big enough town opens a stable. The band is saved; the layout
## is regenerated from it (WorldGen.relayout_town). A town you are standing in waits until you
## leave before it changes, so nothing is built on top of you.

const NAMES_DEFAULT := ["hamlet", "village", "town", "city", "great city"]


static func _entry(town_id: String) -> Dictionary:
	if not GameState.growth.has(town_id):
		var t: Dictionary = GameState.world.town_by_id.get(town_id, {})
		GameState.growth[town_id] = {"p": 0.0, "band": TownLayout.start_band(t) if not t.is_empty() else 1, "supplied": 0.0}
	return GameState.growth[town_id]


static func band(town_id: String) -> int:
	var t: Dictionary = GameState.world.town_by_id.get(town_id, {})
	if t.is_empty():
		return 1
	return int(GameState.growth.get(town_id, {}).get("band", TownLayout.start_band(t)))


static func points(town_id: String) -> float:
	return float(GameState.growth.get(town_id, {}).get("p", 0.0))


static func band_name(b: int) -> String:
	var names: Array = Content.cfg("growth.band_names", NAMES_DEFAULT)
	return str(names[clampi(b, 0, names.size() - 1)])


static func size_name(town_id: String) -> String:
	return band_name(band(town_id))


## Bands grown above the town's starting size (0 for an untouched town).
static func grown(town_id: String) -> int:
	return band(town_id) - TownLayout.start_band(GameState.world.town_by_id[town_id])


## Production and consumption scale with size: a city that was a village eats like a city.
static func market_scale(town_id: String) -> float:
	return 1.0 + Content.cfg_f("growth.market_per_band", 0.25) * grown(town_id)


## Prosperity needed to reach the next band, or -1 at the largest.
static func next_threshold(town_id: String) -> float:
	var t: Dictionary = GameState.world.town_by_id[town_id]
	var th: Array = Content.cfg("growth.thresholds", [60, 160])
	var k := grown(town_id)
	if band(town_id) >= TownLayout.max_band(t) or k >= th.size():
		return -1.0
	return float(th[k])


## "a village (34 of 60 prosperity to grow into a town)".
static func summary(town_id: String) -> String:
	var nxt := next_threshold(town_id)
	var s := "a %s" % size_name(town_id)
	if nxt < 0.0:
		return s + " (as large as it gets)"
	return s + " (%d of %d prosperity to grow into a %s)" % [int(points(town_id)), int(nxt), band_name(band(town_id) + 1)]


## Goods sold into a town's market. Only what the town actually uses counts.
static func note_supply(town_id: String, good: String, qty: int) -> void:
	if GameState.world == null or not GameState.markets.has(town_id):
		return
	var m: Market = GameState.markets[town_id]
	if not m.is_consumer(good):
		return
	var e := _entry(town_id)
	e.supplied = float(e.get("supplied", 0.0)) + qty * float(Content.get_entry("goods", good).get("base_price", 1))


static func note_quest(town_id: String) -> void:
	if GameState.world == null or not GameState.world.town_by_id.has(town_id):
		return
	var e := _entry(town_id)
	e.p = float(e.p) + Content.cfg_f("growth.quest_points", 4.0)


## What a town uses in a day, in gold at base prices (the yardstick for "demand met").
static func daily_need(town_id: String) -> float:
	var m: Market = GameState.markets[town_id]
	var need := 0.0
	for g in m.goods():
		if m.is_consumer(g):
			need += m.consumption_now(g) / m.depth * float(Content.get_entry("goods", g).get("base_price", 1))  # per depth: a deeper market doesn't need more hauling to thrive
	return maxf(1.0, need)


## Each morning: score yesterday, fade, then grow or shrink one band where a threshold is crossed.
static func on_day() -> void:
	var gain := Content.cfg_f("growth.supply_gain", 10.0)
	var cap := Content.cfg_f("growth.supply_cap", 2.0)
	var decay := Content.cfg_f("growth.decay_per_day", 0.03)
	for t in GameState.world.towns:
		var e := _entry(t.id)
		var met := minf(cap, float(e.get("supplied", 0.0)) / daily_need(t.id))
		e.p = maxf(0.0, float(e.p) * (1.0 - decay) + met * gain)
		e.supplied = 0.0
		var want := target_band(t.id)
		if want != int(e.band):
			if GameState.current_town_id == t.id:
				e.pending = want
			else:
				set_band(t.id, want)


## The band the town's prosperity calls for, one step from where it is (with a little slack
## before shrinking, so a town on a threshold doesn't flicker).
static func target_band(town_id: String) -> int:
	var t: Dictionary = GameState.world.town_by_id[town_id]
	var b := band(town_id)
	var k := grown(town_id)
	var th: Array = Content.cfg("growth.thresholds", [60, 160])
	var p := points(town_id)
	if b < TownLayout.max_band(t) and k < th.size() and p >= float(th[k]):
		return b + 1
	if k > 0 and p < float(th[k - 1]) * (1.0 - Content.cfg_f("growth.shrink_slack", 0.2)):
		return b - 1
	return b


## Change a town's size band now: re-lay it out, rescale its market and tell the views.
static func set_band(town_id: String, b: int) -> void:
	var t: Dictionary = GameState.world.town_by_id[town_id]
	b = clampi(b, TownLayout.start_band(t), TownLayout.max_band(t))
	var e := _entry(town_id)
	var before := int(e.band)
	e.band = b
	e.erase("pending")
	var chunks := WorldGen.relayout_town(GameState.world, t, b)
	GameState.markets[town_id].scale = market_scale(town_id)
	Events.town_changed.emit(town_id)
	for c in chunks:
		Events.world_changed.emit(c * GameState.world.chunk_size)
	if b != before and GameState.visited.has(town_id):
		if b > before:
			Events.message.emit("Word is that %s has grown into a %s." % [GameState.town_name(town_id), band_name(b)])
		else:
			Events.message.emit("Word is that %s is shrinking: it's only a %s now." % [GameState.town_name(town_id), band_name(b)])


## The player left a town: apply a change that was waiting for them to go.
static func on_left_town(town_id: String) -> void:
	var e: Dictionary = GameState.growth.get(town_id, {})
	if e.has("pending"):
		set_band(town_id, int(e.pending))


## Bands to lay towns out at when a save is loaded.
static func saved_bands(growth: Dictionary) -> Dictionary:
	var out := {}
	for tid in growth:
		out[tid] = int(growth[tid].get("band", -1))
	return out
