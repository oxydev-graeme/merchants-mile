class_name WorldModel
extends RefCounted
## The generated world as pure data (no nodes). Built by WorldGen; deterministic from the seed
## plus the content files, so saves store only the seed and the things the player changed.
##
## Coordinates:
##   tile  = Vector2i grid cell (tile_size px square)
##   chunk = Vector2i block of chunk_size x chunk_size tiles; also the "macro" cell used for
##           the world map, town placement and road routing.

var world_seed: int
var size_chunks: int
var chunk_size: int
var tile_size: int

var macro := PackedByteArray()  ## biome index per chunk (row-major)
var towns: Array = []           ## Array of town Dictionaries, see WorldGen._place_towns
var town_by_id: Dictionary = {}
var roads: Array = []           ## {a, b, cells: Array[Vector2i] (chunks), points: Array[Vector2i] (tiles)}
var overrides: Dictionary = {}  ## chunk Vector2i -> {tile Vector2i -> tile index} (roads, plazas)

var _elev := FastNoiseLite.new()
var _moist := FastNoiseLite.new()
var _land_bias: float
var _edge_start: float
var _rules := PackedFloat32Array()   # 4 per biome: elev_min, elev_max, moist_min, moist_max
var _biome_tile := PackedInt32Array()
var _biome_scatter: Array = []       # per biome: Array of [tile_index, density, is_object]
var _tile_walkable: Array[bool] = []
var _tile_is_object: Array[bool] = []


func _init(p_seed: int) -> void:
	world_seed = p_seed
	size_chunks = Content.cfg_i("world.size_chunks", 192)
	chunk_size = Content.cfg_i("world.chunk_size", 16)
	tile_size = Content.cfg_i("world.tile_size", 16)
	_land_bias = Content.cfg_f("world.land_bias", 0.12)
	_edge_start = Content.cfg_f("world.edge_start", 0.65)
	for n in [_elev, _moist]:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 5
	_elev.seed = p_seed
	_elev.frequency = Content.cfg_f("world.elevation_frequency", 0.0035)
	_moist.seed = p_seed + 1013
	_moist.frequency = Content.cfg_f("world.moisture_frequency", 0.0028)
	for id in Content.ids("tiles"):
		var te := Content.get_entry("tiles", id)
		_tile_walkable.append(bool(te.get("walkable", true)))
		_tile_is_object.append(str(te.get("layer", "ground")) == "object")
	for b in Content.all("biomes"):
		var r: Dictionary = b.get("rule", {})
		_rules.append(float(r.get("elev_min", -99.0)))
		_rules.append(float(r.get("elev_max", 99.0)))
		_rules.append(float(r.get("moist_min", -99.0)))
		_rules.append(float(r.get("moist_max", 99.0)))
		_biome_tile.append(Content.index_of("tiles", str(b.get("tile", ""))))
		var sc: Array = []
		for s in b.get("scatter", []):
			var ti := Content.index_of("tiles", str(s.tile))
			sc.append([ti, float(s.density), _tile_is_object[ti]])
		_biome_scatter.append(sc)


# --- Terrain -----------------------------------------------------------------

func size_tiles() -> int:
	return size_chunks * chunk_size


func in_bounds(x: int, y: int) -> bool:
	var s := size_tiles()
	return x >= 0 and y >= 0 and x < s and y < s


## Elevation: noise plus a falloff that sinks the world edges into ocean.
func elevation(x: int, y: int) -> float:
	var s := float(size_tiles())
	var dx := absf(x / s * 2.0 - 1.0)
	var dy := absf(y / s * 2.0 - 1.0)
	var d := maxf(dx, dy)
	var edge := clampf((d - _edge_start) / (1.0 - _edge_start), 0.0, 1.0)
	return _elev.get_noise_2d(x, y) + _land_bias - edge * edge * 1.6


func moisture(x: int, y: int) -> float:
	return _moist.get_noise_2d(x, y)


## Biome index (into Content "biomes") at a tile. First rule that matches wins.
func biome_at(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return 0
	var e := elevation(x, y)
	var m := moisture(x, y)
	var n := _biome_tile.size()
	for i in n:
		var o := i * 4
		if e >= _rules[o] and e <= _rules[o + 1] and m >= _rules[o + 2] and m <= _rules[o + 3]:
			return i
	return n - 1


func biome_id(index: int) -> String:
	return str(Content.ids("biomes")[index])


func biome_walkable(index: int) -> bool:
	return _tile_walkable[_biome_tile[index]]


func biome_road_cost(index: int) -> float:
	return float(Content.entry_at("biomes", index).get("road_cost", 1.0))


## Ground tile ignoring roads and towns.
func base_tile_at(x: int, y: int) -> int:
	return _scatter(x, y)[0]


## Object tile (tree, rock...) at a tile ignoring roads and towns, or -1.
func base_object_at(x: int, y: int) -> int:
	return _scatter(x, y)[1]


## [ground, object] for a tile from its biome and scatter rules (first scatter roll that hits wins).
func _scatter(x: int, y: int) -> Array:
	var b := biome_at(x, y)
	var sc: Array = _biome_scatter[b]
	for i in sc.size():
		if hash2(x, y, world_seed + 31 * (i + 1)) < sc[i][1]:
			return [_biome_tile[b], sc[i][0]] if sc[i][2] else [sc[i][0], -1]
	return [_biome_tile[b], -1]


## The tile that decides walkability at a coordinate: an object if there is one, else ground.
## Roads and plazas override both (they clear objects).
func tile_at(x: int, y: int) -> int:
	var p := Vector2i(x, y)
	var ov: Dictionary = overrides.get(chunk_of_tile(p), {})
	if ov.has(p):
		return ov[p]
	var gs := _scatter(x, y)
	return gs[1] if gs[1] >= 0 else gs[0]


func tile_walkable(tile_index: int) -> bool:
	return _tile_walkable[tile_index]


func is_walkable(t: Vector2i) -> bool:
	return in_bounds(t.x, t.y) and _tile_walkable[tile_at(t.x, t.y)]


## True on roads, bridges and town plazas (carts are fast here, slow everywhere else).
func is_paved(t: Vector2i) -> bool:
	if not is_override(t):
		return false
	var id := str(Content.entry_at("tiles", tile_at(t.x, t.y)).get("id", ""))
	return id == "road" or id == "bridge" or id == "town_floor"


func is_override(t: Vector2i) -> bool:
	return overrides.get(chunk_of_tile(t), {}).has(t)


## Tiles for one chunk, row-major: [ground PackedInt32Array, objects PackedInt32Array (-1 = none)].
## Pure function: safe to call from a thread.
func chunk_tiles(c: Vector2i) -> Array:
	var ground := PackedInt32Array()
	var objects := PackedInt32Array()
	ground.resize(chunk_size * chunk_size)
	objects.resize(chunk_size * chunk_size)
	var ov: Dictionary = overrides.get(c, {})
	var ox := c.x * chunk_size
	var oy := c.y * chunk_size
	for ly in chunk_size:
		for lx in chunk_size:
			var p := Vector2i(ox + lx, oy + ly)
			var i := ly * chunk_size + lx
			if ov.has(p):
				ground[i] = ov[p]
				objects[i] = -1
			else:
				var gs := _scatter(p.x, p.y)
				ground[i] = gs[0]
				objects[i] = gs[1]
	return [ground, objects]


func set_override(t: Vector2i, tile_index: int) -> void:
	var c := chunk_of_tile(t)
	if not overrides.has(c):
		overrides[c] = {}
	overrides[c][t] = tile_index


# --- Coordinates -------------------------------------------------------------

func chunk_of_tile(t: Vector2i) -> Vector2i:
	return Vector2i(floori(float(t.x) / chunk_size), floori(float(t.y) / chunk_size))


func tile_of(world_pos: Vector2) -> Vector2i:
	return Vector2i(floori(world_pos.x / tile_size), floori(world_pos.y / tile_size))


func tile_center(t: Vector2i) -> Vector2:
	return Vector2((t.x + 0.5) * tile_size, (t.y + 0.5) * tile_size)


func macro_biome(c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= size_chunks or c.y >= size_chunks:
		return 0
	return macro[c.y * size_chunks + c.x]


# --- Towns -------------------------------------------------------------------

func add_town(t: Dictionary) -> void:
	towns.append(t)
	town_by_id[t.id] = t


func town_position(town_id: String) -> Vector2:
	return tile_center(town_by_id[town_id].tile)


## Nearest town to a world position: {"town": Dictionary, "distance": float px}, or {} if none.
func nearest_town(world_pos: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d := INF
	for t in towns:
		var d := world_pos.distance_to(tile_center(t.tile))
		if d < best_d:
			best_d = d
			best = t
	if best.is_empty():
		return {}
	return {"town": best, "distance": best_d}


func town_distance_tiles(a_id: String, b_id: String) -> float:
	return Vector2(town_by_id[a_id].tile).distance_to(Vector2(town_by_id[b_id].tile))


# --- Utility -----------------------------------------------------------------

## Deterministic 0..1 hash of an integer coordinate.
static func hash2(x: int, y: int, salt: int) -> float:
	var h: int = (x * 374761393 + y * 668265263 + salt * 1442695041) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777216.0
