class_name Legacies
extends RefCounted
## Sealed samples are held in trust by the chapter, never saleable player cargo.

static func _nearest(origin: Vector2i, kind: String, fallback: String = "") -> String:
	var best := INF
	var result := fallback
	for town in GameState.world.towns:
		if town.type == kind and not town.get("island", false):
			var distance := origin.distance_to(town.tile)
			if distance < best:
				result = town.id
				best = distance
	return result


static func road_distance(a: String, b: String) -> float:
	return 0.0 if a == b else float(TradingHouse.path(a, b).get("length", INF))


static func begin() -> String:
	var s := GameState.legacy
	if not s.is_empty():
		return ""
	var w := GameState.world
	var start: Dictionary = w.town_by_id.get(GameState.player.last_town, w.towns[0])
	var best := INF
	for lane in w.lanes:
		var a: Dictionary = w.town_by_id[lane.a]
		var b: Dictionary = w.town_by_id[lane.b]
		if a.get("island", false):
			var swap := a
			a = b
			b = swap
		if a.get("island", false) or not b.get("island", false) or not Harbour.level_for(a, TownLayout.start_band(a)).harbour:
			continue
		var score: float = start.tile.distance_to(a.tile) + lane.length
		if score < best:
			best = score
			s.merge({"gate": a.id, "isle": b.id, "export": "coffee" if b.type == "island_port" else "pearls"}, true)
	if s.is_empty():
		return "No open mainland connection to an island."
	# Island starts must first return to the mainland.
	var origin: String = s.gate if start.get("island", false) else start.id
	var port := ""
	var farm := ""
	best = INF
	for t in w.towns:
		if (t.type != "fishing_port" and t.id != s.gate) or t.get("island", false):
			continue
		var approach := road_distance(origin, t.id)
		if approach == INF or road_distance(t.id, s.gate) == INF:
			continue
		for f in w.towns:
			if f.id == t.id or f.get("island", false):
				continue
			var miles := approach + 2.0 * road_distance(t.id, f.id)
			if t.type != "fishing_port":
				miles += 1e9
			# Prefer stocked farming partners, with inland granaries as fallback.
			if f.type != "farming_village":
				miles += 1e8
			if GameState.markets[t.id].available("salt") < 1 or GameState.markets[f.id].available("grain") < 1:
				miles += 1e7
			if miles < best:
				best = miles
				port = t.id
				farm = f.id
	if farm == "":
		s.clear()
		return "No connected fishing port and mainland partner on this map."
	s.merge({"port": port, "farm": farm, "step": 0, "day": GameClock.day(), "runs": 0})
	return ""


static func row() -> Array:
	return Content.single("legacies").steps[int(GameState.legacy.step)]


static func destination() -> String:
	var s := GameState.legacy
	return "" if s.is_empty() else str(s.get(row()[1], ""))


## A bearing points to a destination, never promises a walkable route.
static func tracking() -> String:
	if GameState.player.has("tracking") and (GameState.player.tracking != "mile" or FirstMile.active()):
		return GameState.player.tracking
	if FirstMile.active():
		return "mile"
	if not GameState.legacy.is_empty():
		return "coast"
	if GameState.player.has("atlas"):
		return "atlas"
	return "village" if GameState.player.has("village") else "coast"


static func objective(pos: Vector2) -> Dictionary:
	var w := GameState.world
	var tid := ""
	var title := ""
	var point := Vector2.INF
	match tracking():
		"off":
			return {}
		"mile":
			var goal := FirstMile.goal()
			tid = str(goal.town)
			title = str(goal.title)
			if tid == "":
				return {"text": title}
			if tid == GameState.current_town_id:
				point = w.town_position(tid)
				for s in TownNode.services(w.town_by_id[tid]):
					if s.tab == goal.get("tab", ""):
						point = TownNode.door_of(s.rect)
				return {"text": goal.here, "pos": point, "town": tid}
		"atlas":
			var site := survey_target()
			if site.is_empty():
				var book: Dictionary = GameState.player.get("atlas", {})
				return {"text": "J   /   " + ("Atlas complete" if book.has("ending") else ("Choose the atlas ending" if book.has("pages") else "Start The Last Atlas"))}
			title = Sites.name_of(site)
			point = w.tile_center(site.tile)
			if pos.distance_to(point) <= 5 * w.tile_size:
				var st: Dictionary = GameState.sites.get(site.id, {})
				title = "J   /   Record landmark" if st.has("prayed") or st.get("looted", false) else "E   /   Investigate " + title
				return {"text": title, "pos": point}
		"village":
			var v: Dictionary = GameState.player.get("village", {})
			if v.is_empty():
				return {"text": "J   /   Build a chest outside town"}
			if not v.has("trade"):
				tid = v.town
				title = "Invite a family"
			else:
				point = w.tile_center(village_tile())
				title = GameState.Settlement.title()
				if pos.distance_to(point) < 6 * w.tile_size:
					return {"text": "J   /   " + str(v.get("note", "Supply the founding chest")), "pos": point}
		_:
			var s := GameState.legacy
			if s.is_empty():
				return {"text": "J   /   Legacies   /   Start The Salt Road"}
			var step := int(s.step)
			tid = destination()
			title = ["Meet the fish seller", "Exchange salt", "Deliver grain", "Choose a yard", "Find a buyer", "Check the dawn exchange", "Secure freight", "Agree island terms", "Load the trial", "Check the trial ledger", "Read your chronicle", "Free Coast complete"][step]
			if tid == "":
				return {"text": "J   /   " + title}
	if tid != "":
		point = w.town_position(tid)
		if tid == GameState.current_town_id:
			return {"text": "J   /   " + title + " here", "pos": point, "town": tid}
		title += "  /  " + GameState.town_name(tid)
	var diff := point - pos
	var bearing: String = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"][posmod(roundi(diff.angle() * 4.0 / PI), 8)]
	return {"text": "%s\n%s  /  %d tiles  /  M then L" % [title, bearing, roundi(diff.length() / w.tile_size)], "pos": point, "town": tid}


static func memory(tid: String) -> String:
	var s := GameState.legacy
	if s.is_empty() or tid not in [s.port, s.farm]:
		return ""
	if int(s.step) >= 10:
		if tid == s.farm:
			var memory_line := "A passenger berth for every family. My daughter saw the island today." if s.partner == "council" else "I still drive the first cart. These days it comes home full of " + str(s.export) + "."
			return ("I wanted the depot, but your smokehouse kept us fed. " if s.yard == "smokehouse" else "You took a chance on my depot. ") + memory_line
		return "My daughter tends the smoking racks now. Even the islanders ask for our fish." if s.yard == "smokehouse" else "I kept the first sack. Now the islanders send us letters with every cart."
	if not s.has("yard"):
		return "Give me a roof to cure the catch under." if tid == s.port else "My cart comes home empty. Give us the yard and I'll carry your grain."
	if s.yard == "depot":
		return "We still lose some fish, but the cart brings bread." if tid == s.port else "Leave grain here. I'll have it at the quay by morning."
	return "Bring fish and salt. I'll cure them for the road." if tid == s.port else "I wanted that yard. Still, smoked fish will keep on my long trips."


static func need() -> int:
	return 3 if GameState.legacy.partner == "council" else 5


static func act(action: String) -> String:
	var s := GameState.legacy
	if s.is_empty() or not row()[3].has(action) or destination() != GameState.current_town_id:
		return "Check the marked destination."
	var port: Market = GameState.markets[s.port]
	var farm: Market = GameState.markets[s.farm]
	match action:
		"sample":
			if port.available("salt") < 1:
				return "The quay needs one salt. Sell some here or wait for supplies."
			port.apply_buy("salt", 1)
		"barter":
			if farm.available("grain") < 1:
				return "The farm needs grain. Return after harvest."
			farm.apply_buy("grain", 1)
			farm.apply_sell("salt", 1)
		"return":
			port.apply_sell("grain", 1)
		"smokehouse", "depot":
			if action == "smokehouse":
				if port.available("fish") < 1 or port.available("salt") < 1:
					return "Supply one fish and one salt to the port market first."
				port.apply_buy("fish", 1)
				port.apply_buy("salt", 1)
				s.buyer = _nearest(GameState.world.town_by_id[s.port].tile, "logging_camp", s.farm)
			else:
				if port.available("salt") < 1:
					return "The cart needs one salt at the port market."
				port.apply_buy("salt", 1)
				s.buyer = s.farm
			s.yard = action
		"prove":
			GameState.markets[s.buyer].apply_sell("smoked_fish" if s.yard == "smokehouse" else "salt", 1)
		"store", "freight":
			if action == "store":
				if GameState.cargo_qty("timber") < 2 or GameState.cargo_qty("tools") < 1:
					return "Bring 2 timber and 1 tools in your pack."
				GameState.remove_cargo("timber", 2)
				GameState.remove_cargo("tools", 1)
			else:
				if GameState.gold() < 60:
					return "You need 60 gold."
				GameState.add_gold(-60, "Freight rights")
			s.link = action
		"council", "merchants":
			s.partner = action
		"load", "backup", "charter":
			var good := "grain"
			var amount := need()
			if action == "backup":
				if s.yard == "depot":
					if farm.available("grain") < amount:
						return "The farm lacks grain."
					farm.apply_buy("grain", amount)
					amount = 0
				else:
					good = "smoked_fish"
					amount = 2
			if GameState.cargo_qty(good) < amount:
				return "Bring %d %s." % [amount, good]
			if action == "charter":
				if GameState.gold() < 30:
					return "Chartering costs 30 gold."
				GameState.add_gold(-30, "Charter")
			if amount > 0:
				GameState.remove_cargo(good, amount)
			s.load = good
			s.amount = amount if amount > 0 else need()
			s.due = GameClock.day() + (1 if action == "charter" else 2)
		"continue", "retire":
			if action == "retire" and not archive():
				return "Could not save the chronicle. Check disk space and try again."
			s.ending = action
	s.step = int(s.step) + 1
	if int(s.step) in [3, 4]:
		Events.town_changed.emit(s.port)
	return ""


static func service() -> String:
	var s := GameState.legacy
	if not s.has("yard"):
		return ""
	var here := GameState.current_town_id
	if s.yard == "smokehouse" and here == s.port:
		if GameState.cargo_qty("fish") < 1 or GameState.cargo_qty("salt") < 1:
			return "Bring one fish and one salt."
		GameState.remove_cargo("fish", 1)
		GameState.remove_cargo("salt", 1)
		GameState.add_cargo("smoked_fish", 1)
	elif s.yard == "depot":
		if here == s.farm and not s.has("cart"):
			var n := mini(5, GameState.cargo_qty("grain"))
			if n == 0:
				return "Bring grain to the farm."
			s.cart = GameState.remove_cargo("grain", n)
			s.arrival = GameClock.day() + 1
		elif here == s.port and s.has("cart") and GameClock.day() >= int(s.arrival):
			s.cart = int(s.cart) - GameState.add_cargo("grain", int(s.cart))
			if int(s.cart) == 0:
				s.erase("cart")
			else:
				return "Make room for the remaining grain."
	return ""


static func dawn(day: int) -> void:
	market_day(day)
	var s := GameState.legacy
	if int(s.get("step", 0)) < 5 or int(s.get("last_day", -1)) >= day:
		return
	s.last_day = day
	var port: Market = GameState.markets[s.port]
	var farm: Market = GameState.markets[s.farm]
	if port.available("salt") > 1 and farm.available("grain") > 1:
		port.apply_buy("salt", 1)
		farm.apply_sell("salt", 1)
		farm.apply_buy("grain", 1)
		port.apply_sell("grain", 1)
		s.exchange_day = day
		s.runs = int(s.runs) + 1
		if int(s.step) == 5:
			s.erase("ledger")
			s.step = 6
			Events.message.emit("The Salt Road is open. Read the carter's letter in J.")
	elif int(s.step) == 5:
		s.ledger = "Waiting for at least two salt at the port and two grain at the farm."
		return
	if int(s.step) < 9 or day < int(s.due):
		return
	var gate: Market = GameState.markets[s.gate]
	var isle: Market = GameState.markets[s.isle]
	var trial := int(s.step) == 9
	var cost := 0 if s.partner == "merchants" else (8 if s.link == "store" else 14)
	var revenue := gate.sell_price(s.export) - isle.buy_price(s.export)
	s.ledger = "Return margin %d gold / crew %d gold. " % [revenue, cost]
	if Ports.is_closed(s.gate) or Ports.is_closed(s.isle):
		s.ledger += "Harbour closed. Retrying tomorrow."
	elif isle.available(s.export) < 1 or (not trial and farm.available("grain") <= need()):
		s.ledger += "Waiting for exports or mainland grain."
	elif revenue < cost and s.partner == "council":
		s.ledger += "Short %d gold. Supply the island with exports or buy them at home. Retrying tomorrow." % (cost - revenue)
	else:
		if not trial:
			farm.apply_buy("grain", need())
		isle.apply_sell(s.load if trial else "grain", int(s.amount) if trial else need())
		isle.apply_buy(s.export, 1)
		gate.apply_sell(s.export, 1)
		s.due = day + (2 if s.link == "store" else 3)
		s.voyage_day = day
		s.sailings = int(s.get("sailings", 0)) + 1
		s.ledger += "Returned with " + str(s.export) + "."
		if s.partner == "merchants":
			# Reserved export space pays a dividend in kind, kept until collected.
			if int(s.get("share", 0)) < 3 and isle.available(s.export) > 1:
				isle.apply_buy(s.export, 1)
				s.share = int(s.get("share", 0)) + 1
		if trial:
			s.step = 10
			s.finished = day
			Events.message.emit("The Free Coast sails without you. Open J for your chronicle.")



## Optional stories are independent so taking a break never discards a commitment.
## The player dictionary already round-trips nested JSON values.
static func survey_target() -> Dictionary:
	var book: Dictionary = GameState.player.get("atlas", {})
	if not book.has("next"):
		return {}
	return GameState.world.site_by_id.get(book.next, {})


static func survey(pos: Vector2, key: String) -> String:
	var book: Dictionary = GameState.player.get("atlas", {"pages": []})
	if book.has("ending"):
		return ""
	var pages: Array = book.pages
	if pages.size() == 3:
		if key not in ["publish", "shelter"]:
			return ""
		book.ending = key
		if key == "publish":
			for town in GameState.world.towns:
				Fog.reveal(GameState.world.tile_center(town.tile), 80)
		return ""
	var w := GameState.world
	if book.has("next"):
		var site := survey_target()
		if not site.is_empty():
			if pos.distance_to(w.tile_center(site.tile)) > 5 * w.tile_size:
				return "Walk within five tiles of the blue survey marker."
			var state: Dictionary = GameState.sites.get(site.id, {})
			if not state.get("looted", false) and not state.has("prayed"):
				return "Use E to investigate the landmark first."
			pages.append({"id": site.id, "name": Sites.name_of(site), "x": site.tile.x, "y": site.tile.y})
		book.erase("next")
	GameState.player.atlas = book
	if pages.size() == 3:
		return ""
	var kind: String = ["ruin", "wreck", "shrine"][pages.size()]
	var best := INF
	for candidate in w.sites:
		if candidate.type != kind:
			continue
		var distance := pos.distance_to(w.tile_center(candidate.tile))
		if distance < best:
			book.next = candidate.id
			best = distance
	if not book.has("next"):
		# A sparse map can lack a particular kind. Never ask for a duplicate page.
		for site in w.sites:
			if site.type not in ["ruin", "wreck", "shrine", "abandoned_camp"]:
				continue
			if not pages.any(func(page): return page.id == site.id):
				book.next = site.id
				break
	return "" if book.has("next") else "No matching landmark on this map."


static func village_tile() -> Vector2i:
	var village: Dictionary = GameState.player.get("village", {})
	return Vector2i(int(village.get("x", -1)), int(village.get("y", -1)))


static func found(pos: Vector2, key: String) -> String:
	var w := GameState.world
	var village: Dictionary = GameState.player.get("village", {})
	if village.has("trade"):
		return ""
	if village.is_empty():
		var town: Dictionary = w.nearest_town(pos).town
		if GameState.current_town_id != "":
			return "Choose a campsite outside town."
		var nearest := INF
		for tile in GameState.structures:
			var distance := w.tile_of(pos).distance_to(tile)
			if distance <= 4 and distance < nearest and GameState.structure_at(tile).id == "chest":
				village = {"x": tile.x, "y": tile.y, "town": town.id, "days": 0}
				nearest = distance
		if village.is_empty():
			return "Stand beside the chest you want the settlers to use."
		GameState.player.village = village
		Events.storage_changed.emit(village_tile())
		return ""
	if key not in ["weavers", "brewers"] or GameState.current_town_id != village.town:
		return "Visit the neighbouring town to invite a family."
	village.trade = key
	village.family = Errands.person_name(village.town, 0)
	Events.storage_changed.emit(village_tile())
	return ""


static func market_day(day: int) -> void:
	var v: Dictionary = GameState.player.get("village", {})
	if not v.has("trade") or int(v.get("last", -1)) >= day:
		return
	v.last = day
	var tile := village_tile()
	if not GameState.Settlement.homes().is_empty():
		GameState.Settlement.dawn()
		return
	var st := GameState.storage_of(tile)
	var tent := false
	var fire := false
	for t in GameState.structures:
		if tile.distance_to(t) <= 6:
			tent = tent or GameState.structure_at(t).id == "tent"
			fire = fire or GameState.structure_at(t).id == "campfire"
	if not tent or not fire or not GameState.structure_at(tile).has("storage"):
		v.note = "Rebuild a chest at the flag, a tent and a campfire within six tiles."
		return
	var weaver: bool = v.trade == "weavers"
	var raw := "wool" if weaver else "grain"
	var product := "cloth" if weaver else "ale"
	var m: Market = GameState.markets[v.town]
	var independent := int(v.days) >= 3
	if independent:
		if m.available(raw) < 3 or m.sell_price(product) < m.buy_price(raw):
			v.note = "Market paused. Supply " + raw + " or buy " + product + " in town."
			return
		m.apply_buy(raw, 1)
	else:
		if int(st.get(raw, 0)) < 2 or int(st.get("smoked_fish", 0)) < 1:
			v.note = "Store 2 " + raw + " and 1 smoked fish in the founding chest for each market."
			return
		for good in [raw, "smoked_fish"]:
			st[good] = int(st[good]) - (2 if good == raw else 1)
			if int(st[good]) == 0:
				st.erase(good)
		Events.storage_changed.emit(tile)
	m.apply_sell(product, 1)
	v.days = int(v.days) + 1
	if int(v.days) == 4:
		Events.storage_changed.emit(tile)
	v.note = "Sold " + product + " to " + GameState.town_name(v.town) + "."
	if int(v.days) == 3:
		Events.message.emit("Market Square can now buy its own supplies. Check J.")
	if int(v.days) == 4:
		Events.message.emit("Your settlement held its first independent market!")


static func archive() -> bool:
	var s := GameState.legacy
	var seed_id := GameState.world.world_seed
	var record := {
		"seed": seed_id, "day": s.day, "finished": s.finished,
		"seller": Errands.person_name(s.port, 0), "carter": Errands.person_name(s.farm, 0),
		"port": GameState.town_name(s.port), "farm": GameState.town_name(s.farm),
		"gate": GameState.town_name(s.gate), "isle": GameState.town_name(s.isle),
		"yard": s.yard, "partner": s.partner, "friends": GameState.contacts.size(),
		"routes": GameState.community.routes.size(), "export": s.export
	}
	var path := "%sfounder_%s_%s.json" % [SaveSystem.slot_prefix, seed_id, Time.get_unix_time_from_system()]
	return SaveSystem._write(path, record)


static func chronicles() -> Array:
	var records := []
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with(SaveSystem.slot_prefix.get_file() + "founder_") and file.ends_with(".json"):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://" + file))
			if data is Dictionary and data.has_all(["seed", "day", "finished", "seller", "carter", "port", "farm", "gate", "isle", "yard", "partner", "friends", "routes", "export"]):
				records.append(data)
	return records
