class_name TradingHouse
extends RefCounted
## Hired traders (GameState.traders): the late game. Hire one in a town where you are Trusted,
## give them a route of two to four towns (what to buy at each stop and the most to pay) and a
## stake of your gold. They walk the roads between the stops (shortest way along the road
## network), and at each stop sell what they carry, buy that stop's good, note the prices (so
## your knowledge of those towns stays fresh) and send everything above their stake home to you.
## They trade through the real markets, so they move prices and feed a town's prosperity.
## Night is dangerous: each leg that runs through the dark risks the cargo, less with a guard.
## They draw a daily wage (and the guard's) from their stake, or from your purse if it runs dry.
## Tuning in config.json "traders".
##
## A trader is a plain Dictionary (saved as JSON):
##   {"id", "name", "route": [{"town", "buy" (good or ""), "max" (price)}], "stop" (index of the
##    stop they're at or heading for), "state" ("rest" or "road"), "from", "to", "depart",
##    "arrive" (GameClock hours), "stake", "capital", "cargo": {g: qty}, "paid": {g: gold},
##    "guard", "profit", "losses", "hired", "trips", "log": [lines]}

static var _paths: Dictionary = {}  ## "a>b" -> {"towns": [...], "points": [Vector2 tiles], "length": tiles}


static func reset() -> void:
	_paths.clear()


static func load_traders(list: Array) -> Array:
	reset()
	var out: Array = []
	for e in list:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var ok := true
		for s in e.get("route", []):
			ok = ok and GameState.world.town_by_id.has(str(s.get("town", "")))
		if not ok or e.get("route", []).size() < 2:
			continue
		var tr: Dictionary = e.duplicate(true)
		for k in ["id", "stop", "stake", "capital", "profit", "losses", "trips"]:
			tr[k] = int(tr.get(k, 0))
		for k in ["depart", "arrive", "hired"]:
			tr[k] = float(tr.get(k, 0.0))
		var cg := {}
		for g in tr.get("cargo", {}):
			if Content.has("goods", str(g)):
				cg[str(g)] = int(tr.cargo[g])
		tr.cargo = cg
		for s in tr.route:
			s.max = int(s.get("max", 0))
		out.append(tr)
	return out


# --- Roads ----------------------------------------------------------------------

## The shortest way by road from town a to town b: {"towns", "points" (tiles), "length" (tiles)},
## or {} if they aren't connected.
static func path(a: String, b: String) -> Dictionary:
	var key := "%s>%s" % [a, b]
	if _paths.has(key):
		return _paths[key]
	var w := GameState.world
	var adj := {}  # town -> [[other, road, forward]]
	for r in w.roads:
		adj[r.a] = adj.get(r.a, []) + [[r.b, r, true]]
		adj[r.b] = adj.get(r.b, []) + [[r.a, r, false]]
	var dist := {a: 0.0}
	var prev := {}
	var open: Array = [a]
	var done := {}
	while not open.is_empty():
		open.sort_custom(func(x, y): return float(dist[x]) < float(dist[y]))
		var u: String = open.pop_front()
		if u == b:
			break
		if done.has(u):
			continue
		done[u] = true
		for e in adj.get(u, []):
			var v: String = e[0]
			var d := float(dist[u]) + Pedlars._road_len(e[1].get("points", []))
			if not dist.has(v) or d < float(dist[v]):
				dist[v] = d
				prev[v] = [u, e[1], e[2]]
				open.append(v)
	if not dist.has(b) or a == b:
		_paths[key] = {}
		return {}
	var towns: Array = [b]
	var pts: Array = []
	var at := b
	while at != a:
		var pv: Array = prev[at]
		var seg: Array = pv[1].get("points", []).duplicate()
		if not pv[2]:
			seg.reverse()
		pts = seg + pts.slice(1) if not pts.is_empty() else seg
		at = pv[0]
		towns.push_front(at)
	var out := {"towns": towns, "points": pts.map(func(p): return Vector2(p)), "length": float(dist[b])}
	_paths[key] = out
	return out


static func travel_hours(a: String, b: String) -> float:
	return float(path(a, b).get("length", 0.0)) / maxf(1.0, Content.cfg_f("traders.speed_tiles_per_hour", 36.0))


# --- Hiring ---------------------------------------------------------------------

static func hire_fee() -> int:
	return Content.cfg_i("traders.hire_fee", 120)


static func wage(guard: bool) -> int:
	return Content.cfg_i("traders.wage_per_day", 4) + (Content.cfg_i("traders.guard_per_day", 3) if guard else 0)


static func can_hire_in(town_id: String) -> String:
	if not Standing.is_at_least(town_id, Standing.TRUSTED):
		return "Only a trader Trusted in %s can hire people here." % GameState.town_name(town_id)
	if GameState.traders.size() >= Content.cfg_i("traders.max", 6):
		return "Your trading house is as big as you can manage."
	return ""


## Why this route won't do, or "". route: [{"town", "buy", "max"}], starting where you hire.
static func route_problem(route: Array) -> String:
	if route.size() < 2 or route.size() > Content.cfg_i("traders.max_stops", 4):
		return "A route needs two to %d stops." % Content.cfg_i("traders.max_stops", 4)
	var any_buy := false
	for i in route.size():
		var s: Dictionary = route[i]
		var nxt: Dictionary = route[(i + 1) % route.size()]
		if str(s.town) == str(nxt.town):
			return "Two stops in a row are the same town."
		if path(str(s.town), str(nxt.town)).is_empty():
			return "No road joins %s and %s." % [GameState.town_name(str(s.town)), GameState.town_name(str(nxt.town))]
		if str(s.get("buy", "")) != "":
			any_buy = true
			if int(s.get("max", 0)) <= 0:
				return "Give a top price for the %s at %s." % [str(Content.get_entry("goods", str(s.buy)).get("name", "")).to_lower(), GameState.town_name(str(s.town))]
	if not any_buy:
		return "Tell them to buy something somewhere."
	return ""


## Hire a trader here. Returns "" or why not.
static func hire(town_id: String, route: Array, stake: int, guard: bool) -> String:
	var why := can_hire_in(town_id)
	if why == "":
		why = route_problem(route)
	if why == "" and str(route[0].town) != town_id:
		why = "The route has to start here."
	if why == "" and stake < Content.cfg_i("traders.min_stake", 50):
		why = "Give them at least %d gold to trade with." % Content.cfg_i("traders.min_stake", 50)
	if why == "" and GameState.gold() < stake + hire_fee():
		why = "You need %d gold: %d to hire and %d to trade with." % [stake + hire_fee(), hire_fee(), stake]
	if why != "":
		return why
	GameState.add_gold(-(stake + hire_fee()))
	var next_id := 1
	for t in GameState.traders:
		next_id = maxi(next_id, int(t.id) + 1)
	var names: Array = Content.single("names").get("trader_names", Content.single("names").get("pedlar_names", ["Wat"]))
	var tr := {
		"id": next_id, "name": str(names[(next_id * 5 + GameState.world.world_seed) % names.size()]),
		"route": route.map(func(s): return {"town": str(s.town), "buy": str(s.get("buy", "")), "max": int(s.get("max", 0))}),
		"stop": 0, "state": "rest", "from": town_id, "to": town_id,
		"depart": GameClock.total_hours + Content.cfg_f("traders.rest_hours", 2.0), "arrive": GameClock.total_hours,
		"stake": stake, "capital": stake, "cargo": {}, "paid": {}, "guard": guard,
		"profit": 0, "losses": 0, "hired": GameClock.total_hours, "trips": 0, "log": [],
	}
	GameState.traders.append(tr)
	_trade_at(tr, town_id)
	GameState.stats.traders_hired = int(GameState.stats.get("traders_hired", 0)) + 1
	Events.traders_changed.emit()
	Events.message.emit("%s joins your trading house." % tr.name)
	return ""


## Let a trader go: their stake comes back. Resting in a town, they sell up first; on the road,
## the cargo is theirs to keep. Returns the gold you got back.
static func dismiss(tr: Dictionary) -> int:
	if str(tr.state) == "rest":
		_sell_all(tr, str(tr.from), "")
	var back := maxi(0, int(tr.capital))
	GameState.add_gold(back)
	GameState.traders.erase(tr)
	Events.traders_changed.emit()
	Events.message.emit("%s leaves your service and hands back %d gold." % [tr.name, back])
	return back


# --- The clock ------------------------------------------------------------------

## Hourly: everyone moves on (several stops at once after a long sleep).
static func tick(now: float = GameClock.total_hours) -> void:
	for tr in GameState.traders.duplicate():
		for _i in 32:
			if str(tr.state) == "rest" and now >= float(tr.depart):
				_depart(tr)
			elif str(tr.state) == "road" and now >= float(tr.arrive):
				_arrive(tr)
			else:
				break


## Each morning: wages. From the stake first, then your purse; with neither, they quit.
static func on_day() -> void:
	for tr in GameState.traders.duplicate():
		var w := wage(bool(tr.guard))
		if int(tr.capital) >= w:
			tr.capital = int(tr.capital) - w
		elif GameState.gold() >= w:
			GameState.add_gold(-w)
		else:
			_note(tr, "Quit: unpaid.")
			GameState.traders.erase(tr)
			Events.message.emit("%s quits: there was no money for wages." % tr.name)
			Events.traders_changed.emit()


static func _depart(tr: Dictionary) -> void:
	var n: int = tr.route.size()
	var here := str(tr.route[int(tr.stop)].town)
	var nxt := (int(tr.stop) + 1) % n
	var there := str(tr.route[nxt].town)
	tr.from = here
	tr.to = there
	tr.stop = nxt
	tr.state = "road"
	tr.arrive = float(tr.depart) + travel_hours(here, there)


static func _arrive(tr: Dictionary) -> void:
	var town := str(tr.to)
	tr.trips = int(tr.trips) + 1
	_risk(tr)
	_trade_at(tr, town)
	tr.state = "rest"
	tr.from = town
	tr.depart = float(tr.arrive) + Content.cfg_f("traders.rest_hours", 2.0)
	Events.traders_changed.emit()


## Hours of the leg spent in the dark (darkness above one half).
static func night_hours(from_h: float, to_h: float) -> float:
	var n := 0.0
	var h := from_h
	while h < to_h:
		var step := minf(1.0, to_h - h)
		if GameClock.darkness_at(fposmod(h + step * 0.5, 24.0)) > 0.5:
			n += step
		h += step
	return n


## The chance of losing the cargo on a leg with this many night hours.
static func loss_chance(night: float, guard: bool) -> float:
	var base := Content.cfg_f("traders.guard_loss_chance" if guard else "traders.loss_chance", 0.05 if guard else 0.15)
	return base * clampf(night / Content.cfg_f("traders.night_hours_full_risk", 6.0), 0.0, 1.0)


static func _risk(tr: Dictionary) -> void:
	if tr.cargo.is_empty():
		return
	var night := night_hours(float(tr.depart), float(tr.arrive))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, "trader", int(tr.id), int(tr.trips)])
	if rng.randf() >= loss_chance(night, bool(tr.guard)):
		return
	var lost := 0
	for g in tr.paid:
		lost += int(tr.paid[g])
	tr.losses = int(tr.losses) + lost
	tr.cargo = {}
	tr.paid = {}
	_note(tr, "Robbed on the night road to %s: lost %d gold of goods." % [GameState.town_name(str(tr.to)), lost])
	Events.message.emit("Bad news: %s was robbed on the night road to %s and lost %d gold of goods." % [tr.name, GameState.town_name(str(tr.to)), lost])


## At a stop: sell what this stop doesn't buy, buy its good, note prices, send profit home.
static func _trade_at(tr: Dictionary, town: String) -> void:
	var stop: Dictionary = tr.route[int(tr.stop)]
	var buy := str(stop.get("buy", ""))
	var sold := _sell_all(tr, town, buy)
	var bought := _buy(tr, town, buy, int(stop.get("max", 0)))
	GameState.record_prices(town)
	var home := int(tr.capital) - int(tr.stake)
	if home > 0:
		tr.capital = int(tr.stake)
		tr.profit = int(tr.profit) + home
		GameState.add_gold(home)
		GameState.stats.trader_profit = int(GameState.stats.get("trader_profit", 0)) + home
	var parts: Array = []
	if sold > 0:
		parts.append("sold for %d" % sold)
	if bought > 0:
		parts.append("bought %d %s" % [bought, str(Content.get_entry("goods", buy).get("name", "")).to_lower()])
	if home > 0:
		parts.append("sent %d home" % home)
	_note(tr, "%s: %s." % [GameState.town_name(town), ", ".join(parts) if not parts.is_empty() else "nothing worth doing"])


static func _sell_all(tr: Dictionary, town: String, keep: String) -> int:
	var m: Market = GameState.markets[town]
	var earned := 0
	for g in tr.cargo.keys():
		if g == keep or not m.stock.has(g):
			continue
		var n := int(tr.cargo[g])
		for i in n:
			earned += m.sell_price(g)
			m.apply_sell(g, 1)
		Prosperity.note_supply(town, g, n)
		tr.cargo.erase(g)
		tr.paid.erase(g)
	tr.capital = int(tr.capital) + earned
	return earned


static func _buy(tr: Dictionary, town: String, g: String, max_price: int) -> int:
	if g == "" or not GameState.markets[town].stock.has(g):
		return 0
	var m: Market = GameState.markets[town]
	var wt := maxf(0.01, float(Content.get_entry("goods", g).get("weight", 1.0)))
	var room := Content.cfg_f("traders.capacity", 80.0) - cargo_weight(tr)
	var n := 0
	while room + 0.0001 >= wt and m.available(g) >= 1:
		var p := m.buy_price(g)
		if p > max_price or int(tr.capital) < p:
			break
		m.apply_buy(g, 1)
		tr.capital = int(tr.capital) - p
		tr.cargo[g] = int(tr.cargo.get(g, 0)) + 1
		tr.paid[g] = int(tr.paid.get(g, 0)) + p
		room -= wt
		n += 1
	return n


static func cargo_weight(tr: Dictionary) -> float:
	var w := 0.0
	for g in tr.cargo:
		w += float(Content.get_entry("goods", g).get("weight", 1.0)) * int(tr.cargo[g])
	return w


static func _note(tr: Dictionary, line: String) -> void:
	var log_lines: Array = tr.get("log", [])
	log_lines.append("%s  %s" % [GameClock.time_string(), line])
	tr.log = log_lines.slice(maxi(0, log_lines.size() - 5))


# --- Reading --------------------------------------------------------------------

## Where a trader is now, in world px (resting: on the town square; travelling: along the road).
static func position(tr: Dictionary, now: float = GameClock.total_hours) -> Vector2:
	var w := GameState.world
	if str(tr.state) == "rest":
		return w.town_position(str(tr.from)) + Vector2.from_angle(int(tr.id) * 1.7) * w.tile_size * 2.5
	var p := path(str(tr.from), str(tr.to))
	var pts: Array = p.get("points", [])
	if pts.size() < 2:
		return w.town_position(str(tr.to))
	var span := maxf(0.01, float(tr.arrive) - float(tr.depart))
	var along := clampf((now - float(tr.depart)) / span, 0.0, 1.0) * float(p.length)
	var at: Array = Pedlars._along(pts, along)
	return w.tile_center(Vector2i.ZERO) + (at[0] as Vector2) * w.tile_size


static func route_text(tr: Dictionary) -> String:
	return " -> ".join(tr.route.map(func(s): return GameState.town_name(str(s.town)))) + " -> (back)"


static func status(tr: Dictionary) -> String:
	if str(tr.state) == "rest":
		return "resting in %s, leaves in %d h" % [GameState.town_name(str(tr.from)), maxi(0, ceili(float(tr.depart) - GameClock.total_hours))]
	return "on the road to %s, there in %d h" % [GameState.town_name(str(tr.to)), maxi(0, ceili(float(tr.arrive) - GameClock.total_hours))]


static func profit_per_day(tr: Dictionary) -> float:
	var days := maxf(1.0, (GameClock.total_hours - float(tr.hired)) / 24.0)
	return float(tr.profit) / days
