extends RefCounted
## Each property's private records live in the owning town's room.
const DOOR := Vector2i(7, 9)
const FIXTURES := {"bed": Vector2i(2, 2), "chest": Vector2i(2, 7), "stove": Vector2i(11, 2), "gallery": Vector2i(7, 2)}


static func local(tid: String) -> Dictionary:
	if tid != GameState.current_town_id:
		return {}
	return GameState.player.rooms.get(tid, {})


static func definition(room: Dictionary) -> Dictionary:
	return Content.single("travel").homes[int(room.get("level", 0))]


static func used(room: Dictionary) -> int:
	var total := 0
	for n in room.get("store", {}).values():
		total += int(n)
	return total


static func purchase(tid: String, what: String) -> String:
	var room := local(tid)
	if room.is_empty():
		return "Visit your home first."
	var rules := Content.single("travel")
	var level := int(room.get("level", 0))
	var price := 0
	match what:
		"upgrade":
			if level + 1 >= rules.homes.size():
				return "Already an estate."
			price = int(rules.homes[level + 1].price)
		"orchard":
			if level < 2 or room.has("orchard"):
				return "An estate can have one orchard."
			price = int(rules.orchard_cost)
		"dog":
			if GameState.player.get("dog", "") != "":
				return "You already have a companion."
			price = int(rules.dog_fee)
		_:
			return "Unknown purchase."
	if GameState.gold() < price:
		return "You need %d gold." % price
	match what:
		"upgrade": room.level = level + 1
		"orchard": room.orchard = GameClock.day()
		"dog": GameState.player.dog = "Pip"
	GameState.add_gold(-price, "Home / " + what, tid)
	return {"upgrade": "Welcome to your new home.", "orchard": "Trees planted. Apples ripen each autumn.", "dog": "Pip will follow you on the road."}[what]


static func storable(g: String) -> bool:
	var good := Content.get_entry("goods", g)
	return not good.is_empty() and not Perish.is_perishable(g) and not Gear.is_gear(g) and not good.get("quest_item", false) and not good.get("contraband", false)


static func transfer(tid: String, g: String, deposit: bool, count: int) -> String:
	var room := local(tid)
	if room.is_empty() or not storable(g) or count < 1:
		return "Only durable, ordinary goods go in this chest."
	var store: Dictionary = room.get("store", {})
	var n := int(store.get(g, 0))
	var moved := 0
	var basis: Dictionary = room.get("basis", {})
	var carried := GameState.cargo_qty(g)
	var price := GameState.paid_avg(g)
	if deposit:
		var space := int(definition(room).storage) - used(room)
		if space <= 0:
			return "Chest full."
		moved = GameState.remove_cargo(g, mini(count, space))
		if moved > 0:
			basis[g] = (float(basis.get(g, 0)) * n + price * moved) / (n + moved)
		n += moved
	else:
		moved = GameState.add_cargo(g, mini(count, n))
		if moved > 0:
			var average := (price * carried + float(basis.get(g, 0)) * moved) / (carried + moved)
			if average > 0:
				GameState.player.paid[g] = average
		n -= moved
	if n > 0:
		store[g] = n
	else:
		store.erase(g)
		basis.erase(g)
	room.basis = basis
	room.store = store
	return "Moved %d units." % moved if moved else "No room or no stock."


static func cook(tid: String, index: int) -> String:
	var recipes: Array = Content.single("travel").recipes
	if local(tid).is_empty() or index < 0 or index >= recipes.size():
		return "Visit the stove."
	var meal: Dictionary = recipes[index]
	if meal.has("heal") and GameState.health() >= GameState.health_max():
		return "You are already at full health."
	for g in meal.cost:
		if GameState.cargo_qty(g) < int(meal.cost[g]):
			return "Bring " + GameState.cost_text(meal.cost) + " in your pack."
	for g in meal.cost:
		GameState.remove_cargo(g, int(meal.cost[g]))
	if meal.has("heal"):
		GameState.heal(float(meal.heal))
	elif GameState.add_cargo(meal.good, 1) == 0:
		GameState.drop_on_ground(meal.good, 1, GameState.world.town_position(tid))
		return "Your meal is waiting in the town square."
	return "Prepared " + str(meal.name).to_lower() + "."


static func dawn(day: int) -> void:
	var rules := Content.single("travel")
	for tid in GameState.player.rooms:
		var room: Dictionary = GameState.player.rooms[tid]
		if int(room.get("tended", 0)) >= day:
			continue
		room.tended = day
		if room.has("orchard") and day > int(room.orchard) and GameState.Almanac.season(day).name == "Autumn":
			room.apples = mini(30, int(room.get("apples", 0)) + 2)
		if not room.get("keeper", false) or int(room.get("left", 0)) < 2 or GameState.Almanac.season(day).name == "Winter":
			continue
		var n := int(room.left) - 1
		if used(room) + n > definition(room).storage or GameState.gold() < rules.caretaker_fee:
			continue
		var store: Dictionary = room.get("store", {})
		var old := int(store.get(room.crop, 0))
		if room.get("basis", {}).has(room.crop):
			room.basis[room.crop] = float(room.basis[room.crop]) * old / (old + n)
		store[room.crop] = old + n
		room.store = store
		room.growth = 0
		room.left = 0
		GameState.add_gold(-int(rules.caretaker_fee), "Caretaker", tid)


static func blocked(room: Dictionary, t: Vector2i) -> bool:
	if t.x < 1 or t.x > 13 or t.y < 2 or t.y > 9:
		return true
	if t.y == 2 and (t.x in [1, 2, 6, 7, 8, 11, 12]):
		return true
	if t == Vector2i(2, 7) or t == Vector2i(1, 3) or t == Vector2i(2, 3):
		return true
	return room.get("decor", {}).get(str(t), "rug") != "rug"


static func arrange(tid: String, t: Vector2i, item: String, feet: Vector2i) -> String:
	return arrange_room(tid,local(tid),t,item,feet)


static func arrange_room(tid: String, room: Dictionary, t: Vector2i, item: String, feet: Vector2i) -> String:
	if room.is_empty():
		return "Visit your home first."
	var decor: Dictionary = room.get("decor", {})
	var stock: Dictionary = room.get("furniture", {})
	var prices: Dictionary = Content.single("travel").furniture
	var key := str(t)
	if item == "pack":
		if not decor.has(key):
			return "Choose a furnishing."
		var old: String = decor[key]
		stock[old] = int(stock.get(old, 0)) + 1
		decor.erase(key)
	else:
		if not prices.has(item) or t == feet or t == DOOR or blocked(room, t) or decor.has(key):
			return "Choose an empty floor tile."
		var price := 0 if int(stock.get(item, 0)) > 0 else int(prices[item])
		if GameState.gold() < price:
			return "Not enough gold."
		decor[key] = item
		room.decor = decor
		# Keep all open floor connected to the door, including the player's tile.
		var queue := [DOOR]
		var seen := {DOOR: true}
		while not queue.is_empty():
			var p: Vector2i = queue.pop_back()
			for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var q := p + dir
				if not seen.has(q) and not blocked(room, q):
					seen[q] = true
					queue.append(q)
		for y in range(2, 10):
			for x in range(1, 14):
				var q := Vector2i(x, y)
				if not blocked(room, q) and not seen.has(q):
					decor.erase(key)
					return "Leave a path to the door."
		for fixture in FIXTURES.values():
			if not seen.has(fixture + Vector2i.DOWN * (2 if fixture == FIXTURES.bed else 1)):
				decor.erase(key)
				return "Leave the front of each station clear."
		if price > 0:
			GameState.add_gold(-price, "Furniture / " + item, tid)
		else:
			stock[item] = int(stock[item]) - 1
	room.decor = decor
	room.furniture = stock
	return "Packed away." if item == "pack" else "Placed " + item + "."
