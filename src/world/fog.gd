class_name Fog
extends RefCounted
## Map fog: the map starts hidden and fills in as you explore. One byte per chunk in
## GameState.explored (1 = seen). Walking reveals the chunks within `fog.sight_tiles` of you
## (main calls reveal twice a second); a town's tavern sells a copy of the local map, which
## reveals `fog.map_radius_tiles` round it (once per town, GameState.player.maps).
## Only the map is fogged; the world itself is always there to walk into.
## A town shows on the map once its ground is explored, or once you know something about it
## (visited, prices heard in a tavern or from a trader, a quest that sends you there).
## Saved as deflated, base64 bytes (a few hundred bytes for a whole world).


static func _n() -> int:
	return GameState.world.size_chunks


static func reset() -> void:
	GameState.explored = PackedByteArray()
	GameState.explored.resize(_n() * _n())
	GameState.explored.fill(0)


static func _ensure() -> void:
	if GameState.explored.size() != _n() * _n():
		reset()


static func is_explored_chunk(c: Vector2i) -> bool:
	var n := _n()
	if c.x < 0 or c.y < 0 or c.x >= n or c.y >= n:
		return false
	_ensure()
	return GameState.explored[c.y * n + c.x] != 0


static func is_explored(pos: Vector2) -> bool:
	var w := GameState.world
	return is_explored_chunk(w.chunk_of_tile(w.tile_of(pos)))


## Reveal every chunk whose centre is within `radius_tiles` of `pos` (world px), plus the one
## you stand in. Returns how many chunks were newly revealed.
static func reveal(pos: Vector2, radius_tiles: float) -> int:
	_ensure()
	var w := GameState.world
	var n := _n()
	var cs := float(w.chunk_size)
	var ct := pos / w.tile_size
	var r := radius_tiles + cs * 0.5
	var c0 := w.chunk_of_tile(w.tile_of(pos))
	var span := ceili(r / cs) + 1
	var fresh := 0
	for dy in range(-span, span + 1):
		for dx in range(-span, span + 1):
			var c := c0 + Vector2i(dx, dy)
			if c.x < 0 or c.y < 0 or c.x >= n or c.y >= n:
				continue
			var mid := Vector2((c.x + 0.5) * cs, (c.y + 0.5) * cs)
			if c != c0 and mid.distance_to(ct) > r:
				continue
			var i := c.y * n + c.x
			if GameState.explored[i] == 0:
				GameState.explored[i] = 1
				fresh += 1
	return fresh


static func explored_count() -> int:
	var k := 0
	for b in GameState.explored:
		k += 1 if b != 0 else 0
	return k


## Fraction of the land (walkable chunks) you have seen, 0..1.
static func explored_fraction() -> float:
	_ensure()
	var w := GameState.world
	var land := 0
	var seen := 0
	for i in w.macro.size():
		if w.biome_walkable(w.macro[i]):
			land += 1
			seen += 1 if GameState.explored[i] != 0 else 0
	return float(seen) / maxf(1.0, land)


## True if the town should show on the map.
static func town_known(town_id: String) -> bool:
	var w := GameState.world
	var t: Dictionary = w.town_by_id.get(town_id, {})
	if t.is_empty():
		return false
	if GameState.player.get("village", {}).get("town", "") == town_id or Legacies.destination() == town_id:
		return true
	if FirstMile.active() and town_id in [str(FirstMile.goal().town), str(FirstMile.state().tip.get("to", ""))]:
		return true
	if GameState.visited.has(town_id) or GameState.known_prices.has(town_id) or is_explored_chunk(w.chunk_of_tile(t.tile)):
		return true
	if GameState.quests:
		for q in GameState.quests.active:
			var d: Dictionary = q.get("data", {})
			if str(d.get("target", "")) == town_id or str(d.get("road_to", "")) == town_id:
				return true
	return false


# --- Maps for sale -----------------------------------------------------------------

static func map_price(town_id: String) -> int:
	return Content.cfg_i("fog.map_price", 40) + Content.cfg_i("fog.map_price_per_band", 10) * Prosperity.band(town_id)


static func has_map(town_id: String) -> bool:
	return GameState.player.get("maps", {}).has(town_id)


## Buy the local map in a town. Returns "" or why not.
static func buy_map(town_id: String) -> String:
	if has_map(town_id):
		return "You already have the map of these parts."
	var price := map_price(town_id)
	if GameState.gold() < price:
		return "You can't afford the map."
	GameState.add_gold(-price, "Map", town_id)
	if not GameState.player.has("maps"):
		GameState.player["maps"] = {}
	GameState.player.maps[town_id] = true
	var k := reveal(GameState.world.town_position(town_id), Content.cfg_f("fog.map_radius_tiles", 640.0))
	Events.message.emit("You buy a map of the country round %s. It fills in %d stretches of your own." % [GameState.town_name(town_id), k] if k > 0 \
		else "You buy a map of the country round %s, but you've seen it all already." % GameState.town_name(town_id))
	return ""


# --- Saving and the map overlay ------------------------------------------------------

static func to_save() -> String:
	_ensure()
	return Marshalls.raw_to_base64(GameState.explored.compress(FileAccess.COMPRESSION_DEFLATE))


static func from_save(s: String) -> void:
	reset()
	if s == "":
		return
	var raw := Marshalls.base64_to_raw(s).decompress(_n() * _n(), FileAccess.COMPRESSION_DEFLATE)
	if raw.size() == _n() * _n():
		GameState.explored = raw


## One pixel per chunk: clear where explored, dark where not, a softer edge next to explored ground.
static func overlay_image() -> Image:
	_ensure()
	var n := _n()
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var dark := Color("#15140f")
	for cy in n:
		for cx in n:
			if GameState.explored[cy * n + cx] != 0:
				img.set_pixel(cx, cy, Color(0, 0, 0, 0))
				continue
			var edge := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if is_explored_chunk(Vector2i(cx, cy) + d):
					edge = true
					break
			img.set_pixel(cx, cy, Color(dark, 0.7 if edge else 0.94))
	return img
