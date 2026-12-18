extends RefCounted
## Permanent decisions. The journal previews each cost before calling these commands.


const Promises := preload("res://src/quests/promises.gd")
const Stories := preload("res://src/quests/stories.gd")


static func empty() -> Dictionary:
	return {"stories": {}, "stores": {}, "routes": [], "last": -1}


static func cfg() -> Dictionary:
	return Content.single("legacies").community


static func needs_medicine() -> bool:
	return GameState.health() <= GameState.health_max() * float(cfg().health_threshold)


static func can_help(person: Dictionary) -> bool:
	return Promises.status(person) != "late" and not person.has("helped") and int(person.day) < GameClock.day() and (
		needs_medicine() or GameState.gold() < int(cfg().relief_gold))


static func established(person: Dictionary) -> bool:
	return person.has("shop") and int(person.sales) >= int(cfg().shop_sales)


static func relief_amount(person: Dictionary) -> int:
	var bonus := int(Promises.cfg().relief_bonus) if Promises.status(person) == "kept" else 0
	return bonus + int(cfg().relief_gold) + (int(cfg().merchant_bonus) if established(person) else 0)


static func aid(person: Dictionary) -> String:
	if not can_help(person):
		return "No emergency aid available."
	person.helped = GameClock.day()
	var name := Errands.person_name(person.town, int(person.index))
	if needs_medicine():
		GameState.heal(GameState.health_max())
		return name + " sent medicine. Your health is restored."
	var amount := relief_amount(person)
	GameState.add_gold(amount, "Help from " + name, person.town)
	if established(person):
		return "%s sent %d gold. 'The stall you paid for kept me afloat. Now it is my turn.'" % [name, amount]
	return "%s sent %d gold." % [name, amount]


static func sponsor(person: Dictionary) -> String:
	var cost := int(cfg().shop_cost)
	if person.has("shop") or int(person.count) < int(cfg().favours) or GameState.current_town_id != person.town:
		return "Visit a resident you have helped often enough."
	if GameState.gold() < cost:
		return "You need %d gold for the stall." % cost
	GameState.add_gold(-cost, "Market stall / " + Errands.person_name(person.town, int(person.index)), person.town)
	person.shop = GameClock.day()
	person.sales = 0
	return ""


static func release(tr: Dictionary) -> String:
	if not GameState.traders.has(tr) or Fleet.is_ship(tr) or int(tr.trips) < int(cfg().trips):
		return "Choose an experienced overland trader."
	GameState.traders.erase(tr)
	tr.independent = true
	tr.baseline = int(tr.trips)
	tr.released = GameClock.day()
	GameState.community.routes.append(tr)
	Events.traders_changed.emit()
	return ""


static func dedicate(tid: String) -> String:
	if tid != GameState.current_town_id or not Ports.has_warehouse(tid):
		return "Visit your rented harbour warehouse."
	var why := Ports.release_warehouse(tid)
	if why != "":
		return why
	GameState.community.stores[tid] = {"day": GameClock.day(), "grain": 0, "served": 0}
	return ""


static func protected_tile(tile: Vector2i) -> bool:
	var station: Dictionary = GameState.community.get("station", {})
	return station.get("tiles", []).has("%d,%d" % [tile.x, tile.y])


static func station(pos: Vector2) -> String:
	var v: Dictionary = GameState.player.get("village", {})
	var center := Legacies.village_tile()
	if GameState.community.has("station") or int(v.get("days", 0)) < 4 or GameState.world.tile_of(pos).distance_to(center) > 4:
		return "Stand at an independent Market Square."
	if not GameState.storage_of(center).is_empty():
		return "Empty the founding chest first."
	var lots := {}
	for t in GameState.structures:
		var id := str(GameState.structure_at(t).id)
		if t.distance_to(center) <= 6 and (id in ["tent", "campfire"] or (id == "chest" and t == center)):
			if not lots.has(id) or t.distance_to(center) < center.distance_to(lots[id]):
				lots[id] = t
	if lots.size() != 3:
		return "Rebuild the founding chest, tent and campfire first."
	GameState.community.station = {"town": v.town, "day": GameClock.day(),
		"tiles": lots.values().map(func(t): return "%d,%d" % [t.x, t.y])}
	Events.storage_changed.emit(center)
	return ""


static func dawn(day: int) -> void:
	var c := GameState.community
	if int(c.last) >= day:
		return
	c.last = day
	for tid in c.stores:
		var store: Dictionary = c.stores[tid]
		var market: Market = GameState.markets[tid]
		var target := int(cfg().reserve)
		if market.available("grain") > target and int(store.grain) < target:
			market.apply_buy("grain", 1)
			store.grain = int(store.grain) + 1
		elif market.available("grain") < target and int(store.grain) > 0:
			market.apply_sell("grain", 1)
			store.grain = int(store.grain) - 1
			store.served = int(store.served) + 1
			Prosperity.note_supply(tid, "grain", 1)
	Promises.dawn(day)
	Stories.harvest()
	Stories.dispense()
	for person in GameState.contacts.values():
		if not person.has("shop"):
			continue
		var market: Market = GameState.markets[person.town]
		for batch in range(1 + Stories.extra_batches(person)):
			if market.available("wool") <= 1:
				break
			market.apply_buy("wool", 1)
			market.apply_sell("cloth", 1)
			person.sales = int(person.sales) + 1
			if int(person.sales) == int(cfg().shop_sales):
				Events.message.emit(Errands.person_name(person.town, int(person.index)) + " now runs an established cloth shop.")
	if GameState.player.get("atlas", {}).get("ending") == "publish":
		_competition(day)


## A rival follows one published road per day and takes its best profitable shipment.
static func _competition(day: int) -> void:
	var roads := GameState.world.roads
	if roads.is_empty():
		return
	var road: Dictionary = roads[day % roads.size()]
	var best := 0
	var trade := {}
	for pair in [[road.a, road.b], [road.b, road.a]]:
		var source: Market = GameState.markets[pair[0]]
		var dest: Market = GameState.markets[pair[1]]
		for g in source.goods():
			if source.available(g) < 2 or not dest.stock.has(g) or not Content.get_entry("goods", g).get("tradeable", true):
				continue
			var gain := dest.sell_price(g) - source.buy_price(g)
			if gain > best:
				best = gain
				trade = {"from": pair[0], "to": pair[1], "good": g, "day": day}
	if best > 0:
		GameState.markets[trade.from].apply_buy(trade.good, 1)
		GameState.markets[trade.to].apply_sell(trade.good, 1)
		GameState.community.rival = trade
