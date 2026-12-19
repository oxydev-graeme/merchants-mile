class_name RouteSim
extends RefCounted
## A headless trading bot, for finding dominant strategies (not part of the game).
## It plays one strategy for N game days on a fresh world through the real GameState: markets
## drift hour by hour, events start and end, buying and selling move prices, standing and
## prosperity accrue, perishables age, bridge tolls and city gates are charged. It ignores
## danger, death, quests, workshops and hired traders, so its numbers are an upper bound on
## what pure hauling earns.
##
## Strategies:
##   oracle  sees every market's live prices and takes the best load anywhere (the ceiling)
##   known   uses only prices it has seen (stale ones too), explores when nothing pays
##   loop    picks the best two-town round trip on day 1 and repeats it forever, never rethinking
##   random  walks to a random neighbouring town with whatever is cheapest here (the floor)
##   oracle_sea  the oracle with passage too (does the sea ever beat the road?)
##   sea     plays like known, but may also book passage (Ports) where a lane beats the road,
##           paying fare, freight and duty and taking the voyage's chances
## fleet_run() is separate: it buys one ship and gives her a route, to measure her payback.
## If `loop` earns close to `oracle`, one route is as good as thinking: there are no decisions.
## Run it with tools/route_sim.sh.

const STRATEGIES := ["oracle", "known", "loop", "random", "sea", "oracle_sea"]

var strategy := "oracle"
var seed_value := 1
var upgrade := true          ## buy a bigger pack animal or cart when it can afford one
var start_gold := -1         ## override player.start_gold (-1 = config)
var stop_hours := 0.5        ## time spent trading at each stop
var max_leg_hours := 16.0    ## ignore destinations further than this
var reserve := 20            ## gold kept back for tolls
var day_only := false        ## never on the road after dark: sleep at the inn instead
var max_night_hours := 1.0   ## with day_only, how much dark a leg may run into
var verbose := false

var _rng := RandomNumberGenerator.new()
var _here := ""
var _recent: Array[String] = []
var _loop: Array[String] = []
var _loop_goods: Dictionary = {}    ## "a>b" -> Array of goods the loop buys on that leg
var _bridges: Dictionary = {}       ## "a>b" -> bridges on the road between them
var _pending: Dictionary = {}       ## the leg being sold off: {"key", "cost", "tolls"}

# Results
var trips := 0
var empty_trips := 0
var hours_road := 0.0
var hours_night := 0.0
var voyages := 0
var sea_spent := 0
var tolls := 0
var waited := 0.0
var inn_nights := 0
var routes: Dictionary = {}         ## "A > B" -> profit
var upgrades: Array[String] = []
var lines: Array[String] = []
var _gold0 := 0


func run(days: int) -> Dictionary:
	GameState.new_game(seed_value)
	if start_gold >= 0:
		GameState.player.gold = start_gold
	_rng.seed = hash([seed_value, strategy])
	_here = str(GameState.world.towns[0].id)
	_gold0 = GameState.gold()
	_arrive(_here)
	if strategy == "loop":
		_plan_loop()
	var end_h := GameClock.total_hours + days * 24.0
	var guard := 0
	while GameClock.total_hours < end_h and guard < 5000:
		guard += 1
		_step()
	_sell_all()
	return result(days)


func result(days: int) -> Dictionary:
	var worth := GameState.gold() + (GameState.resale_value(GameState.transport_id()) if GameState.transport_id() != "" else 0)
	var top_key := ""
	var top := 0
	var total_pos := 0
	for k in routes:
		var p: int = routes[k]
		total_pos += maxi(0, p)
		if p > top:
			top = p
			top_key = k
	return {
		"strategy": strategy, "seed": seed_value, "days": days,
		"worth": worth, "per_day": float(worth - _gold0) / maxf(1.0, days),
		"trips": trips, "empty": empty_trips, "road_h": hours_road,
		"night_share": hours_night / maxf(0.01, hours_road), "tolls": tolls, "waited": waited,
		"inn": inn_nights, "voyages": voyages, "sea_spent": sea_spent,
		"routes": routes.size(), "top_route": top_key,
		"top_share": float(top) / maxf(1.0, total_pos), "upgrades": upgrades,
	}


# --- One stop --------------------------------------------------------------------

func _step() -> void:
	var plan := _choose()
	if plan.is_empty():
		if day_only and GameClock.darkness_at(fposmod(GameClock.hour_f() + 2.0, 24.0)) > 0.5:
			_sleep()
		else:
			_wait(6.0)
		return
	var to: String = plan.to
	if bool(plan.get("sea", false)):
		var g0 := GameState.gold()
		for g in plan.get("buys", {}):
			GameState.buy(_here, g, int(plan.buys[g]))
		_voyage(to, g0 - GameState.gold())
		return
	if day_only and not _fits_daylight(travel_hours(_here, to)):
		_sleep()
		return
	var gold_before := GameState.gold()
	for g in plan.get("buys", {}):
		GameState.buy(_here, g, int(plan.buys[g]))
	var cost := gold_before - GameState.gold()
	_travel(to, cost)


func _choose() -> Dictionary:
	match strategy:
		"oracle", "oracle_sea":
			return _best_from_here("market")
		"known", "sea":
			return _best_from_here("known")
		"loop":
			return _loop_step()
		"random":
			return _random_step()
	return {}


func _best_from_here(mode: String) -> Dictionary:
	var best := {}
	var towns: Array = GameState.world.town_by_id.keys() if mode == "market" else GameState.known_prices.keys()
	for to in towns:
		if to == _here:
			continue
		var load := load_for(_here, str(to), mode)
		if load.is_empty() or int(load.profit) <= 0:
			continue
		if day_only and not _fits_daylight(float(load.hours) - stop_hours):
			continue
		if best.is_empty() or float(load.rate) > float(best.rate):
			best = load
		if strategy.ends_with("sea"):
			var sl := load_for(_here, str(to), mode, [], true)
			if not sl.is_empty() and int(sl.profit) > 0 and (best.is_empty() or float(sl.rate) > float(best.rate)):
				best = sl
	if not best.is_empty():
		return best
	if day_only and GameClock.darkness_at(fposmod(GameClock.hour_f() + 2.0, 24.0)) > 0.5:
		return {}  # nothing that arrives before dark: _step sleeps (see _fits_daylight)
	# Nothing pays from here: move on, empty, to the nearest town not seen lately (unvisited
	# first, for the known strategy).
	return {"to": _nearest(mode == "known")}


func _loop_step() -> Dictionary:
	if _loop.is_empty():
		return _random_step()
	var to := _loop[0] if _here != _loop[0] else _loop[1]
	if not _loop.has(_here):
		return {"to": _loop[0]}
	var allowed: Array = _loop_goods.get("%s>%s" % [_here, to], [])
	if allowed.is_empty():
		return {"to": to}
	var load := load_for(_here, to, "market", allowed)
	return load if not load.is_empty() else {"to": to}


func _random_step() -> Dictionary:
	var ns := _neighbours(_here)
	if ns.is_empty():
		return {}
	var to: String = ns[_rng.randi_range(0, ns.size() - 1)]
	# Fill up with whatever is cheapest here against its base price, no idea what it fetches.
	var m: Market = GameState.markets[_here]
	var best_g := ""
	var best_r := INF
	for g in m.goods():
		if m.available(g) < 1:
			continue
		var r := m.price(g) / float(Content.get_entry("goods", g).get("base_price", 1))
		if r < best_r:
			best_r = r
			best_g = g
	if best_g == "":
		return {"to": to}
	var q := _affordable(_here, best_g)
	return {"to": to, "buys": {best_g: q} if q > 0 else {}}


func _plan_loop() -> void:
	var ids: Array = GameState.world.town_by_id.keys()
	var best_rate := -INF
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: String = ids[i]
			var b: String = ids[j]
			var h := travel_hours(a, b)
			if h <= 0.0 or h > max_leg_hours:
				continue
			var ab := load_for(a, b, "market")
			var ba := load_for(b, a, "market")
			if ab.is_empty() or ba.is_empty():
				continue
			var rate := float(maxi(0, int(ab.profit)) + maxi(0, int(ba.profit))) / (float(ab.hours) + float(ba.hours))
			if rate > best_rate:
				best_rate = rate
				_loop = [a, b]
				_loop_goods = {"%s>%s" % [a, b]: ab.get("buys", {}).keys(), "%s>%s" % [b, a]: ba.get("buys", {}).keys()}
	if verbose and not _loop.is_empty():
		lines.append("loop: %s <> %s, %s" % [GameState.town_name(_loop[0]), GameState.town_name(_loop[1]), _loop_goods])


# --- Loads -------------------------------------------------------------------------

## The best load to carry from `from` to `to`, bought one unit at a time by profit per unit of
## weight until gold, room or margin runs out. mode "market": the destination's live stock;
## "known": the stock the player last saw there. `allowed` limits the goods ([] = any).
## {} if `to` is out of range; else {"to", "buys": {g: qty}, "cost", "sales", "tolls",
## "profit", "hours", "rate"}.
func load_for(from: String, to: String, mode: String, allowed: Array = [], by_sea: bool = false) -> Dictionary:
	var hours := travel_hours(from, to)
	var fixed := 0
	var dep := {}
	if by_sea:
		dep = _passage(from, to)
		if dep.is_empty():
			return {}
		hours = float(dep.depart) - GameClock.total_hours + float(dep.hours)
		fixed = int(dep.fare) + (int(dep.animal) if GameState.transport_id() != "" else 0)
	if hours <= 0.0 or hours > max_leg_hours * (2.0 if by_sea else 1.0):
		return {}
	hours += stop_hours
	var ma: Market = GameState.markets[from]
	var mb: Market = GameState.markets[to]
	var seen: Dictionary = GameState.known_prices.get(to, {}).get("stock", {})
	var toll_rate := Content.cfg_f("tolls.bridge_per_weight", 0.1) * bridges_between(from, to)
	if Tolls.gated(to) and not Standing.is_at_least(to, Standing.HONOURED):
		toll_rate += Content.cfg_f("tolls.gate_per_weight", 0.15)
	var duty_rate := 0.0
	if by_sea:
		toll_rate = Content.cfg_f("sea.freight_per_weight_per_100", 0.1) * float(GameState.world.lanes[int(dep.lane)].length) / 100.0
		duty_rate = Content.cfg_f("sea.duty_rate", 0.1) if Ports.has(to, "customs") else 0.0
	var sa := {}
	var sb := {}
	for g in ma.goods():
		if not mb.stock.has(g) or (not allowed.is_empty() and not allowed.has(g)):
			continue
		if mode == "known" and not seen.has(g):
			continue
		sa[g] = float(ma.stock[g])
		sb[g] = float(mb.stock[g]) if mode == "market" else float(seen[g])
	var money := GameState.gold() - reserve
	var room := GameState.free_capacity()
	var buys := {}
	var cost := 0
	var sales := 0
	var weight := 0.0
	while true:
		var pick := ""
		var pick_score := 0.0
		var pick_buy := 0
		var pick_sell := 0
		for g in sa:
			if float(sa[g]) < 1.0:
				continue
			var wt := float(Content.get_entry("goods", g).get("weight", 1.0))
			var pb := ma.buy_price_at(g, sa[g])
			if pb > money or wt > room + 0.0001:
				continue
			var ps := floori(mb.sell_price_at(g, sb[g]) * Perish.mult_at(g, hours))
			ps -= ceili(float(Content.get_entry("goods", g).get("base_price", 0)) * duty_rate)
			var score := (ps - pb - wt * toll_rate) / maxf(wt, 0.1)
			if score > pick_score:
				pick = g
				pick_score = score
				pick_buy = pb
				pick_sell = ps
		if pick == "":
			break
		var w := float(Content.get_entry("goods", pick).get("weight", 1.0))
		sa[pick] = float(sa[pick]) - 1.0
		sb[pick] = float(sb[pick]) + 1.0
		money -= pick_buy
		room -= w
		weight += w
		cost += pick_buy
		sales += pick_sell
		buys[pick] = int(buys.get(pick, 0)) + 1
	var toll := 0 if weight < 0.5 else maxi(1, ceili(weight * toll_rate)) if toll_rate > 0.0 else 0
	var profit := sales - cost - toll - fixed
	return {"to": to, "buys": buys, "cost": cost, "sales": sales, "tolls": toll + fixed,
		"profit": profit, "hours": hours, "rate": float(profit) / hours, "sea": by_sea}


## The next passage from a to b (a direct lane between two harbours), or {}.
func _passage(a: String, b: String) -> Dictionary:
	for dep in Ports.departures(a):
		if str(dep.to) == b:
			return dep
	return {}


## Book and sail a passage (paying the pirates off if they come), then arrive as by road.
func _voyage(to: String, cost: int) -> void:
	var dep := _passage(_here, to)
	var g0 := GameState.gold()
	var plan := Ports.book(_here, dep, {"animal": true, "insure": false, "bond": false})
	if plan.has("why"):
		_wait(2.0)
		return
	var h0 := GameClock.total_hours
	Events.player_left_town.emit(_here)
	GameState.current_town_id = ""
	var res := Ports.sail(plan, "tribute")
	var spent := g0 - GameState.gold()
	sea_spent += spent
	hours_road += GameClock.total_hours - h0
	voyages += 1
	trips += 1
	_pending = {"key": "%s ~ %s" % [GameState.town_name(_here), GameState.town_name(to)], "cost": cost, "tolls": spent}
	_recent.push_front(_here)
	_recent.resize(mini(_recent.size(), 3))
	_here = str(res.to)
	if verbose:
		lines.append("d%d sailed to %s: %s" % [GameClock.day(), GameState.town_name(_here), str(res.text)])
	_arrive(_here)


func _affordable(town: String, g: String) -> int:
	var m: Market = GameState.markets[town]
	var wt := float(Content.get_entry("goods", g).get("weight", 1.0))
	var money := GameState.gold() - reserve
	var room := GameState.free_capacity()
	var s: float = m.stock[g]
	var n := 0
	while s >= 1.0 and room + 0.0001 >= wt:
		var p := m.buy_price_at(g, s)
		if p > money:
			break
		money -= p
		room -= wt
		s -= 1.0
		n += 1
	return n


# --- Travel ------------------------------------------------------------------------

## Game hours to walk the roads from a to b at the player's walking pace and the transport's
## road speed (0 if not connected).
static func travel_hours(a: String, b: String) -> float:
	var length := float(TradingHouse.path(a, b).get("length", 0.0))
	if length <= 0.0:
		return 0.0
	var tiles_per_hour := Content.cfg_f("player.speed", 64.0) / float(GameState.world.tile_size) \
		* Content.cfg_f("time.day_length_seconds", 600.0) / 24.0
	return length / (tiles_per_hour * GameState.speed_mult(true))


## Toll bridges on the road from a to b.
func bridges_between(a: String, b: String) -> int:
	var key := "%s>%s" % [a, b]
	if _bridges.has(key):
		return int(_bridges[key])
	var pts: Array = TradingHouse.path(a, b).get("points", [])
	var n := 0
	for br in GameState.world.bridges:
		var mid := Vector2(br.mid)
		for k in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(mid, pts[k], pts[k + 1]).distance_to(mid) < 3.0:
				n += 1
				break
	_bridges[key] = n
	_bridges["%s>%s" % [b, a]] = n
	return n


func _travel(to: String, cost: int) -> void:
	var hours := travel_hours(_here, to)
	Events.player_left_town.emit(_here)
	GameState.current_town_id = ""
	var paid := 0
	for i in bridges_between(_here, to):
		paid += _pay(Tolls.bridge_due())
	var key := "%s > %s" % [GameState.town_name(_here), GameState.town_name(to)]
	hours_night += night_hours(hours)
	GameClock.advance(hours)
	hours_road += hours
	paid += _pay(Tolls.gate_due(to))
	tolls += paid
	trips += 1
	if GameState.cargo().is_empty():
		empty_trips += 1
	_pending = {"key": key, "cost": cost, "tolls": paid}
	_recent.push_front(_here)
	_recent.resize(mini(_recent.size(), 3))
	_here = to
	_arrive(to)


## Hours of dark on a walk of `hours` starting now.
static func night_hours(hours: float) -> float:
	var h0 := GameClock.total_hours
	var n := 0.0
	var t := 0.0
	while t < hours:
		var step := minf(0.25, hours - t)
		if GameClock.darkness_at(fposmod(h0 + t, 24.0)) > 0.5:
			n += step
		t += step
	return n


## A leg fits if it runs into little dark, or if it's dawn (leaving at first light is the best a
## careful player can do on a leg longer than a day).
func _fits_daylight(hours: float) -> bool:
	return night_hours(hours) <= max_night_hours 		or absf(GameClock.hour_f() - Content.cfg_f("time.wake_hour", 7.0)) < 0.6


## Sleep at the inn until morning.
func _sleep() -> void:
	GameState.add_gold(-mini(Content.cfg_i("economy.inn_cost", 5), GameState.gold()))
	inn_nights += 1
	var before := GameClock.total_hours
	GameClock.skip_to_hour(Content.cfg_f("time.wake_hour", 7.0))
	waited += GameClock.total_hours - before
	GameState.record_prices(_here)


func _pay(due: int) -> int:
	var amount := mini(due, GameState.gold())
	GameState.add_gold(-amount)
	return amount


func _arrive(town: String) -> void:
	GameState.current_town_id = town
	GameState.player.last_town = town
	GameState.visited[town] = true
	GameState.record_prices(town)
	GameState.hear_news(town)
	Events.player_entered_town.emit(town)
	var proceeds := _sell_all()
	if not _pending.is_empty():
		var profit := proceeds - int(_pending.cost) - int(_pending.tolls)
		routes[_pending.key] = int(routes.get(_pending.key, 0)) + profit
		if verbose:
			lines.append("d%d %02d:00  %s  %+d (tolls %d)  gold %d" % [GameClock.day(), int(GameClock.hour_f()), _pending.key, profit, int(_pending.tolls), GameState.gold()])
		_pending = {}
	if upgrade:
		_maybe_upgrade(town)


func _sell_all() -> int:
	var before := GameState.gold()
	for g in GameState.cargo().keys():
		GameState.sell(_here, g, GameState.cargo_qty(g))
	return GameState.gold() - before


func _maybe_upgrade(town: String) -> void:
	var best := {}
	for t in GameState.transports_sold_in(town):
		if float(t.capacity) <= float(GameState.transport().get("capacity", 0.0)):
			continue
		if GameState.gold() < GameState.transport_cost(str(t.id)) + 150:
			continue
		if best.is_empty() or float(t.capacity) > float(best.capacity):
			best = t
	if not best.is_empty() and GameState.buy_transport(town, str(best.id)) == "":
		upgrades.append("%s d%d" % [best.id, GameClock.day()])
		_bridges.clear()  # nothing to do with speed, but keep caches honest after a change
		if verbose:
			lines.append("d%d bought a %s" % [GameClock.day(), best.name])


func _wait(h: float) -> void:
	GameClock.advance(h)
	waited += h
	GameState.record_prices(_here)


func _neighbours(town: String) -> Array:
	var out: Array = []
	for r in GameState.world.roads:
		if str(r.a) == town:
			out.append(str(r.b))
		elif str(r.b) == town:
			out.append(str(r.a))
	return out


# --- Fleet ----------------------------------------------------------------------------

## Buy one ship of class `cls` at the best shipyard and give her the best two-port loop by live
## prices (or, with `lazy`, the first route that will do), then let `days` pass. The player
## does nothing else. {"cls", "route", "per_day" (net gain per day, cargo at cost), "payback"
## (days to earn her price back), "sank"}.
func fleet_run(cls: String, days: int, lazy: bool = false) -> Dictionary:
	GameState.new_game(seed_value)
	var d := Content.get_entry("ships", cls)
	var yards: Array = GameState.world.towns.filter(func(t): return Ports.has(str(t.id), "shipyard") and Fleet.can_moor(cls, str(t.id)) and not SeaLanes.neighbours(GameState.world, str(t.id)).is_empty())
	if yards.is_empty():
		return {"cls": cls, "route": "no shipyard", "per_day": 0.0, "payback": INF, "sank": false}
	var best := {}
	var coastal := bool(d.get("coastal_only", false))
	var hold := float(d.hold)
	for y in yards:
		var home := str(y.id)
		for t in GameState.world.towns:
			var other := str(t.id)
			if other == home or not Ports.has(other, "harbour"):
				continue
			var r := SeaLanes.route(home, other, coastal)
			if r.is_empty():
				continue
			var hours := 2.0 * (float(r.length) / float(d.speed) + Content.cfg_f("sea.ship_rest_hours", 3.0))
			GameState.record_prices(home)
			GameState.record_prices(other)
			var ab := TradingHouse.captain_load(home, other, hold, 999999, Ports.has(other, "customs"))
			var ba := TradingHouse.captain_load(other, home, hold, 999999, Ports.has(home, "customs"))
			var score := (float(ab.profit) + float(ba.profit)) / hours if not lazy else 1.0
			if best.is_empty() or score > float(best.score):
				best = {"home": home, "other": other, "ab": TradingHouse.CAPTAIN, "ba": TradingHouse.CAPTAIN, "score": score}
			if lazy:
				break
		if lazy and not best.is_empty():
			break
	if best.is_empty():
		return {"cls": cls, "route": "nowhere to sail", "per_day": 0.0, "payback": INF, "sank": false}
	var home := str(best.home)
	Standing.add(home, 60.0)
	GameState.player.gold = 999999
	Fleet.buy(home, cls)
	var tr: Dictionary = Fleet.ships()[-1]
	var stake := maxi(Content.cfg_i("sea.ship_min_stake", 200), int(float(d.hold) * 6.0))
	var top := func(town: String, g: String) -> int:  # what the UI suggests: today's price plus 15%
		return 0 if g == "" or g == TradingHouse.CAPTAIN else roundi(GameState.markets[town].buy_price(g) * 1.15)
	var route := [{"town": home, "buy": str(best.ab), "max": top.call(home, str(best.ab)), "wh": false},
		{"town": str(best.other), "buy": str(best.ba), "max": top.call(str(best.other), str(best.ba)), "wh": false}]
	if lazy:
		var m: Market = GameState.markets[home]
		route[0].buy = m.goods()[0]
		route[0].max = 999
		route[1].buy = ""
	var why := Fleet.set_route(tr, home, route, stake, false)
	var g0 := GameState.gold()
	for h in days * 24:  # an hour at a time, so markets recover between calls
		GameClock.advance(1.0)
	var alive := GameState.traders.has(tr)
	var net := GameState.gold() - g0 + (int(tr.capital) - stake if alive else -stake)
	if alive and verbose:
		for l in tr.log:
			lines.append(str(l))
	# A ship still at sea has working capital tied up in unsold goods.
	# Value these at cost so the last departure isn't counted as a loss.
	if alive:
		for cost in tr.paid.values():
			net += int(cost)
	else:
		net -= int(d.price)
	var per_day := float(net) / days
	return {"cls": cls, "route": "%s <> %s (%s / %s)%s" % [GameState.town_name(home), GameState.town_name(str(best.other)), route[0].buy, route[1].buy, " " + why if why != "" else ""],
		"per_day": per_day, "payback": float(d.price) / per_day if per_day > 0.0 else INF, "sank": not alive}


## The good with the best margin from a to b by live prices: [good, margin per unit of hold].
func _best_good(a: String, b: String) -> Array:
	var ma: Market = GameState.markets[a]
	var mb: Market = GameState.markets[b]
	var best := ""
	var best_m := 0.0
	for g in ma.goods():
		if not mb.stock.has(g) or ma.available(g) < 5:
			continue
		var m := float(mb.sell_price(g) - ma.buy_price(g)) / maxf(0.25, float(Content.get_entry("goods", g).get("weight", 1.0)))
		if m > best_m:
			best_m = m
			best = g
	return [best, best_m]


func _nearest(prefer_unvisited: bool) -> String:
	var best := ""
	var best_h := INF
	for pass_i in (2 if prefer_unvisited else 1):
		for t in GameState.world.town_by_id:
			if t == _here or _recent.has(t):
				continue
			if prefer_unvisited and pass_i == 0 and GameState.visited.has(t):
				continue
			var h := travel_hours(_here, t)
			if h > 0.0 and h < best_h:
				best_h = h
				best = t
		if best != "":
			break
	return best if best != "" else (_neighbours(_here)[0] if not _neighbours(_here).is_empty() else "")
