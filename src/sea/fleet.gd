class_name Fleet
extends RefCounted
## Ships you own (data/ships.json). A ship is a hired trader on a different kind of leg: it lives
## in GameState.traders with "kind": "ship", and TradingHouse runs its route, trading, wages and
## position exactly as it does a caravan's. What differs is here: the legs are sea lanes (small
## ships keep to coastal lanes), the hold is far bigger, the risks are storms, pirates and wear
## on the hull instead of night robbery, and the counters are marines, sailing in convoy,
## insurance and lighthouses. A ship can sink: what's left of her cargo washes up as a wreck.
##
## Extra keys on a ship's Dictionary (see TradingHouse for the rest):
##   "kind": "ship", "cls" (ships.json id), "home" (port where she was bought), "hull" (0-100),
##   "insured" (bool), "guard" (marines aboard), "recall" (bool: moor at the next port),
##   "fishing" (bool: a smack moored with no route lands fish each morning)
## state "moored": in port with no route (route []), costs only mooring and a skeleton crew.
## Tuning in config "sea".


static func is_ship(tr: Dictionary) -> bool:
	return str(tr.get("kind", "")) == "ship"


static func ships() -> Array:
	return GameState.traders.filter(func(t): return is_ship(t))


static func def_of(tr: Dictionary) -> Dictionary:
	return Content.get_entry("ships", str(tr.get("cls", "")))


static func hold(tr: Dictionary) -> float:
	return float(def_of(tr).get("hold", 60.0))


static func speed(tr: Dictionary) -> float:
	return float(def_of(tr).get("speed", 80.0))


static func coastal_only(tr: Dictionary) -> bool:
	return bool(def_of(tr).get("coastal_only", false))


static func by_id(id: int) -> Dictionary:
	for t in GameState.traders:
		if int(t.id) == id:
			return t
	return {}


## Where she is moored or resting now ("" at sea).
static func in_port(tr: Dictionary) -> String:
	return str(tr.from) if str(tr.state) != "road" else ""


static func ships_in(town_id: String) -> Array:
	return ships().filter(func(t): return in_port(t) == town_id)


## Can a ship of this class moor here (a carrack needs a port city)?
static func can_moor(cls: String, town_id: String) -> bool:
	var need := str(Content.get_entry("ships", cls).get("moor", "harbour"))
	return Ports.has(town_id, need)


## Daily cost: crew and mooring, plus marines if aboard. Moored with no route: a skeleton crew.
static func upkeep(tr: Dictionary) -> int:
	var d := def_of(tr)
	var crew := int(d.get("crew", 4))
	if str(tr.state) == "moored":
		crew = ceili(crew / 4.0)
	return crew + int(d.get("mooring", 1)) + (Content.cfg_i("sea.marines_per_day", 6) if bool(tr.get("guard", false)) and str(tr.state) != "moored" else 0)


# --- Buying and selling --------------------------------------------------------------

static func can_buy_in(town_id: String) -> String:
	if not Ports.has(town_id, "shipyard"):
		return "There's no shipyard here."
	if not Standing.is_at_least(town_id, Standing.TRUSTED):
		return "The yard only builds for traders Trusted in %s." % GameState.town_name(town_id)
	if ships().size() >= Content.cfg_i("sea.max_ships", 4):
		return "Your fleet is as big as you can manage."
	return ""


static func buy_problem(town_id: String, cls: String) -> String:
	var why := can_buy_in(town_id)
	if why != "":
		return why
	var d := Content.get_entry("ships", cls)
	if d.is_empty():
		return "No such ship."
	if not can_moor(cls, town_id):
		return "A %s needs a port city's deep harbour to moor." % str(d.name).to_lower()
	if GameState.gold() < int(d.price):
		return "You need %d gold." % int(d.price)
	return ""


static func next_name() -> String:
	var names: Array = Content.single("names").get("ship_names", ["Swallow", "Good Hope", "Merry Anne", "Saltwind", "Grey Gull", "Fair Margaret", "Lantern", "Plover", "Kittiwake", "Morning Star"])
	var used := {}
	for t in ships():
		used[str(t.name)] = true
	for i in names.size():
		var n := str(names[(i + GameState.world.world_seed) % names.size()])
		if not used.has(n):
			return n
	return "Ship %d" % (ships().size() + 1)


## Buy a ship at this shipyard. She starts moored here. Returns "" or why not.
static func buy(town_id: String, cls: String, ship_name: String = "") -> String:
	var why := buy_problem(town_id, cls)
	if why != "":
		return why
	var d := Content.get_entry("ships", cls)
	GameState.add_gold(-int(d.price), "Ship purchase", town_id)
	var next_id := 1
	for owner in GameState.community.routes:
		next_id = maxi(next_id, int(owner.id) + 1)
	for t in GameState.traders:
		next_id = maxi(next_id, int(t.id) + 1)
	var tr := {
		"id": next_id, "kind": "ship", "cls": cls, "name": ship_name if ship_name != "" else next_name(), "home": town_id,
		"route": [], "stop": 0, "state": "moored", "from": town_id, "to": town_id,
		"depart": GameClock.total_hours, "arrive": GameClock.total_hours,
		"stake": 0, "capital": 0, "cargo": {}, "paid": {}, "guard": false, "insured": false, "hull": 100.0,
		"recall": false, "fishing": d.has("fish_per_day"), "mend": true,
		"profit": 0, "losses": 0, "hired": GameClock.total_hours, "trips": 0, "log": [],
	}
	GameState.traders.append(tr)
	GameState.stats.ships_bought = int(GameState.stats.get("ships_bought", 0)) + 1
	_note(tr, "Launched at %s." % GameState.town_name(town_id))
	Events.fleet_changed.emit()
	Events.traders_changed.emit()
	Events.message.emit("The %s is yours: a %s, moored at %s." % [tr.name, str(d.name).to_lower(), GameState.town_name(town_id)])
	return ""


static func resale(tr: Dictionary) -> int:
	return floori(int(def_of(tr).get("price", 0)) * 0.5 * float(tr.hull) / 100.0)


## Sell a ship at the yard where she lies: her cargo is sold at the market, her purse and her
## price come home. Returns "" or why not.
static func sell(tr: Dictionary, town_id: String) -> String:
	if in_port(tr) != town_id:
		return "She isn't in port here."
	if not Ports.has(town_id, "shipyard"):
		return "Only a shipyard buys ships."
	TradingHouse._sell_all(tr, town_id, "")
	var back := maxi(0, int(tr.capital)) + resale(tr)
	GameState.add_gold(back, "Ship resale", town_id)
	GameState.traders.erase(tr)
	Events.fleet_changed.emit()
	Events.traders_changed.emit()
	Events.message.emit("You sell the %s for %d gold, her purse included." % [tr.name, back])
	return ""


static func rename(tr: Dictionary, n: String) -> void:
	n = n.strip_edges().left(24)
	if n != "":
		tr.name = n
		Events.fleet_changed.emit()


# --- Routes ------------------------------------------------------------------------

## Why this route won't do for this ship, or "". route: [{"town", "buy", "max", "wh"}].
static func route_problem(tr: Dictionary, route: Array) -> String:
	var max_stops := Content.cfg_i("sea.ship_max_stops", 4)
	if route.size() < 2 or route.size() > max_stops:
		return "A route needs two to %d ports." % max_stops
	var any := false
	for i in route.size():
		var s: Dictionary = route[i]
		var nxt: Dictionary = route[(i + 1) % route.size()]
		if not Ports.has(str(s.town), "harbour"):
			return "%s has no harbour for her to put in at." % GameState.town_name(str(s.town))
		if str(s.town) == str(nxt.town):
			return "Two stops in a row are the same port."
		if SeaLanes.route(str(s.town), str(nxt.town), coastal_only(tr)).is_empty():
			return "She can't sail from %s to %s%s." % [GameState.town_name(str(s.town)), GameState.town_name(str(nxt.town)), " (a %s keeps to the coast)" % str(def_of(tr).name).to_lower() if coastal_only(tr) else ""]
		if str(s.get("buy", "")) != "" or bool(s.get("wh", false)):
			any = true
		if str(s.get("buy", "")) != "" and str(s.buy) != TradingHouse.CAPTAIN and int(s.get("max", 0)) <= 0:
			return "Give a top price for the %s at %s." % [str(Content.get_entry("goods", str(s.buy)).get("name", "")).to_lower(), GameState.town_name(str(s.town))]
	if not any:
		return "Tell the captain to buy something somewhere."
	return ""


## Give a ship in port here a route, a purse and marines. Starts from this port. Returns "" or why.
static func set_route(tr: Dictionary, town_id: String, route: Array, stake: int, marines: bool) -> String:
	if in_port(tr) != town_id:
		return "She isn't in port here."
	var why := route_problem(tr, route)
	if why == "" and str(route[0].town) != town_id:
		why = "The route has to start here."
	var min_stake := Content.cfg_i("sea.ship_min_stake", 200)
	if why == "" and stake < min_stake:
		why = "Give the captain at least %d gold to trade with." % min_stake
	var top_up := stake - maxi(0, int(tr.capital))
	if why == "" and GameState.gold() < top_up:
		why = "You need %d more gold for her purse." % top_up
	if why != "":
		return why
	GameState.add_gold(-top_up, "Fleet capital")
	tr.capital = stake
	tr.stake = stake
	tr.route = route.map(func(s): return {"town": str(s.town), "buy": str(s.get("buy", "")), "max": int(s.get("max", 0)), "wh": bool(s.get("wh", false))})
	tr.stop = 0
	tr.state = "rest"
	tr.from = town_id
	tr.to = town_id
	tr.guard = marines
	tr.recall = false
	tr.depart = GameClock.total_hours + Content.cfg_f("sea.ship_rest_hours", 3.0)
	TradingHouse._trade_at(tr, town_id)
	_note(tr, "New orders: %s." % TradingHouse.route_text(tr))
	Events.fleet_changed.emit()
	Events.traders_changed.emit()
	return ""


## Bring her in: in port, she moors now (her purse comes home); at sea, at the next port.
static func recall(tr: Dictionary) -> void:
	if str(tr.state) == "road":
		tr.recall = true
		Events.message.emit("Word goes out: the %s will moor at %s." % [tr.name, GameState.town_name(str(tr.to))])
		return
	moor(tr, str(tr.from))


static func moor(tr: Dictionary, town_id: String) -> void:
	TradingHouse._sell_all(tr, town_id, "")
	var back := maxi(0, int(tr.capital))
	GameState.add_gold(back, "Fleet withdrawal / " + str(tr.name), town_id)
	tr.capital = 0
	tr.stake = 0
	tr.route = []
	tr.state = "moored"
	tr.from = town_id
	tr.to = town_id
	tr.recall = false
	_note(tr, "Moored at %s%s." % [GameState.town_name(town_id), ", purse of %d sent home" % back if back > 0 else ""])
	Events.fleet_changed.emit()
	Events.traders_changed.emit()


# --- Repairs -------------------------------------------------------------------------

## What mending the hull to 100 costs here: {"gold", "rope", "tar"} (rope and tar you carry are
## used; the yard sells you the rest, dear).
## Bigger hulls cost more to mend, but not in proportion to the hold (smack 0.56, carrack 2.1).
static func size_factor(tr: Dictionary) -> float:
	return 0.5 + float(def_of(tr).get("hold", 60)) / 1000.0


static func repair_cost(tr: Dictionary) -> Dictionary:
	var pts := 100.0 - float(tr.hull)
	if pts <= 0.5:
		return {"gold": 0, "rope": 0, "tar": 0, "points": 0}
	var rope := ceili(pts / 10.0 * Content.cfg_f("sea.repair_rope_per_10", 1.0))
	var tar := ceili(pts / 10.0 * Content.cfg_f("sea.repair_tar_per_10", 1.0))
	var size_k := size_factor(tr)
	rope = ceili(rope * size_k)
	tar = ceili(tar * size_k)
	var gold := ceili(pts * Content.cfg_f("sea.repair_per_point", 6.0) * size_k)
	var short_rope := maxi(0, rope - GameState.cargo_qty("rope"))
	var short_tar := maxi(0, tar - GameState.cargo_qty("tar"))
	gold += ceili(short_rope * float(Content.get_entry("goods", "rope").get("base_price", 9)) * 1.5)
	gold += ceili(short_tar * float(Content.get_entry("goods", "tar").get("base_price", 12)) * 1.5)
	return {"gold": gold, "rope": rope - short_rope, "tar": tar - short_tar, "points": roundi(pts)}


## Her captain's own repairs: calling at a shipyard with the hull below sea.mend_below, she is
## mended from her purse (the yard supplies rope and tar at its price). Unless told not to.
static func self_mend(tr: Dictionary, town_id: String) -> void:
	if not bool(tr.get("mend", true)) or not Ports.has(town_id, "shipyard") or float(tr.hull) >= Content.cfg_f("sea.mend_below", 70.0):
		return
	var pts := 100.0 - float(tr.hull)
	var size_k := size_factor(tr)
	var cost := ceili(pts * Content.cfg_f("sea.repair_per_point", 6.0) * size_k)
	cost += ceili(pts / 10.0 * size_k) * ceili(float(Content.get_entry("goods", "rope").get("base_price", 9)) * 1.5)
	cost += ceili(pts / 10.0 * size_k) * ceili(float(Content.get_entry("goods", "tar").get("base_price", 12)) * 1.5)
	if int(tr.capital) >= cost:
		tr.capital = int(tr.capital) - cost
	elif GameState.gold() >= cost:
		GameState.add_gold(-cost, "Ship repair")  # like wages: her purse first, then yours
	else:
		if float(tr.hull) < Content.cfg_f("sea.low_hull", 40.0):
			tr.recall = true  # no money to mend her: the captain won't sail her to the bottom
			Events.message.emit("The %s needs mending and there's no money for it: she'll lie up at %s." % [tr.name, GameState.town_name(town_id)])
		return
	tr.hull = 100.0
	tr["mended"] = int(tr.get("mended", 0)) + cost
	_note(tr, "Hull mended at %s for %d gold." % [GameState.town_name(town_id), cost])


static func repair(tr: Dictionary, town_id: String) -> String:
	if in_port(tr) != town_id:
		return "She isn't in port here."
	if not Ports.has(town_id, "shipyard"):
		return "There's no shipyard here."
	var c := repair_cost(tr)
	if int(c.points) <= 0:
		return "Her hull is sound."
	if GameState.gold() < int(c.gold):
		return "The repair costs %d gold." % int(c.gold)
	GameState.add_gold(-int(c.gold), "Ship repair", town_id)
	GameState.remove_cargo("rope", int(c.rope))
	GameState.remove_cargo("tar", int(c.tar))
	tr.hull = 100.0
	_note(tr, "Hull mended at %s." % GameState.town_name(town_id))
	Events.fleet_changed.emit()
	return ""


# --- Insurance -----------------------------------------------------------------------

## Premium for one leg: a share of the cargo's cost plus a little of the ship's price.
static func premium(tr: Dictionary, danger: float) -> int:
	var cargo := 0
	for g in tr.paid:
		cargo += int(tr.paid[g])
	return ceili(Ports.premium_rate(danger) * cargo + Content.cfg_f("sea.insure_hull_rate", 0.004) * int(def_of(tr).get("price", 0)))


## The worst sea danger and the best light on the lanes from a to b for this ship.
static func leg_lanes(tr: Dictionary, a: String, b: String) -> Dictionary:
	var r := SeaLanes.route(a, b, coastal_only(tr))
	var danger := 1.0
	var light := 1.0
	for li in r.get("lanes", []):
		danger = maxf(danger, Ports.lane_danger(int(li)))
		light = minf(light, Ports.light_mult(int(li)))
	return {"danger": danger, "light": light, "lanes": r.get("lanes", []), "points": r.get("points", []), "length": float(r.get("length", 0.0))}


## Ships of yours sailing the same route at the same time: they keep together.
static func in_convoy(tr: Dictionary) -> bool:
	var towns: Array = tr.route.map(func(s): return str(s.town))
	for o in ships():
		if int(o.id) == int(tr.id) or str(o.state) == "moored":
			continue
		if o.route.map(func(s): return str(s.town)) == towns:
			return true
	return false


## The chance of pirates on one leg.
static func pirate_chance(tr: Dictionary, danger: float, night: float, light: float) -> float:
	var c := Content.cfg_f("sea.pirate_chance", 0.02) + Content.cfg_f("sea.pirate_per_danger", 0.02) * maxf(0.0, danger - 2.0)
	c *= 1.0 + 0.5 * clampf(night / 6.0, 0.0, 1.0) * light
	if bool(tr.get("guard", false)):
		c *= 1.0 - Content.cfg_f("sea.marines_cut", 0.7)
	if in_convoy(tr):
		c *= 1.0 - Content.cfg_f("sea.convoy_cut", 0.5)
	return c


## What happens on a leg just sailed (TradingHouse._arrive): wear, storms, pirates, maybe the end
## of her. Returns false if she sank.
static func leg_risk(tr: Dictionary) -> bool:
	var legs := leg_lanes(tr, str(tr.from), str(tr.to))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, "ship", int(tr.id), int(tr.trips)])
	var wear := Ports.cfg_range("hull_wear_per_100", 0.15, 0.35)
	tr.hull = float(tr.hull) - rng.randf_range(float(wear[0]), float(wear[1])) * float(legs.length) / 100.0
	var lost := {}
	var cause := ""
	var a := float(tr.depart)
	var b := float(tr.arrive)
	if Ports.storm_between(a, b) and rng.randf() < 0.85 * float(legs.light):
		var sh := Ports.cfg_range("storm_hull", 8, 20)
		tr.hull = float(tr.hull) - rng.randf_range(float(sh[0]), float(sh[1])) * (60.0 / maxf(60.0, sqrt(hold(tr)) * 4.0) + 0.5)
		var cs := Ports.cfg_range("storm_cargo_share", 0.05, 0.15)
		var share := rng.randf_range(float(cs[0]), float(cs[1])) * (1.5 if float(tr.hull) < Content.cfg_f("sea.low_hull", 40.0) else 1.0)
		lost = _take_share(tr, share)
		cause = "storm"
		if float(tr.hull) < Content.cfg_f("sea.wreck_hull", 20.0) and rng.randf() < Content.cfg_f("sea.wreck_chance_storm", 0.35):
			_sink(tr, "foundered in a storm", legs)
			return false
	var night := TradingHouse.night_hours(a, b)
	if rng.randf() < pirate_chance(tr, float(legs.danger), night, float(legs.light)):
		var ps := Ports.cfg_range("pirate_share", 0.3, 0.6)
		var taken := _take_share(tr, rng.randf_range(float(ps[0]), float(ps[1])))
		for g in taken:
			lost[g] = int(lost.get(g, 0)) + int(taken[g])
		cause = "pirates" if cause == "" else cause + " and pirates"
		if str(tr.cls) == "carrack" and not bool(tr.guard) and rng.randf() < Content.cfg_f("sea.wreck_chance_pirates", 0.04):
			_sink(tr, "taken by pirates", legs)
			return false
	if float(tr.hull) <= 0.0:
		_sink(tr, "worn out and sank", legs)
		return false
	tr.hull = maxf(1.0, float(tr.hull))
	if not lost.is_empty():
		var v := 0
		for g in lost:
			v += int(lost[g])
		tr.losses = int(tr.losses) + v
		var pay := 0
		if bool(tr.get("insured", false)):
			pay = roundi(v * Content.cfg_f("sea.insurance_payout", 0.8))
			GameState.add_gold(pay, "Insurance")
			Ports.sea().claims = int(Ports.sea().claims) + 1
		var line := "Lost %d gold of cargo to %s on the way to %s%s." % [v, cause, GameState.town_name(str(tr.to)), " (insurance paid %d)" % pay if pay > 0 else ""]
		_note(tr, line)
		Events.message.emit("The %s: %s" % [tr.name, line])
	return true


## Lose a share of each good in the hold. Returns {good: gold paid for what was lost}.
static func _take_share(tr: Dictionary, share: float) -> Dictionary:
	var out := {}
	for g in tr.cargo.keys():
		var have := int(tr.cargo[g])
		var n := mini(have, roundi(have * share))
		if n <= 0:
			continue
		var paid_each := float(tr.paid.get(g, 0)) / maxf(1.0, have)
		out[g] = roundi(paid_each * n)
		tr.cargo[g] = have - n
		tr.paid[g] = int(tr.paid.get(g, 0)) - int(out[g])
		if int(tr.cargo[g]) <= 0:
			tr.cargo.erase(g)
			tr.paid.erase(g)
	return out


static func _sink(tr: Dictionary, how: String, legs: Dictionary) -> void:
	var pts: Array = legs.get("points", [])
	var mid := SeaLanes.along(pts, float(legs.get("length", 0.0)) * 0.5) if not pts.is_empty() else Vector2(GameState.world.town_by_id[str(tr.to)].tile)
	var cargo_paid := 0
	for g in tr.paid:
		cargo_paid += int(tr.paid[g])
	var msg := "The %s has %s on the way to %s, with %d gold of cargo and her purse of %d." % [tr.name, how, GameState.town_name(str(tr.to)), cargo_paid, maxi(0, int(tr.capital))]
	if bool(tr.get("insured", false)):
		var pay := roundi(Content.cfg_f("sea.insurance_payout", 0.8) * cargo_paid + 0.5 * int(def_of(tr).get("price", 0)))
		GameState.add_gold(pay, "Insurance")
		Ports.sea().claims = int(Ports.sea().claims) + 2
		msg += " The underwriters pay %d gold." % pay
	Ports.add_wreck(mid, tr.cargo, maxi(0, int(tr.capital)) / 3)
	GameState.stats.ships_lost = int(GameState.stats.get("ships_lost", 0)) + 1
	GameState.traders.erase(tr)
	Events.message.emit(msg + " Some of it may wash up on the coast.")
	Events.fleet_changed.emit()
	Events.traders_changed.emit()


# --- Each morning ----------------------------------------------------------------------

## Wages fall due in TradingHouse.on_day (upkeep()). Here: smacks moored with no route fish.
static func on_day() -> void:
	for tr in ships():
		if str(tr.state) != "moored" or not bool(tr.get("fishing", false)):
			continue
		var n := int(def_of(tr).get("fish_per_day", 0))
		var port := str(tr.from)
		if n <= 0 or Ports.is_closed(port):
			continue
		var into_wh := Ports.put(port, "fish", n, false, GameClock.total_hours) if Ports.has_warehouse(port) else 0
		var sold := 0
		var m: Market = GameState.markets.get(port)
		if m and n - into_wh > 0 and m.stock.has("fish"):
			for i in n - into_wh:
				sold += m.sell_price("fish")
				m.apply_sell("fish", 1)
			GameState.add_gold(sold, "Fishing / " + str(tr.name), port, "fish", n - into_wh)
		tr.profit = int(tr.profit) + sold
		_note(tr, "Landed %d fish%s%s." % [n, ", %d to your warehouse" % into_wh if into_wh > 0 else "", ", sold for %d" % sold if sold > 0 else ""])


## The crew walk off unpaid: she moors where she lies (at sea: at the port she's bound for).
static func unpaid(tr: Dictionary) -> void:
	var port := str(tr.to) if str(tr.state) == "road" else str(tr.from)
	if str(tr.state) == "road":
		tr.state = "rest"
		tr.from = port
	moor(tr, port)
	tr.guard = false
	Events.message.emit("The crew of the %s walk off: there was no money for wages. She lies moored at %s." % [tr.name, GameState.town_name(port)])


# --- Sailing on your own ship -----------------------------------------------------------

## Ports she can take you to from here (over the lanes she may sail): [{"to", "hours", "lanes"}].
static func destinations(tr: Dictionary, here: String) -> Array:
	var out: Array = []
	for t in GameState.world.towns:
		var tid := str(t.id)
		if tid == here or not Ports.has(tid, "harbour") or Ports.is_closed(tid):
			continue
		var r := SeaLanes.route(here, tid, coastal_only(tr))
		if r.is_empty():
			continue
		out.append({"to": tid, "hours": float(r.length) / speed(tr), "lanes": r.lanes, "length": float(r.length)})
	out.sort_custom(func(a, b): return float(a.hours) < float(b.hours))
	return out


## A voyage on your own ship: no fare, no freight, your animal comes too. Her route pauses and
## she carries on from where she drops you. Returns a plan for Ports.sail, or {"why"}.
static func plan_own(tr: Dictionary, here: String, dest: Dictionary, smuggle: bool) -> Dictionary:
	if in_port(tr) != here:
		return {"why": "She isn't in port here."}
	if Ports.is_closed(here):
		return {"why": "The harbour is shut."}
	var plan := {"from": here, "to": str(dest.to), "lanes": dest.lanes, "depart": GameClock.total_hours + 0.5,
		"hours": float(dest.hours), "insured": false, "bond": false, "ship": int(tr.id), "smuggle": smuggle}
	var danger := 1.0
	var light := 1.0
	for li in dest.lanes:
		danger = maxf(danger, Ports.lane_danger(int(li)))
		light = minf(light, Ports.light_mult(int(li)))
	if bool(tr.get("guard", false)):
		danger = 1.0 + (danger - 1.0) * (1.0 - Content.cfg_f("sea.marines_cut", 0.7))
	plan["event"] = Ports.roll_event(plan, danger, light, true)
	return plan


## After you've sailed on her: she's at the far port, a little more worn, and back to work.
static func after_own_voyage(tr: Dictionary, plan: Dictionary) -> void:
	var to := str(plan.to)
	var wear := Ports.cfg_range("hull_wear_per_100", 0.15, 0.35)
	var length := 0.0
	for li in plan.get("lanes", []):
		length += float(GameState.world.lanes[int(li)].length)
	tr.hull = maxf(1.0, float(tr.hull) - float(wear[1]) * length / 100.0 - (12.0 if str(plan.get("event", {}).get("id", "")) == "storm" else 0.0))
	tr.from = to
	tr.to = to
	if tr.route.is_empty():
		tr.state = "moored"
	else:
		tr.state = "rest"
		tr.depart = GameClock.total_hours + Content.cfg_f("sea.ship_rest_hours", 3.0)
	_note(tr, "Carried you to %s." % GameState.town_name(to))
	Events.fleet_changed.emit()
	Events.traders_changed.emit()


static func _note(tr: Dictionary, line: String) -> void:
	TradingHouse._note(tr, line)


static func status(tr: Dictionary) -> String:
	var hull := "hull %d%%" % roundi(float(tr.hull))
	match str(tr.state):
		"moored":
			return "moored at %s%s, %s" % [GameState.town_name(str(tr.from)), " (fishing)" if bool(tr.get("fishing", false)) and def_of(tr).has("fish_per_day") else "", hull]
		"rest":
			return "in port at %s, sails in %d h, %s" % [GameState.town_name(str(tr.from)), maxi(0, ceili(float(tr.depart) - GameClock.total_hours)), hull]
	return "at sea, bound for %s, there in %d h, %s" % [GameState.town_name(str(tr.to)), maxi(0, ceili(float(tr.arrive) - GameClock.total_hours)), hull]
