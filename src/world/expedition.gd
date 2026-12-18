extends RefCounted
## A pair of tower cellars shares a single maze, cache and stone door.
const SIZE := Vector2i(23, 13)
const WEST := Vector2i(1, 7)
const EAST := Vector2i(21, 5)
const CACHE := Vector2i(11, 7)
var entry: Dictionary
var other: Dictionary = {}
var island := false
var start := WEST
var gate := EAST
var floor_tiles := {}
var beacons := {}
var record: Dictionary
var title: String


static func eligible(site: Dictionary) -> bool:
	return site.type == "ruin" or str(site.id).begins_with("isle_wreck_")


static func partner(site: Dictionary) -> Dictionary:
	if site.type != "ruin":
		return {}
	var towers := GameState.world.sites.filter(func(s): return s.type == "ruin")
	var index := towers.find(site)
	if index < 0 or (index ^ 1) >= towers.size():
		return {}
	return towers[index ^ 1]


static func key(site: Dictionary, peer: Dictionary) -> String:
	return str(site.id) if peer.is_empty() or str(site.id) < str(peer.id) else str(peer.id)


func setup(site: Dictionary) -> void:
	entry = site
	island = site.type != "ruin"
	other = partner(site)
	var id := key(site, other)
	record = Sites.state(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, id, "expedition"])
	var cfg: Dictionary = Content.single("travel").expeditions
	var names: Array = cfg.islets if island else cfg.caves
	title = names[rng.randi() % names.size()]
	if island:
		start = Vector2i(3, 7)
		for y in SIZE.y:
			for x in SIZE.x:
				var p := Vector2i(x, y)
				var d := ((Vector2(p) - Vector2(11, 6)) / Vector2(9, 5)).length()
				if d < 0.93 + rng.randf() * 0.16:
					floor_tiles[p] = true
		for p in [Vector2i(rng.randi_range(8, 14), 3), Vector2i(rng.randi_range(8, 14), 9)]:
			beacons[p] = record.get("cache", false)
		for x in range(3, 19):
			floor_tiles[Vector2i(x, 7)] = true
	else:
		if site.id != id:
			start = EAST
			gate = WEST
		_carve(rng)
	record.explored = true


func _carve(rng: RandomNumberGenerator) -> void:
	var stack := [WEST]
	floor_tiles[WEST] = true
	while not stack.is_empty():
		var p: Vector2i = stack.back()
		var options := []
		for step in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var q: Vector2i = p + step * 2
			if Rect2i(Vector2i.ZERO, SIZE).has_point(q) and not floor_tiles.has(q):
				options.append(step)
		if options.is_empty():
			stack.pop_back()
		else:
			var step: Vector2i = options[rng.randi() % options.size()]
			floor_tiles[p + step] = true
			floor_tiles[p + step * 2] = true
			stack.append(p + step * 2)


func light(at: Vector2i) -> bool:
	if not beacons.has(at) or beacons[at]:
		return false
	beacons[at] = true
	return true


func claim(at: Vector2i) -> int:
	if beacons.values().has(false) or at != CACHE or record.get("cache", false):
		return 0
	record.cache = true
	var cfg: Dictionary = Content.single("travel").expeditions
	var reward := int(cfg.island_gold if island else cfg.cave_gold)
	GameState.add_gold(reward, title)
	return reward


func passage(at: Vector2i) -> Dictionary:
	if other.is_empty() or at != gate or not record.get("cache", false):
		return {}
	record.passage = true
	Sites.state(other.id).seen = true
	return other
