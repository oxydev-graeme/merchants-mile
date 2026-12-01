class_name MarketEvents
extends RefCounted
## Shortages, gluts, festivals and the like (data/market_events.json). Each morning a few new
## events may start in random towns (favouring towns near the player) and old ones end.
## An event changes one town's market while it runs: stock jumps once at the start
## (`stock_mult`), and production/consumption are modified every hour (`prod_mult`,
## `cons_mult`, `cons_add`) through Market.add_modifier.
##
## News travels: the player only hears of an event when they enter a town within
## `market_events.news_radius_tiles` of it (or are in one when it starts). Heard events show on
## the notice board, the map, the journal and the market rows.
##
## An event is a plain Dictionary (saves as JSON):
##   {"uid", "id", "town_id", "goods": [g], "start_day", "end_day"}

var active: Array = []      ## running events
var heard: Dictionary = {}  ## uid (String) -> true
var _next_uid: int = 1


# --- Queries -------------------------------------------------------------------

func def_of(ev: Dictionary) -> Dictionary:
	return Content.get_entry("market_events", str(ev.get("id", "")))


func events_in(town_id: String) -> Array:
	return active.filter(func(e): return e.town_id == town_id)


func is_heard(ev: Dictionary) -> bool:
	return heard.has(str(ev.uid))


func heard_events() -> Array:
	return active.filter(func(e): return is_heard(e))


## "dear" (sells high there), "cheap" (buy there) or "scarce", for a good in a town; "" if none.
func effect_on(town_id: String, g: String) -> String:
	for e in events_in(town_id):
		if e.goods.has(g):
			return str(def_of(e).get("effect", ""))
		if def_of(e).get("wants", {}).has(g):  # a foreign fleet buys these dear
			return "dear"
	return ""


func days_left(ev: Dictionary) -> int:
	return maxi(0, int(ev.end_day) - GameClock.day())


func headline(ev: Dictionary) -> String:
	return _fill(str(def_of(ev).get("headline", "{town}: {goods}")), ev)


func ended_text(ev: Dictionary) -> String:
	return _fill(str(def_of(ev).get("ended", "Things are back to normal in {town}.")), ev)


func _fill(text: String, ev: Dictionary) -> String:
	var names: Array = ev.goods.map(func(g): return str(Content.get_entry("goods", g).get("name", g)).to_lower())
	var goods: String = names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + names[-1]
	return text.replace("{town}", GameState.town_name(str(ev.town_id))).replace("{goods}", goods)


# --- Daily tick ----------------------------------------------------------------

## Called each morning (and once at the start of a new game).
func on_day(day: int, near_pos: Vector2, count_override: int = -1) -> void:
	for e in active.duplicate():
		if int(e.end_day) <= day:
			end_event(e)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, "market_events", day])
	var n := count_override
	if n < 0:
		n = 0
		for c in Content.cfg("market_events.daily_chances", [0.7, 0.3]):
			if rng.randf() < float(c):
				n += 1
	var cap := Content.cfg_i("market_events.max_active", 6)
	for i in n:
		if active.size() >= cap:
			break
		var ev := _roll(rng, day, near_pos)
		if not ev.is_empty():
			start_event(ev)


## Pick an event type and a town it fits, or {} if nothing fits this time.
func _roll(rng: RandomNumberGenerator, day: int, near_pos: Vector2) -> Dictionary:
	var w := GameState.world
	var busy := {}
	for e in active:
		busy[e.town_id] = true
	var near_r := Content.cfg_f("market_events.news_radius_tiles", 700.0) * 2.0 * w.tile_size
	var near_w := Content.cfg_f("market_events.near_player_weight", 3.0)
	for attempt in 6:
		var def := _weighted(rng, Content.all("market_events"), func(d): return float(d.get("weight", 1.0)))
		if def.is_empty():
			return {}
		var options: Array = []  # [town_id, goods]
		for t in w.towns:
			if busy.has(t.id):
				continue
			if def.has("town_types") and not def.town_types.has(str(t.type)):
				continue
			if def.has("port") and not Ports.has(str(t.id), str(def.port)):
				continue
			var goods := _goods_for(def, GameState.markets[t.id])
			if not goods.is_empty():
				options.append({"town": t, "goods": goods})
		if options.is_empty():
			continue
		var pick := _weighted(rng, options, func(o): return near_w if w.tile_center(o.town.tile).distance_to(near_pos) < near_r else 1.0)
		var goods: Array = pick.goods
		if not def.get("all_goods", false):
			goods = [goods[rng.randi() % goods.size()]]
		var days: Array = def.get("days", [3, 5])
		return {
			"uid": str(_next_uid), "id": str(def.id), "town_id": str(pick.town.id), "goods": goods,
			"start_day": day, "end_day": day + rng.randi_range(int(days[0]), int(days[-1])),
		}
	return {}


## Candidate goods of an event type that make sense in this market.
func _goods_for(def: Dictionary, m: Market) -> Array:
	var out: Array = []
	for g in def.get("goods", m.goods()):
		if not m.stock.has(g):
			continue
		match str(def.get("needs", "any")):
			"used":
				if float(m.consumption.get(g, 0.0)) <= 0.0:
					continue
			"made":
				if float(m.production.get(g, 0.0)) <= 0.0:
					continue
		out.append(g)
	return out


func _weighted(rng: RandomNumberGenerator, items: Array, weight: Callable) -> Dictionary:
	var total := 0.0
	for it in items:
		total += float(weight.call(it))
	if total <= 0.0:
		return {}
	var r := rng.randf() * total
	for it in items:
		r -= float(weight.call(it))
		if r <= 0.0:
			return it
	return items[-1]


# --- Start / end ---------------------------------------------------------------

func start_event(ev: Dictionary) -> void:
	_next_uid = maxi(_next_uid, int(ev.uid) + 1)
	active.append(ev)
	var m: Market = GameState.markets[ev.town_id]
	var sm := float(def_of(ev).get("stock_mult", 1.0))
	var add: Dictionary = def_of(ev).get("stock_add", {})
	for g in ev.goods:
		m.stock[g] = maxf(0.0, float(m.stock[g]) * sm) + float(add.get(g, 0.0)) * m.depth
	apply_modifiers()
	Events.market_event_started.emit(ev)


func end_event(ev: Dictionary) -> void:
	active.erase(ev)
	apply_modifiers()
	Events.market_event_ended.emit(ev)
	if is_heard(ev):
		Events.message.emit(ended_text(ev))
	heard.erase(str(ev.uid))


## Rebuild every market's modifiers from the running events.
func apply_modifiers() -> void:
	for m in GameState.markets.values():
		m.clear_modifiers()
	for e in active:
		var d := def_of(e)
		var m: Market = GameState.markets.get(e.town_id)
		if m == null:
			continue
		var add: Variant = d.get("cons_add", 0.0)
		for g in e.goods:
			var a := float(add.get(g, 0.0)) if typeof(add) == TYPE_DICTIONARY else float(add)
			m.add_modifier(g, float(d.get("prod_mult", 1.0)), float(d.get("cons_mult", 1.0)), a)
		var wants: Dictionary = d.get("wants", {})  # a foreign fleet buying local goods
		for g in wants:
			m.add_modifier(str(g), 1.0, 1.0, float(wants[g]))


# --- News ----------------------------------------------------------------------

## The player is in `town_id`: hear about every event within news range. Returns newly heard.
func hear_news_at(town_id: String) -> Array:
	var w := GameState.world
	var here: Dictionary = w.town_by_id.get(town_id, {})
	if here.is_empty():
		return []
	var r := Content.cfg_f("market_events.news_radius_tiles", 700.0)
	var fresh: Array = []
	for e in active:
		if is_heard(e):
			continue
		var t: Dictionary = w.town_by_id.get(e.town_id, {})
		if not t.is_empty() and Vector2(t.tile).distance_to(Vector2(here.tile)) <= r:
			heard[str(e.uid)] = true
			fresh.append(e)
	return fresh


# --- Save / load ---------------------------------------------------------------

func to_save() -> Dictionary:
	return {"active": active.duplicate(true), "heard": heard.keys(), "next_uid": _next_uid}


## Call after markets are rebuilt; modifiers are reapplied (stock was saved already changed).
func from_save(d: Dictionary) -> void:
	active = []
	heard = {}
	for e in d.get("active", []):
		if typeof(e) != TYPE_DICTIONARY or not Content.has("market_events", str(e.get("id", ""))):
			continue
		if not GameState.markets.has(str(e.get("town_id", ""))):
			continue
		active.append({
			"uid": str(e.get("uid", "0")), "id": str(e.id), "town_id": str(e.town_id),
			"goods": e.get("goods", []).map(func(g): return str(g)),
			"start_day": int(e.get("start_day", 1)), "end_day": int(e.get("end_day", 1)),
		})
	for u in d.get("heard", []):
		heard[str(u)] = true
	_next_uid = int(d.get("next_uid", 1))
	apply_modifiers()
