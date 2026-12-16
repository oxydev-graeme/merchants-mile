class_name Ports
extends RefCounted
## The sea at runtime: what each port offers, passage, voyages and their event cards, customs
## duty, stabling, sea charts, harbour and bonded warehouses, insurance, lighthouses and pirate
## havens. Ships you own are in Fleet; the harbour quarter's ground in Harbour; lanes in SeaLanes.
##
## Passage is a fast-forward, like sleeping at the inn: you book a departure off the harbour
## master's timetable, the clock runs to it (you wait in port, safe), then runs the voyage. At
## most one event card per voyage (storm, pirates, becalmed, fair winds, a small encounter),
## rolled from the weather along the way and the lane's sea danger. Passage is dear by design
## (fare by distance, freight by weight and distance, a fee for your animal) so it never makes
## the roads pointless: it wins on long coastal hops, at night and to the islands.
##
## State: GameState.sea (saved), a Dictionary:
##   charts:  {town id: true}        sea charts bought (reveal lanes and ports round that port)
##   sailed:  {lane index: true}     lanes you've sailed (always shown on the map)
##   stabled: {town id: {"transport", "since"}}  your animal left at a port while you sailed
##   wh:      {town id: {"goods": {g: n}, "fresh": {g: hour}, "since", "owed"}}  harbour warehouses
##   bond:    {town id: {"goods": {g: n}, "fresh": {g: hour}, "since", "owed"}}  bonded warehouses
##   lights:  {town id: true}        lighthouses you built
##   cleared: {site id: hour}        pirate havens cleared, safe until that hour
##   claims:  int                    insurance claims made (premiums rise)
##   wrecks:  [{"id", "tile": [x, y], "goods": {g: n}, "gold"}]  ships sunk: runtime shipwreck sites
## Tuning in config "sea".

const LEVELS := ["jetty", "harbour", "shipyard", "customs"]


static func sea() -> Dictionary:
	if typeof(GameState.get("sea")) != TYPE_DICTIONARY:
		GameState.sea = {}
	var s: Dictionary = GameState.sea
	for k in ["charts", "sailed", "stabled", "wh", "bond", "lights", "cleared"]:
		if not s.has(k):
			s[k] = {}
	if not s.has("claims"):
		s["claims"] = 0
	if not s.has("wrecks"):
		s["wrecks"] = []
	return s


static func cfg_range(key: String, a: float, b: float) -> Array:
	var v: Variant = Content.cfg("sea." + key, [a, b])
	return v if typeof(v) == TYPE_ARRAY and (v as Array).size() >= 2 else [a, b]


# --- What a port has ---------------------------------------------------------------

static func level(town_id: String) -> Dictionary:
	var t: Dictionary = GameState.world.town_by_id.get(town_id, {})
	if t.is_empty():
		return {}
	return Harbour.level_for(t, Prosperity.band(town_id))


## True if the port has this level of harbour ("jetty", "harbour", "shipyard", "customs").
static func has(town_id: String, what: String) -> bool:
	return bool(level(town_id).get(what, false))


static func is_port(town_id: String) -> bool:
	return has(town_id, "harbour")


## A storm or blockade has shut the harbour (market event "harbour_closed").
static func is_closed(town_id: String) -> bool:
	if GameState.market_events == null:
		return false
	for e in GameState.market_events.events_in(town_id):
		if GameState.market_events.def_of(e).get("closes_harbour", false):
			return true
	return false


static func level_name(town_id: String) -> String:
	if has(town_id, "customs"):
		return "a port city"
	if has(town_id, "shipyard"):
		return "a harbour with a shipyard"
	if has(town_id, "harbour"):
		return "a harbour"
	if has(town_id, "jetty"):
		return "a fishing jetty"
	return ""


## Where you land at a port: the quay, in world px.
static func quay_px(town_id: String) -> Vector2:
	var w := GameState.world
	var t: Dictionary = w.town_by_id[town_id]
	var h: Dictionary = t.get("harbour", {})
	if h.is_empty():
		return w.town_position(town_id) + Vector2(0, 24)
	return w.tile_center(t.tile) + (h.quay as Vector2) - Vector2(h.dir) * w.tile_size * 1.5


# --- Lanes: danger, storms, lighthouses, havens ----------------------------------------

static func lane(li: int) -> Dictionary:
	return GameState.world.lanes[li]


## Active pirate havens: [site Dictionary] (coves not cleared, or cleared and the time is up).
static func havens() -> Array:
	var out: Array = []
	var cl: Dictionary = sea().cleared
	for s in GameState.world.sites:
		if str(s.type) == "pirate_cove" and float(cl.get(str(s.id), -1.0)) <= GameClock.total_hours:
			out.append(s)
	return out


static func clear_haven(site_id: String, days: float = -1.0) -> void:
	if days < 0.0:
		days = Content.cfg_f("sea.bounty_safe_days", 10.0)
	sea().cleared[site_id] = GameClock.total_hours + days * 24.0


## Sea danger of a lane, 1 (safe coastal water) up: the danger of the land it passes, +1 for open
## water, +1 near an uncleared pirate haven. Averaged along the lane.
static func lane_danger(li: int) -> float:
	var w := GameState.world
	var l := lane(li)
	var pts: Array = l.points
	var hv := havens()
	var hr := Content.cfg_f("sea.haven_radius_tiles", 260.0)
	var sum := 0.0
	var n := 0
	var step := 80.0
	var d := 0.0
	while d <= float(l.length) + 0.1:
		var p := SeaLanes.along(pts, d)
		var lvl := float(Danger.level_at(w.tile_center(Vector2i(p.round()))))
		for s in hv:
			if Vector2(s.tile).distance_to(p) < hr:
				lvl += 1.0
				break
		sum += lvl
		n += 1
		d += step
	return clampf(sum / maxf(1.0, n) + float(l.open), 1.0, 7.0)


## True if a lighthouse you built lights this lane (an end within its reach).
static func lit(li: int) -> bool:
	var w := GameState.world
	var l := lane(li)
	var r := Content.cfg_f("sea.lighthouse_radius_tiles", 700.0)
	for tid in sea().lights:
		if not w.town_by_id.has(tid):
			continue
		var at := Vector2(w.town_by_id[tid].tile)
		for e in [l.a, l.b]:
			if Vector2(w.town_by_id[e].tile).distance_to(at) <= r:
				return true
	return false


## Storm and night risk multiplier on a lane (lighthouses cut it for everyone).
static func light_mult(li: int) -> float:
	return 1.0 - Content.cfg_f("sea.lighthouse_cut", 0.5) if lit(li) else 1.0


## True if a storm blows at any time between hours a and b.
static func storm_between(a: float, b: float) -> bool:
	var h := a
	while h <= b:
		if Weather.state_at(h) == "storm":
			return true
		h += 3.0
	return Weather.state_at(b) == "storm"


## Lanes you know: charted round a port you bought a chart in, or sailed.
static func known_lane(li: int) -> bool:
	var s := sea()
	if s.sailed.has(li) or s.sailed.has(str(li)):
		return true
	var w := GameState.world
	var l := lane(li)
	var r := Content.cfg_f("sea.chart_radius_tiles", 900.0)
	for tid in s.charts:
		if not w.town_by_id.has(tid):
			continue
		var at := Vector2(w.town_by_id[tid].tile)
		if Vector2(w.town_by_id[l.a].tile).distance_to(at) <= r or Vector2(w.town_by_id[l.b].tile).distance_to(at) <= r:
			return true
	return false


# --- Sea charts --------------------------------------------------------------------

static func chart_price(town_id: String) -> int:
	return Content.cfg_i("sea.chart_price", 60) + 10 * Prosperity.band(town_id)


static func has_chart(town_id: String) -> bool:
	return sea().charts.has(town_id)


## Buy the sea chart at this port's harbour master: lanes and ports in reach go on your map.
static func buy_chart(town_id: String) -> String:
	if not has(town_id, "jetty"):
		return "There's no harbour master here."
	if has_chart(town_id):
		return "You already have the sea chart of these waters."
	var price := chart_price(town_id)
	if GameState.gold() < price:
		return "You can't afford the chart."
	GameState.add_gold(-price, "Sea chart", town_id)
	sea().charts[town_id] = true
	var w := GameState.world
	var r := Content.cfg_f("sea.chart_radius_tiles", 900.0)
	var ports := 0
	for t in w.towns:
		if not (t.get("harbour", {}) as Dictionary).is_empty() and Vector2(t.tile).distance_to(Vector2(w.town_by_id[town_id].tile)) <= r:
			Fog.reveal(w.town_position(t.id), 24.0)
			ports += 1
	Events.message.emit("You buy the sea chart of the waters round %s: %d ports and their lanes are on your map." % [GameState.town_name(town_id), ports])
	return ""


# --- Passage: the timetable ------------------------------------------------------------

## Departure hours (0-23) for the lane from `from`, fixed per lane and direction by the seed.
static func departure_hours(li: int, from: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, "sailings", li, from])
	var big := has(from, "customs")
	var r := cfg_range("city_departures" if big else "departures", 2 if big else 1, 3 if big else 2)
	var n := rng.randi_range(int(r[0]), int(r[1]))
	var lo := Content.cfg_i("sea.first_hour", 6)
	var hi := Content.cfg_i("sea.last_hour", 20)
	var out: Array = []
	for i in n:
		var h := rng.randi_range(lo, hi)
		if not out.has(h):
			out.append(h)
	out.sort()
	return out


## The next departure at or after `after` (game hours) for that lane: an absolute hour.
static func next_departure(li: int, from: String, after: float = -1.0) -> float:
	if after < 0.0:
		after = GameClock.total_hours
	var day0 := floorf(after / 24.0) * 24.0
	for dd in 3:
		for h in departure_hours(li, from):
			var at := day0 + dd * 24.0 + float(h)
			if at >= after + 0.25:
				return at
	return day0 + 72.0


static func voyage_hours(li: int, speed: float = -1.0) -> float:
	if speed <= 0.0:
		speed = Content.cfg_f("sea.packet_speed", 90.0)
	return float(lane(li).length) / speed


static func fare(li: int) -> int:
	var story := GameState.legacy
	if story.get("partner", "") == "council" and int(story.step) >= 10:
		var endpoints := [lane(li).a, lane(li).b]
		if story.gate in endpoints and story.isle in endpoints:
			return 0
	return roundi(Content.cfg_f("sea.fare_base", 10.0) + Content.cfg_f("sea.fare_per_100_tiles", 12.0) * float(lane(li).length) / 100.0)


## Freight for `weight` of cargo on this lane.
static func freight(li: int, weight: float) -> int:
	if weight <= 0.01:
		return 0
	return ceili(Content.cfg_f("sea.freight_per_weight_per_100", 0.1) * weight * float(lane(li).length) / 100.0)


## Fee to ship your pack animal or cart (by how much it carries).
static func animal_fee(li: int) -> int:
	var t := GameState.transport()
	if t.is_empty():
		return 0
	return ceili(Content.cfg_f("sea.animal_fee_per_capacity", 0.3) * float(t.get("capacity", 0.0)) * maxf(1.0, float(lane(li).length) / 400.0))


## What's in your pack worth, at base prices (insurance and duty are reckoned on it).
static func cargo_value(cargo: Dictionary = {}) -> int:
	if cargo.is_empty():
		cargo = GameState.cargo()
	var v := 0
	for g in cargo:
		var e := Content.get_entry("goods", g)
		if e.get("tradeable", true) and not e.get("quest_item", false):
			v += int(e.get("base_price", 0)) * int(cargo[g])
	return v


static func premium_rate(danger: float) -> float:
	return Content.cfg_f("sea.insurance_rate", 0.03) + Content.cfg_f("sea.insurance_per_danger", 0.015) * maxf(0.0, danger - 1.0) \
		+ Content.cfg_f("sea.insurance_per_claim", 0.01) * int(sea().claims)


static func passage_premium(li: int) -> int:
	return ceili(premium_rate(lane_danger(li)) * cargo_value())


## The timetable at a port: [{"to", "lane", "depart" (abs hour), "hours", "fare", "freight",
## "animal"}], soonest first. Empty at a jetty, or when the harbour is shut.
static func departures(town_id: String) -> Array:
	var out: Array = []
	if not has(town_id, "harbour") or is_closed(town_id):
		return out
	var w := GameState.world
	for nb in SeaLanes.neighbours(w, town_id):
		var to := str(nb.to)
		if not has(to, "harbour") or is_closed(to):
			continue
		var li: int = nb.lane
		out.append({"to": to, "lane": li, "depart": next_departure(li, town_id), "hours": voyage_hours(li),
			"fare": fare(li), "freight": freight(li, GameState.cargo_weight()), "animal": animal_fee(li)})
	out.sort_custom(func(a, b): return float(a.depart) < float(b.depart))
	return out


# --- Passage: booking and the voyage ----------------------------------------------------

## Why this passage can't be booked, or "". opts: {"animal": bool, "insure": bool, "bond": bool}
static func passage_problem(town_id: String, dep: Dictionary, opts: Dictionary) -> String:
	if is_closed(town_id):
		return "The harbour is shut."
	var take := bool(opts.get("animal", true))
	if not take and GameState.transport_id() != "" and GameState.base_capacity() + 0.0001 < GameState.cargo_weight():
		return "Without your %s you couldn't carry your cargo aboard." % str(GameState.transport().get("name", "animal")).to_lower()
	if not take and GameState.transport_id() != "" and sea().stabled.has(town_id):
		return "The stable here already has one of your animals. Collect it first."
	if GameState.gold() < passage_cost(dep, opts):
		return "You need %d gold for the passage." % passage_cost(dep, opts)
	return ""


static func passage_cost(dep: Dictionary, opts: Dictionary) -> int:
	var cost := int(dep.fare) + int(dep.freight)
	if bool(opts.get("animal", true)):
		cost += int(dep.animal)
	if bool(opts.get("insure", false)):
		cost += passage_premium(int(dep.lane))
	return cost


## Book a passage: pay, stable the animal if it stays behind, and roll the voyage. Returns a plan
## for sail() (the voyage card shows plan.event first), or {"why": reason}.
static func book(town_id: String, dep: Dictionary, opts: Dictionary) -> Dictionary:
	var why := passage_problem(town_id, dep, opts)
	if why != "":
		return {"why": why}
	GameState.add_gold(-passage_cost(dep, opts), "Passage", town_id)
	if not bool(opts.get("animal", true)) and GameState.transport_id() != "":
		sea().stabled[town_id] = {"transport": GameState.transport_id(), "since": GameClock.total_hours}
		GameState.player.transport = ""
		Events.transport_changed.emit("")
		Events.inventory_changed.emit()
	var li := int(dep.lane)
	var plan := {"from": town_id, "to": str(dep.to), "lanes": [li], "depart": float(dep.depart), "hours": float(dep.hours),
		"insured": bool(opts.get("insure", false)) and has(town_id, "customs"), "bond": bool(opts.get("bond", false)),
		"ship": "", "smuggle": false}
	plan["event"] = roll_event(plan, lane_danger(li), light_mult(li), false)
	GameState.stats.passages = int(GameState.stats.get("passages", 0)) + 1
	return plan


## At most one card per voyage: a storm if one blows on the way (less likely under a lighthouse),
## else a chance of pirates (more in dangerous water), a calm, fair winds or something small.
## Pure from the seed, the lanes and the hour of sailing.
static func roll_event(plan: Dictionary, danger: float, light: float, own_ship: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, "voyage", plan.lanes, int(plan.depart), own_ship])
	var a := float(plan.depart)
	var b := a + float(plan.hours)
	var night := TradingHouse.night_hours(a, b)
	if storm_between(a, b) and rng.randf() < 0.85 * light:
		return {"id": "storm"}
	if rng.randf() >= Content.cfg_f("sea.event_chance", 0.45):
		return {}
	var pirates := maxf(0.05, (danger - 2.0) * 0.5) * (1.0 + 0.5 * clampf(night / 6.0, 0.0, 1.0) * light)
	var opts := [["pirates", pirates], ["becalmed", 1.0], ["fair_winds", 1.2], ["stowaway", 0.4], ["sick_sailor", 0.3], ["bottle", 0.3]]
	var total := 0.0
	for o in opts:
		total += float(o[1])
	var r := rng.randf() * total
	for o in opts:
		r -= float(o[1])
		if r <= 0.0:
			return {"id": str(o[0])}
	return {"id": "fair_winds"}


## The card's text before you've chosen (pirates ask; everything else just happens).
static func event_text(plan: Dictionary) -> String:
	var to := GameState.town_name(str(plan.to))
	match str(plan.get("event", {}).get("id", "")):
		"pirates":
			return "Sails on the horizon, closing fast: pirates. The captain asks what you'll have him do. Pay them off with a share of the cargo, or crowd on sail and run for %s?" % to
		"storm":
			return "A storm catches you at sea. The ship rides it out, but it's a long night of green water over the deck."
		"becalmed":
			return "The wind dies and the sails hang slack for hours."
		"fair_winds":
			return "A fair wind all the way."
		"stowaway":
			return "A stowaway is found in the hold, a lad running from debts ashore."
		"sick_sailor":
			return "A sailor falls sick with fever halfway across."
		"bottle":
			return "A deckhand fishes a corked bottle out of the sea. There's a letter inside."
	return "An easy passage to %s." % to


static func needs_choice(plan: Dictionary) -> bool:
	return str(plan.get("event", {}).get("id", "")) == "pirates"


## Sail: wait for the departure, run the voyage and its card, land at the far port (customs,
## bond). `choice` answers the pirates ("tribute" or "run"). Returns {"text": what happened,
## "to": town id}. The caller moves the player to Ports.quay_px(to).
static func sail(plan: Dictionary, choice: String = "") -> Dictionary:
	var lines: Array[String] = []
	var wait := maxf(0.0, float(plan.depart) - GameClock.total_hours)
	var hours := float(plan.hours)
	var ev := str(plan.get("event", {}).get("id", ""))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, "voyage_out", plan.lanes, int(plan.depart), choice])
	var lost := {}  # good -> units lost (insurance pays on these)
	var lost_gold := 0
	match ev:
		"storm":
			var dl := cfg_range("delay_hours", 3, 8)
			var delay := rng.randf_range(float(dl[0]), float(dl[1]))
			hours += delay
			var sh := cfg_range("storm_cargo_loss", 0.03, 0.08)
			lost = _lose_share(rng.randf_range(float(sh[0]), float(sh[1])), rng, true)
			lines.append("A storm on the way: %d hours late%s." % [roundi(delay), (" and %s washed overboard" % _goods_text(lost)) if not lost.is_empty() else ""])
		"pirates":
			if choice == "run":
				if rng.randf() < Content.cfg_f("sea.run_escape", 0.55):
					lines.append("The captain crowds on sail and outruns them. Nobody breathes until they drop below the horizon.")
				else:
					lost = _lose_share(Content.cfg_f("sea.run_loss_share", 0.35), rng, false)
					lines.append("They catch you. The pirates take %s and leave you drifting." % (_goods_text(lost) if not lost.is_empty() else "nothing worth having"))
			else:
				var due := ceili(cargo_value() * Content.cfg_f("sea.tribute_share", 0.15))
				var paid := mini(due, GameState.gold())
				GameState.add_gold(-paid, "Voyage loss")
				lost_gold = paid
				if paid < due:
					lost = _lose_value(due - paid, rng)
				lines.append("You pay them off: %d gold%s. They let you pass." % [paid, (" and %s" % _goods_text(lost)) if not lost.is_empty() else ""])
				if due == 0:
					lines[-1] = "You show them an empty hold. They laugh and let you pass."
		"becalmed":
			var dl2 := cfg_range("delay_hours", 3, 8)
			var d2 := rng.randf_range(float(dl2[0]), float(dl2[1]))
			hours += d2
			lines.append("Becalmed for %d hours. Anything fresh in your pack ages on the way." % roundi(d2))
		"fair_winds":
			var er := cfg_range("early_hours", 1, 3)
			var e2 := minf(hours * 0.4, rng.randf_range(float(er[0]), float(er[1])))
			hours -= e2
			lines.append("A fair wind: you arrive %d hours early." % maxi(1, roundi(e2)))
		"stowaway":
			var g := rng.randi_range(5, 15)
			GameState.add_gold(g, "Stowaway")
			lines.append("The stowaway works his passage, and at the quay presses %d gold on you for speaking up for him." % g)
		"sick_sailor":
			if GameState.cargo_qty("medicine") > 0:
				GameState.remove_cargo("medicine", 1)
				Standing.add(str(plan.to), 6.0)
				lines.append("You give the sailor a dose of your medicine and he pulls through. The crew talk about it all over %s." % GameState.town_name(str(plan.to)))
			else:
				lines.append("Nobody aboard has medicine. The fever passes in time, but it's a grim crossing.")
		"bottle":
			lines.append(_bottle_rumour(rng))
		_:
			lines.append("An easy passage.")
	if not lost.is_empty() and bool(plan.get("insured", false)):
		var v := cargo_value(lost)
		var pay := roundi(v * Content.cfg_f("sea.insurance_payout", 0.8))
		if pay > 0:
			GameState.add_gold(pay, "Insurance")
			sea().claims = int(sea().claims) + 1
			lines.append("Your insurance pays %d gold for the loss." % pay)
	GameClock.advance(wait + maxf(0.5, hours))
	for li in plan.lanes:
		sea().sailed[int(li)] = true
	var to := str(plan.to)
	GameState.player.last_town = to
	var land := _land(to, plan, rng)
	if land != "":
		lines.append(land)
	if lost_gold > 0 or not lost.is_empty():
		GameState.stats.sea_losses = int(GameState.stats.get("sea_losses", 0)) + lost_gold + cargo_value(lost)
	Sfx.play("harbour_bell")
	return {"text": " ".join(lines), "to": to}


## Arriving at a port: customs duty (or straight into bond), and a search for contraband. A ship
## of your own landing at night may slip its cargo ashore at a beach instead (plan.smuggle).
static func _land(to: String, plan: Dictionary, rng: RandomNumberGenerator) -> String:
	if not has(to, "customs"):
		return ""
	if bool(plan.get("smuggle", false)):
		if rng.randf() < Content.cfg_f("sea.smuggle_catch", 0.2):
			var due := duty_due(GameState.cargo())
			var fine := mini(GameState.gold(), due * 2)
			GameState.add_gold(-fine, "Fine", to)
			var s := Tolls.search(to)
			return "The revenue men are waiting on the beach: a fine of %d gold. %s" % [fine, s]
		return "You run the cargo ashore on a dark beach outside %s. No duty paid." % GameState.town_name(to)
	if bool(plan.get("bond", false)):
		var moved := 0
		var room := warehouse_room(to, true)
		for g in GameState.cargo().keys():
			var e := Content.get_entry("goods", g)
			if not e.get("tradeable", true) or e.get("quest_item", false) or e.get("contraband", false):
				continue
			moved += store(to, g, GameState.cargo_qty(g), true)
		var msg := "Your goods go into the bonded warehouse at %s, duty unpaid until they leave it." % GameState.town_name(to) if moved > 0 else ""
		if room <= 0.0:
			msg = "The bonded warehouse is full."
		return msg + _customs_search(to, rng)
	var due := duty_due(GameState.cargo())
	var paid := mini(due, GameState.gold())
	GameState.add_gold(-paid, "Import duty", to)
	var msg := ""
	if due > 0:
		msg = "Customs at %s: %d gold import duty%s." % [GameState.town_name(to), paid, "" if paid >= due else " (all you had; they wave the rest)"]
		GameState.stats.duty_paid = int(GameState.stats.get("duty_paid", 0)) + paid
	return msg + _customs_search(to, rng)


static func _customs_search(to: String, rng: RandomNumberGenerator) -> String:
	if Tolls.contraband_units() == 0 or rng.randf() >= Content.cfg_f("sea.customs_search_chance", 0.4):
		return ""
	return " " + Tolls.search(to)


## Import duty on goods landed (by value, unlike tolls by weight).
static func duty_due(goods: Dictionary) -> int:
	var v := 0
	for g in goods:
		var e := Content.get_entry("goods", g)
		if e.get("tradeable", true) and not e.get("quest_item", false) and not e.get("contraband", false):
			v += int(e.get("base_price", 0)) * int(goods[g])
	return ceili(v * Content.cfg_f("sea.duty_rate", 0.1))


## Lose a share of the cargo's units (each good, rounded at random). `deck_only` (a storm): the
## light, valuable goods are below decks and safe. Returns {good: units}.
static func _lose_share(share: float, rng: RandomNumberGenerator, deck_only: bool) -> Dictionary:
	var out := {}
	for g in GameState.cargo().keys():
		var e := Content.get_entry("goods", g)
		if e.get("quest_item", false) or not e.get("tradeable", true):
			continue
		if deck_only and float(e.get("weight", 1.0)) < 1.0:
			continue
		var exact := GameState.cargo_qty(g) * share
		var n := floori(exact) + (1 if rng.randf() < exact - floorf(exact) else 0)
		n = GameState.remove_cargo(g, n)
		if n > 0:
			out[g] = n
	return out


## Lose goods worth about `value` (base prices), dearest first.
static func _lose_value(value: int, _rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	var goods: Array = GameState.cargo().keys().filter(func(g): return Content.get_entry("goods", g).get("tradeable", true) and not Content.get_entry("goods", g).get("quest_item", false))
	goods.sort_custom(func(a, b): return int(Content.get_entry("goods", a).get("base_price", 0)) > int(Content.get_entry("goods", b).get("base_price", 0)))
	var left := value
	for g in goods:
		var bp := maxi(1, int(Content.get_entry("goods", g).get("base_price", 1)))
		var n := mini(GameState.cargo_qty(g), ceili(float(left) / bp))
		n = GameState.remove_cargo(g, n)
		if n > 0:
			out[g] = n
			left -= n * bp
		if left <= 0:
			break
	return out


static func _goods_text(goods: Dictionary) -> String:
	var parts: Array = []
	for g in goods:
		parts.append("%d %s" % [int(goods[g]), str(Content.get_entry("goods", g).get("name", g)).to_lower()])
	return ", ".join(parts)


## A message in a bottle: a rumour of a wreck or a cove you haven't found. Marks it seen.
static func _bottle_rumour(rng: RandomNumberGenerator) -> String:
	var w := GameState.world
	var unseen: Array = w.sites.filter(func(s): return (str(s.type) == "shipwreck" or str(s.type) == "pirate_cove") and not Sites.is_seen(str(s.id)))
	if unseen.is_empty():
		return "It's a love letter, years old. The crew read it aloud and argue about the ending."
	var s: Dictionary = unseen[rng.randi() % unseen.size()]
	Sites.state(str(s.id)).seen = true
	Fog.reveal(w.tile_center(s.tile), 24.0)
	var near := w.nearest_town(w.tile_center(s.tile))
	return "It's a sailor's note about %s on the coast near %s. You mark it on your map." % [
		"a wreck" if str(s.type) == "shipwreck" else "a pirates' cove", str(near.get("town", {}).get("name", "?"))]


# --- Stabling ----------------------------------------------------------------------------

static func stabled_here(town_id: String) -> Dictionary:
	return sea().stabled.get(town_id, {})


static func stabling_due(town_id: String) -> int:
	var st := stabled_here(town_id)
	if st.is_empty():
		return 0
	var days := maxi(1, ceili((GameClock.total_hours - float(st.since)) / 24.0))
	return days * Content.cfg_i("sea.stabling_per_day", 3)


## Collect your animal from the stable at this port. Returns "" or why not.
static func collect_animal(town_id: String) -> String:
	var st := stabled_here(town_id)
	if st.is_empty():
		return "You have no animal stabled here."
	if GameState.transport_id() != "":
		return "You already have a %s with you." % str(GameState.transport().get("name", "")).to_lower()
	var due := stabling_due(town_id)
	if GameState.gold() < due:
		return "The stable wants %d gold before it lets your animal go." % due
	GameState.add_gold(-due, "Stable", town_id)
	GameState.player.transport = str(st.transport)
	sea().stabled.erase(town_id)
	Events.transport_changed.emit(GameState.transport_id())
	Events.inventory_changed.emit()
	return ""


# --- Warehouses (harbour and bonded) -------------------------------------------------------

static func _store_of(town_id: String, bond: bool) -> Dictionary:
	return sea()["bond" if bond else "wh"].get(town_id, {})


static func has_warehouse(town_id: String, bond: bool = false) -> bool:
	return not _store_of(town_id, bond).is_empty()


static func rent(bond: bool) -> int:
	return Content.cfg_i("sea.bond_rent_per_day" if bond else "sea.warehouse_rent_per_day", 4 if bond else 3)


## Rent a warehouse at a port (the bonded one needs a customs house). Returns "" or why not.
static func rent_warehouse(town_id: String, bond: bool = false) -> String:
	if not bond and GameState.community.stores.has(town_id):
		return "This warehouse now holds the public grain reserve."
	if not has(town_id, "customs" if bond else "harbour"):
		return "There's no %s here." % ("customs house" if bond else "harbour warehouse")
	if has_warehouse(town_id, bond):
		return "You already rent it."
	if GameState.gold() < rent(bond):
		return "You can't afford the first day's rent."
	GameState.add_gold(-rent(bond), "Warehouse rent", town_id)
	sea()["bond" if bond else "wh"][town_id] = {"goods": {}, "fresh": {}, "since": GameClock.total_hours, "owed": 0}
	return ""


## Give a warehouse up (must be empty).
static func release_warehouse(town_id: String, bond: bool = false) -> String:
	var st := _store_of(town_id, bond)
	if st.is_empty():
		return ""
	if not (st.goods as Dictionary).is_empty():
		return "Empty it first."
	if int(st.owed) > 0:
		return "Pay the %d gold you owe first." % int(st.owed)
	sea()["bond" if bond else "wh"].erase(town_id)
	return ""


static func warehouse_goods(town_id: String, bond: bool = false) -> Dictionary:
	return _store_of(town_id, bond).get("goods", {})


static func warehouse_weight(town_id: String, bond: bool = false) -> float:
	var w := 0.0
	var gs := warehouse_goods(town_id, bond)
	for g in gs:
		w += float(Content.get_entry("goods", g).get("weight", 1.0)) * int(gs[g])
	return w


static func warehouse_room(town_id: String, bond: bool = false) -> float:
	if not has_warehouse(town_id, bond):
		return 0.0
	return Content.cfg_f("sea.warehouse_capacity", 400.0) - warehouse_weight(town_id, bond)


## Put up to qty units from your pack into the warehouse. Returns units moved.
static func store(town_id: String, g: String, qty: int, bond: bool = false) -> int:
	var st := _store_of(town_id, bond)
	if st.is_empty() or int(st.owed) > 0:
		return 0
	var n := put(town_id, g, mini(qty, GameState.cargo_qty(g)), bond, Perish.made_of(Perish.pack(), g) if Perish.pack().has(g) else -1.0)
	if n > 0:
		GameState.remove_cargo(g, n)
	return n


## Add goods to a warehouse from anywhere (your pack, a ship's hold). Returns units that fit.
static func put(town_id: String, g: String, qty: int, bond: bool = false, made: float = -1.0) -> int:
	var st := _store_of(town_id, bond)
	if st.is_empty() or qty <= 0:
		return 0
	var wt := float(Content.get_entry("goods", g).get("weight", 1.0))
	var n := qty if wt <= 0.0 else mini(qty, floori((warehouse_room(town_id, bond) + 0.0001) / wt))
	if n <= 0:
		return 0
	var gs: Dictionary = st.goods
	if Perish.is_perishable(g):
		Perish.merge(st.fresh, g, int(gs.get(g, 0)), n, made)
	gs[g] = int(gs.get(g, 0)) + n
	return n


## Take goods out of a warehouse into your pack. Out of bond, the duty is paid now. Returns units.
static func take(town_id: String, g: String, qty: int, bond: bool = false) -> int:
	var st := _store_of(town_id, bond)
	if st.is_empty() or int(st.owed) > 0:
		return 0
	var gs: Dictionary = st.goods
	var n := mini(qty, int(gs.get(g, 0)))
	if bond and n > 0:
		var per := maxi(1, duty_due({g: 1}))
		n = mini(n, GameState.gold() / per)
		if n <= 0:
			Events.message.emit("You can't pay the duty to take that out of bond.")
			return 0
	var made := float(st.fresh.get(g, -1.0))
	n = GameState.add_cargo(g, n, made)
	if n <= 0:
		return 0
	if bond:
		var duty := duty_due({g: n})
		GameState.add_gold(-duty, "Import duty", town_id, g, n)
		GameState.stats.duty_paid = int(GameState.stats.get("duty_paid", 0)) + duty
	pull(town_id, g, n, bond)
	return n


## Remove goods from a warehouse (to your pack or a ship). Returns units removed.
static func pull(town_id: String, g: String, qty: int, bond: bool = false) -> int:
	var st := _store_of(town_id, bond)
	if st.is_empty():
		return 0
	var gs: Dictionary = st.goods
	var n := mini(qty, int(gs.get(g, 0)))
	if n >= int(gs.get(g, 0)):
		gs.erase(g)
		st.fresh.erase(g)
	else:
		gs[g] = int(gs[g]) - n
	return n


## Pay off what a warehouse owes. Returns "" or why not.
static func pay_warehouse(town_id: String, bond: bool = false) -> String:
	var st := _store_of(town_id, bond)
	if st.is_empty() or int(st.owed) <= 0:
		return ""
	if GameState.gold() < int(st.owed):
		return "You need %d gold." % int(st.owed)
	GameState.add_gold(-int(st.owed), "Warehouse fees", town_id)
	st.owed = 0
	return ""


# --- Lighthouses ----------------------------------------------------------------------

static func lighthouse_cost() -> Dictionary:
	return Content.cfg("sea.lighthouse_goods", {"stone": 20, "timber": 15})


## Build a lighthouse at this port (Honoured here; gold, stone and timber). Returns "" or why not.
static func build_lighthouse(town_id: String) -> String:
	if not has(town_id, "harbour"):
		return "There's no harbour here to light."
	if sea().lights.has(town_id):
		return "A lighthouse already stands here."
	if not Standing.is_at_least(town_id, Standing.HONOURED):
		return "Only a trader Honoured in %s may build on the harbour wall." % GameState.town_name(town_id)
	var gold := Content.cfg_i("sea.lighthouse_gold", 600)
	if GameState.gold() < gold:
		return "You need %d gold for the masons." % gold
	var goods := lighthouse_cost()
	for g in goods:
		if GameState.cargo_qty(g) < int(goods[g]):
			return "You need %s in your pack." % GameState.cost_text(goods)
	GameState.add_gold(-gold, "Lighthouse", town_id)
	for g in goods:
		GameState.remove_cargo(g, int(goods[g]))
	sea().lights[town_id] = true
	Standing.add(town_id, 20.0)
	Events.town_changed.emit(town_id)
	Events.message.emit("The lighthouse at %s is lit. Storms and night crossings on the lanes round it are safer, for everyone." % GameState.town_name(town_id))
	return ""


# --- Daily ------------------------------------------------------------------------------

## Each morning: warehouse rent (from your purse; unpaid rent piles up and locks the goods).
static func on_day() -> void:
	for kind in ["wh", "bond"]:
		var bond: bool = kind == "bond"
		var stores: Dictionary = sea()[kind]
		for tid in stores:
			var st: Dictionary = stores[tid]
			var due := rent(bond)
			if int(st.owed) == 0 and GameState.gold() >= due:
				GameState.add_gold(-due, "Warehouse rent", str(tid))
			else:
				st.owed = int(st.owed) + due


# --- Runtime wrecks -----------------------------------------------------------------------

## A ship went down: what's left of her cargo washes up on the nearest beach as a shipwreck site.
static func add_wreck(at_tile: Vector2, goods: Dictionary, gold: int) -> void:
	var w := GameState.world
	var c := w.chunk_of_tile(Vector2i(at_tile.round()))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([w.world_seed, "sunk", sea().wrecks.size(), int(GameClock.total_hours)])
	var spot := SeaGen._beach_spot(w, c, 6, rng, 10.0)
	if spot == Vector2i.MAX:
		return
	var id := "sunk_%d" % sea().wrecks.size()
	var keep := {}
	var share := Content.cfg_f("sea.wreck_salvage", 0.4)
	for g in goods:
		var n := floori(int(goods[g]) * share)
		if n > 0:
			keep[g] = n
	sea().wrecks.append({"id": id, "tile": [spot.x, spot.y], "goods": keep, "gold": gold})
	register_wreck(sea().wrecks[-1])


## Put a saved runtime wreck back into the world's sites.
static func register_wreck(e: Dictionary) -> void:
	var w := GameState.world
	var id := str(e.get("id", ""))
	if id == "" or w.site_by_id.has(id):
		return
	var tile := Vector2i(int(e.tile[0]), int(e.tile[1]))
	var site := {"id": id, "type": "shipwreck", "tile": tile, "goods": e.get("goods", {}), "gold": int(e.get("gold", 0))}
	w.sites.append(site)
	w.site_by_id[id] = site
	Events.site_added.emit(site)
