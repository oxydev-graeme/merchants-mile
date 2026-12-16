extends RefCounted
## Founders move out of their tent into the first cottage. Homes and streets
## are stored as tile coordinates so the generated world stays reproducible.


static func config() -> Dictionary:
	return Content.single("legacies").settlement


static func data() -> Dictionary:
	return GameState.player.get("village", {})


static func title() -> String:
	return str(data().get("name", "Market Square"))


static func nearby(pos: Vector2) -> bool:
	var tile := GameState.world.tile_of(pos)
	if not data().is_empty() and tile.distance_to(Legacies.village_tile()) <= 4:
		return true
	for home in homes():
		if tile.distance_to(Vector2i(int(home.x), int(home.y))) <= 3:
			return true
	return false


static func rename_to(value: String) -> String:
	var text := value.strip_edges()
	if data().is_empty() or text.is_empty() or text.length() > 24 or not text.is_valid_filename() or GameState.world.town_by_id.has(text):
		return "Choose a name of 1 to 24 letters, spaces or numbers."
	for t in GameState.world.towns:
		if text.nocasecmp_to(t.name) == 0:
			return "A town already uses that name."
	data()["name"] = text
	Events.storage_changed.emit(Legacies.village_tile())
	return ""


static func homes() -> Array:
	return data().get("homes", [])


static func population() -> int:
	var n := 2 if data().has("family") else 0
	for i in homes().size():
		if i > 0:
			n += 2
		if int(homes()[i].batches) >= int(config().growth_batches):
			n += 1
	return n


static func stage() -> String:
	if homes().size() < 2:
		return "Camp" if homes().is_empty() else "Hamlet"
	return "Prosperous town" if population() >= 10 else "Village"


static func available() -> Array:
	var options: Array = config().families.keys()
	for home in homes():
		options.erase(home.trade)
	return options


static func next_trade() -> String:
	if int(data().get("days", 0)) < 4:
		return ""
	if homes().is_empty():
		return data().trade
	var options := available()
	if options.is_empty():
		return ""
	var selected := str(data().get("next_trade", ""))
	return selected if selected in options else options[0]


static func art(def: Dictionary, tile: Vector2i = Vector2i.MAX) -> String:
	if def.id != "cottage":
		return def.id
	var job := next_trade()
	for home in homes():
		if Vector2i(int(home.x), int(home.y)) == tile:
			job = home.trade
			break
	return config().families.get(job, {}).get("sprite", def.sprite)


static func blocker(tile: Vector2i) -> String:
	if next_trade() == "":
		return "Complete four markets first." if homes().is_empty() else "Every family has a home."
	var center := Legacies.village_tile()
	if GameState.structure_at(center).get("id") != "chest":
		return "Rebuild the founding chest first."
	if center.distance_to(tile) > float(config().radius) or center.distance_to(tile) < 3:
		return "Place the cottage 3 to %d tiles from the flag." % int(config().radius)
	for home in homes():
		if tile.distance_to(Vector2i(int(home.x), int(home.y))) < 3:
			return "Leave more room between houses."
	if not _open(tile + Vector2i.DOWN):
		return "Leave a clear tile below the front door."
	return ""


static func _open(t: Vector2i) -> bool:
	var w := GameState.world
	return GameState.structure_at(t).is_empty() and w.is_walkable(t) and (w.is_paved(t) or w.base_object_at(t.x, t.y) < 0)


## Bounded flood fill, run only when placing a cottage. Never pave over props,
## water, forage or structures. Streets can share an existing alignment.
static func road_to(tile: Vector2i) -> Array:
	var center := Legacies.village_tile()
	var start := tile + Vector2i.DOWN
	var queue: Array[Vector2i] = [start]
	var prev := {start: tile}
	var radius := float(config().radius) + 1.0
	var index := 0
	while index < queue.size():
		var here := queue[index]
		index += 1
		if here.distance_to(center) <= 1.0:
			var path := []
			while here != tile:
				path.append([here.x, here.y])
				here = prev[here]
			return path
		for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
			var q := here + dir
			if q != tile and not prev.has(q) and center.distance_to(q) <= radius and _open(q):
				prev[q] = here
				queue.append(q)
	return []


static func settle(tile: Vector2i, path: Array) -> void:
	var v := data()
	if not v.has("homes"):
		v.homes = []
		v.stock = {}
	var family := str(v.family) if v.homes.is_empty() else Errands.person_name(v.town, v.homes.size())
	var job := next_trade()
	v.homes.append({"family": family, "trade": job, "x": tile.x, "y": tile.y,
		"batches": 0, "road": path, "status": "First delivery due at dawn."})
	v.erase("next_trade")
	_pave(path, true)
	Events.storage_changed.emit(Legacies.village_tile())
	Events.message.emit("%s and the %s have moved to %s." % [family, job, title()])


static func _pave(path: Array, refresh: bool) -> void:
	var chunks := {}
	var w := GameState.world
	var street := Content.index_of("tiles", "street")
	for pair in path:
		var t := Vector2i(int(pair[0]), int(pair[1]))
		w.settlement_streets[t] = true
		if not w.is_paved(t):
			w.set_override(t, street)
			chunks[w.chunk_of_tile(t)] = t
	if refresh:
		for t in chunks.values():
			Events.world_changed.emit(t)


static func restore() -> void:
	for home in homes():
		_pave(home.road, false)


static func dawn() -> void:
	var v := data()
	var m: Market = GameState.markets[v.town]
	var before := population()
	var made := 0
	for home in homes():
		var recipe: Dictionary = config().families[home.trade]
		var raw: String = recipe.raw
		var out: String = recipe.product
		var held := int(v.stock.get(out, 0))
		var local := mini(int(recipe.qty), int(v.stock.get(raw, 0)))
		var missing := int(recipe.qty) - local
		if held >= int(config().stock_limit):
			m.apply_sell(out, 1)
			held -= 1
			v.stock[out] = held
			Prosperity.note_supply(v.town, out, 1)
		if missing > 0 and (m.available(raw) <= missing or m.buy_price(raw) * missing > m.sell_price(out)):
			home.status = "Bring %d %s to restart production." % [missing, Content.get_entry("goods", raw).name]
			continue
		if missing > 0:
			m.apply_buy(raw, missing)
		v.stock[raw] = int(v.stock.get(raw, 0)) - local
		v.stock[out] = held + 1
		home.batches = int(home.batches) + 1
		home.status = "Made 1 %s at dawn." % Content.get_entry("goods", out).name
		made += 1
	if made > 0:
		v.days = int(v.days) + 1
	v.note = "%d of %d households produced goods today." % [made, homes().size()]
	if population() > before:
		Events.message.emit("%s has grown to %d residents." % [title(), population()])
		Events.storage_changed.emit(Legacies.village_tile())


static func price(g: String, buying: bool) -> int:
	var stock := int(data().stock.get(g, 0))
	var base := float(Content.get_entry("goods", g).base_price)
	return maxi(1, roundi(base * (1.15 - 0.3 * stock / float(config().stock_limit)) * (1.1 if buying else 0.9)))


static func exchange(pos: Vector2, g: String, buying: bool) -> String:
	if not nearby(pos) or homes().is_empty():
		return "Visit the founding chest or a cottage to trade."
	var allowed := false
	for h in homes():
		var r: Dictionary = config().families[h.trade]
		if g == (r.product if buying else r.raw):
			allowed = true
	if not allowed:
		return "No family trades that here."
	var stock: Dictionary = data().stock
	var n := int(stock.get(g, 0))
	var amount := price(g, buying)
	var margin: Variant = null
	if buying:
		if n < 1 or GameState.gold() < amount or GameState.free_capacity() + 0.0001 < float(Content.get_entry("goods", g).weight):
			return "Check stock, gold and pack space."
		GameState._note_paid(g, amount)
		Perish.merge(Perish.pack(), g, GameState.cargo_qty(g), 1)
		GameState.player.cargo[g] = GameState.cargo_qty(g) + 1
		amount = -amount
	else:
		if n >= int(config().stock_limit) or GameState.cargo_qty(g) < 1:
			return "The store is full or your pack lacks that good."
		var basis := GameState.paid_avg(g)
		if basis > 0:
			margin = amount - roundi(basis)
		GameState.remove_cargo_silent(g, 1)
	stock[g] = n + (-1 if buying else 1)
	GameState.player.gold = GameState.gold() + amount
	GameState.stats.trades = int(GameState.stats.get("trades", 0)) + 1
	GameState.stats.profit = int(GameState.stats.get("profit", 0)) + amount
	GameState.record_gold(amount, "Bought" if buying else "Sold", title(), g, 1, margin)
	Events.inventory_changed.emit()
	return ""
