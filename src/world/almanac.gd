extends RefCounted

static func length() -> int:
	return maxi(1, int(Content.single("travel").days))


static func season(day: int) -> Dictionary:
	var seasons: Array = Content.single("travel").seasons
	return seasons[floori((day - 1.0) / length()) % seasons.size()]


static func date(day: int) -> int:
	return 1 + (day - 1) % length()


static func fair(day: int) -> bool:
	return date(day) == length()


static func roll(site: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, str(site.id), "heirloom"])
	var data := Content.single("travel")
	var item: Dictionary = data.relics[rng.randi_range(0, data.relics.size() - 1)].duplicate()
	var rank := 0
	var chance := rng.randi_range(0, 99)
	while rank < data.rarities.size() - 1 and chance >= data.rarities[rank].threshold:
		rank += 1
	var other: Array = data.affixes.keys()
	other.erase(item.stat)
	var affix: String = other[rng.randi_range(0, other.size() - 1)]
	item.name += " " + str(data.affixes[affix])
	item.rank = rank
	item.stats = {}
	item.stats[item.stat] = int(item.power) + rank + rng.randi_range(0, 2)
	item.stats[affix] = 1 + rank
	item.source = str(site.id)
	item.origin = Sites.name_of(site)
	return item


static func chart() -> Dictionary:
	var id: String = GameState.player.get("treasure_site", "")
	var target: Dictionary = GameState.world.site_by_id.get(id, {})
	return {} if target.is_empty() or Sites.is_spent(target) else target


static func take_chart(tid: String) -> String:
	if tid != GameState.current_town_id or not GameState.world.town_by_id.has(tid) or not chart().is_empty():
		return "Check your current chart."
	var origin: Vector2i = GameState.world.town_by_id[tid].tile
	var best := INF
	var id := ""
	for site in GameState.world.sites:
		if site.type != "ruin" or Sites.is_spent(site):
			continue
		var distance := origin.distance_to(site.tile)
		if distance < best:
			best = distance
			id = site.id
	if id == "":
		return "Every ruined tower has been searched."
	GameState.player.treasure_site = id
	return "Follow the golden X on the map and search the tower."


static func discover(site: Dictionary) -> String:
	if site.has("goods") or site.type not in ["ruin", "abandoned_camp", "wreck"]:
		return ""
	var p := GameState.player
	var id := str(site.id)
	if p.relics.has(id):
		return ""
	if not p.relics.is_empty() and site.type != "ruin" and hash([id, GameState.world.world_seed]) % 3 != 0:
		return ""
	var item := roll(site)
	if id == p.get("treasure_site", ""):
		if item.rank == 0:
			item.rank = 1
			for key in item.stats:
				item.stats[key] = int(item.stats[key]) + 1
		p.erase("treasure_site")
	p.relics[id] = item
	return " Relic found: %s. Open Pack > Relics." % item.name


static func bonus(stat: String) -> int:
	var p := GameState.player
	var total := 0
	for key in p.get("worn_relics", {}).values():
		total += int(p.relics[key].stats.get(stat, 0))
	return total


static func equip(id: String) -> String:
	var p := GameState.player
	if not p.relics.has(id):
		return "Unknown relic."
	var item: Dictionary = p.relics[id]
	var old: String = p.worn_relics.get(item.slot, "")
	var current: Dictionary = p.relics.get(old, {}).get("stats", {})
	var extra := 0 if old == id else int(item.stats.get("capacity", 0))
	if GameState.cargo_weight() > GameState.capacity() - int(current.get("capacity", 0)) + extra + 0.0001:
		return "Unload cargo first. Your pack would be too heavy."
	if old == id:
		p.worn_relics.erase(item.slot)
	else:
		p.worn_relics[item.slot] = id
	p.health = minf(GameState.health(), GameState.health_max())
	Events.inventory_changed.emit()
	return ""


static func buy_room(tid: String) -> String:
	var price := int(Content.single("travel").room_cost)
	if tid != GameState.current_town_id or not GameState.world.town_by_id.has(tid):
		return "Visit the inn first."
	if GameState.player.rooms.has(tid):
		return "You own this room."
	if GameState.gold() < price:
		return "You need %d gold." % price
	GameState.player.rooms[tid] = {"since": GameClock.day()}
	GameState.add_gold(-price, "Inn room purchase", tid)
	return ""


static func plant(tid: String, good: String) -> String:
	var crops: Dictionary = Content.single("travel").crops
	if not crops.has(good) or tid != GameState.current_town_id or not GameState.player.rooms.has(tid):
		return "Visit your own room to plant."
	var room: Dictionary = GameState.player.rooms[tid]
	if room.has("crop"):
		return "Harvest the existing crop first."
	if season(GameClock.day()).name == "Winter":
		return "Wait until spring to plant."
	if GameState.remove_cargo(good, 1) != 1:
		return "Bring one " + good + " to plant."
	room.crop = good
	room.growth = 0
	room.left = 0
	return "Planted " + good + "."


static func grow(day: int) -> void:
	var current := season(day)
	if current.name == "Winter":
		return
	for room in GameState.player.rooms.values():
		if not room.has("crop") or int(room.left) > 0 or day <= int(room.get("last", 0)):
			continue
		var crop: Dictionary = Content.single("travel").crops[room.crop]
		room.last = day
		room.growth = int(room.growth) + 1
		if room.growth >= crop.days:
			room.left = (int(crop.yield) + (2 if current.name == crop.season else 0)) * int(Content.single("travel").homes[int(room.get("level", 0))].plots)


static func harvest(tid: String) -> String:
	if tid != GameState.current_town_id or not GameState.player.rooms.has(tid):
		return "Return to your room."
	var room: Dictionary = GameState.player.rooms[tid]
	if int(room.get("left", 0)) < 1:
		return "Nothing is ripe yet."
	var good: String = room.crop
	var taken := GameState.add_cargo(good, int(room.left))
	room.left = int(room.left) - taken
	if room.left == 0:
		room.erase("crop")
	return "Harvested %d %s." % [taken, good] if taken else "Make space in your pack."
