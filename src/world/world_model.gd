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
var rivers: Array = []          ## {cells: Array[Vector2i] (chunks), lake: bool, points: Array[Vector2] (tiles)}
var sites: Array = []           ## places of interest, {id, type, tile} (see Sites)
var site_by_id: Dictionary = {}
var _site_chunk := Vector2i.MAX
var _site_count := -1
var _nearby_sites: Array = []
var river_chunks: Dictionary = {}  ## chunk -> true where a river runs (towns keep clear)
var bridges: Array = []        ## road bridges, {mid, from, to, vertical} (tiles); each has a toll (Tolls)
var bridge_tiles: Dictionary = {}  ## deck tile Vector2i -> index into bridges
var fords: Array = []          ## Vector2i: the middle of each ford, a slow toll-free crossing (Tolls)
var settlement_streets: Dictionary = {}  # One-cell paths need their full paving visible.
var overrides: Dictionary = {}  ## chunk Vector2i -> {tile Vector2i -> tile index} (roads, plazas)
const CUTTABLE := ["tall_grass", "flowers", "berry_bush", "berry_bush_bare", "herb_patch", "herb_patch_bare", "glowcap", "glowcap_bare", "cactus"]
var cleared: Dictionary = {}  ## Permanently scythed ground, indexed by tile.
var removed: Dictionary = {}    ## tile Vector2i -> game hour it grows back (INF: never): trees felled, rocks mined (saved)
var regrowing: Dictionary = {}  ## tile Vector2i -> GameClock hour it fruits again: a picked bush shows its "bare" tile (saved)
var _bare_of: Dictionary = {}   ## tile index -> its "bare" tile index (from the mine block), filled lazily
var isles: Array = []          ## islands raised out of the sea after the main pass (SeaGen): [x, y, r2 (tiles), height]
var lanes: Array = []          ## sea lanes between ports (SeaLanes): {a, b, cells, points, length, open, coastal}
var lanes_of: Dictionary = {}  ## town id -> [lane index]

## Props (data/props.json) are big y-sorted things: large trees, boulders, crags. At most one per
## PROP_CELL x PROP_CELL block of tiles. The footprint is placed at a random spot in the block
## but never touches the block's last row or column, so neighbouring props always have a
## one-tile gap between them (forests stay walkable however dense they look).
const PROP_CELL := 3

var _elev := FastNoiseLite.new()
var _moist := FastNoiseLite.new()
var _land_bias: float
var _edge_start: float
var _rules := PackedFloat32Array()   # 4 per biome: elev_min, elev_max, moist_min, moist_max
var _biome_tile := PackedInt32Array()
var _biome_scatter: Array = []       # per biome: Array of [tile_index, density, is_object, clump]
var _biome_props: Array = []         # per biome: Array of [prop_index, density, clump]
var _prop_fp: Array[Vector2i] = []   # footprint (tiles) per prop index
var _prop_any_ground: Array[bool] = []
var _clump := FastNoiseLite.new()    # low-frequency noise that groups scatter into clumps
var _prop_cache: Dictionary = {}     # block Vector2i -> prop Dictionary ({} = none)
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
	_clump.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_clump.fractal_octaves = 2
	_clump.seed = p_seed + 2027
	_clump.frequency = Content.cfg_f("world.clump_frequency", 0.06)
	for p in Content.all("props"):
		var fp: Array = p.get("footprint", [1, 1])
		_prop_fp.append(Vector2i(int(fp[0]), int(fp[1])))
		_prop_any_ground.append(bool(p.get("any_ground", false)))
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
			sc.append([ti, float(s.density), _tile_is_object[ti], float(s.get("clump", 0.0))])
		_biome_scatter.append(sc)
		var pr: Array = []
		for s in b.get("props", []):
			pr.append([Content.index_of("props", str(s.id)), float(s.density), float(s.get("clump", 0.0))])
		_biome_props.append(pr)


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
	var n := _elev.get_noise_2d(x, y)
	var e := n + _land_bias - edge * edge * 1.6
	for b in isles:  # an island: out at sea the ground rises toward low, rolling land
		var ddx := float(x) - float(b[0])
		var ddy := float(y) - float(b[1])
		var d2 := ddx * ddx + ddy * ddy
		if d2 < float(b[2]):
			var k := clampf((1.0 - sqrt(d2 / float(b[2]))) * 2.4, 0.0, 1.0)
			e = lerpf(e, float(b[3]) + n * 0.55, k * k * (3.0 - 2.0 * k))
	return e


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


# One seeded woodland landmark per district at most. The inset keeps
# neighbouring districts from putting two houses beside the same road.
const MANOR_DISTRICT := 320
const MANOR_MARGIN := 80
var manor_doors := {}
var _manor_clear := {}
var _manors_ready := false

static func woodland_kind(roll: int) -> String:
	if roll % 11 != 0:
		return ""
	if roll % 23 == 0:
		return ["Stones", "", "Fox"][roll % 3]
	return "Caps" if roll % 4 == 0 else ""


func prepare_manors() -> void:
	if _manors_ready:
		return
	_manors_ready = true
	for y in range(0, size_tiles(), MANOR_DISTRICT):
		for x in range(0, size_tiles(), MANOR_DISTRICT):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([world_seed,x,y,"manor"])
			var last := MANOR_DISTRICT - MANOR_MARGIN - 1
			for attempt in 32:
				var door := Vector2i(x,y) + Vector2i(rng.randi_range(MANOR_MARGIN,last),rng.randi_range(MANOR_MARGIN,last))
				if not in_bounds(door.x+3,door.y+3) or biome_id(biome_at(door.x,door.y))!="forest":
					continue
				if not _manor_site(door):
					continue
				manor_doors[door] = rng.randi_range(0,2)
				for dy in range(-3,4):
					for dx in range(-2,3):
						var cell := door + Vector2i(dx,dy)
						_manor_clear[cell] = true
						invalidate_props(cell)
				break


func _manor_site(door: Vector2i) -> bool:
	for town in towns:
		if town.tile.distance_to(door) < town_radius_px(town)/tile_size + 8:
			return false
	for site in sites:
		if site.tile.distance_to(door) < 6:
			return false
	for dy in range(-2,3):
		for dx in range(-1,2):
			var t := door + Vector2i(dx,dy)
			if is_override(t) or not tile_walkable(_scatter_ground(t.x,t.y)):
				return false
	return true


func manor_rect(door: Vector2i) -> Rect2:
	return Rect2(tile_center(door)-Vector2(18,20),Vector2(36,20))


## Ground tile ignoring roads and towns.
func base_tile_at(x: int, y: int) -> int:
	return _scatter(x, y)[0]


## Object tile (tree, rock...) at a tile ignoring roads and towns, or -1.
func base_object_at(x: int, y: int) -> int:
	return _scatter(x, y)[1]


## [ground, object] for a tile from its biome and scatter rules (first scatter roll that hits wins).
## Objects are cleared under props and where the player has mined them away.
func _scatter(x: int, y: int) -> Array:
	var b := biome_at(x, y)
	var sc: Array = _biome_scatter[b]
	for i in sc.size():
		if hash2(x, y, world_seed + 31 * (i + 1)) < sc[i][1] * clump_factor(x, y, sc[i][3], i):
			if not sc[i][2]:
				return [sc[i][0], -1]
			if _manor_clear.has(Vector2i(x, y)) or removed.has(Vector2i(x, y)) or not prop_covering(Vector2i(x, y)).is_empty():
				return [_biome_tile[b], -1]
			if cleared.has(Vector2i(x, y)) and Content.entry_at("tiles", sc[i][0]).id in CUTTABLE:
				return [_biome_tile[b], -1]
			if regrowing.has(Vector2i(x, y)):
				return [_biome_tile[b], bare_of(sc[i][0])]
			return [_biome_tile[b], sc[i][0]]
	return [_biome_tile[b], -1]


## The tile a picked object turns into while it regrows (its mine block's "bare"), or -1 for none.
func bare_of(tile_index: int) -> int:
	if not _bare_of.has(tile_index):
		var bare := str(Content.entry_at("tiles", tile_index).get("mine", {}).get("bare", ""))
		_bare_of[tile_index] = Content.index_of("tiles", bare) if bare != "" else -1
	return int(_bare_of[tile_index])


## Ground tile from biome and scatter only (ignores objects, so it never looks at props).
func _scatter_ground(x: int, y: int) -> int:
	var b := biome_at(x, y)
	var sc: Array = _biome_scatter[b]
	for i in sc.size():
		if hash2(x, y, world_seed + 31 * (i + 1)) < sc[i][1] * clump_factor(x, y, sc[i][3], i):
			return _biome_tile[b] if sc[i][2] else sc[i][0]
	return _biome_tile[b]


## Multiplier on a scatter density that groups things into clumps: 1 when `strength` is 0;
## at strength 1 it ranges from 0 (bare ground between clumps) to ~2.4 (in the thick of one).
## `salt` gives each scatter rule its own clumps, so rocks and trees don't share them.
func clump_factor(x: int, y: int, strength: float, salt: int) -> float:
	if strength <= 0.0:
		return 1.0
	var n := _clump.get_noise_2d(x + salt * 1733, y - salt * 977)
	var f := smoothstep(-0.2, 0.45, n) * 2.4
	return lerpf(1.0, f, strength)


# --- Props (big trees, boulders, crags) -----------------------------------------

## The prop whose block is `block` (tile // PROP_CELL), or {}: {"prop": index, "anchor": top-left
## tile, "size": footprint, "variant": int, "nudge": px x offset}. Pure apart from a cache.
func prop_in_block(block: Vector2i) -> Dictionary:
	if _prop_cache.has(block):
		return _prop_cache[block]
	if _prop_cache.size() > 40000:
		_prop_cache.clear()
	var out := _roll_prop(block)
	_prop_cache[block] = out
	return out


func _roll_prop(block: Vector2i) -> Dictionary:
	var a := block * PROP_CELL
	if not in_bounds(a.x, a.y):
		return {}
	var b := biome_at(a.x, a.y)
	var pr: Array = _biome_props[b]
	for i in pr.size():
		if hash2(block.x, block.y, world_seed + 503 + 19 * i) >= pr[i][1] * clump_factor(a.x, a.y, pr[i][2], 40 + i):
			continue
		var pi: int = pr[i][0]
		var fp := _prop_fp[pi]
		a += Vector2i(int(hash2(block.x, block.y, world_seed + 613) * (PROP_CELL - fp.x)),
			int(hash2(block.x, block.y, world_seed + 614) * (PROP_CELL - fp.y)))
		if removed.has(a):
			return {}
		for dy in fp.y:
			for dx in fp.x:
				var t := a + Vector2i(dx, dy)
				if not in_bounds(t.x, t.y) or is_override(t) or _manor_clear.has(t):
					return {}
				if not _prop_any_ground[pi] and (biome_at(t.x, t.y) != b or not _tile_walkable[_scatter_ground(t.x, t.y)]):
					return {}
		var h := hash2(block.x, block.y, world_seed + 611)
		var variants := int(Content.entry_at("props", pi).get("variants", 1))
		return {"prop": pi, "anchor": a, "size": fp, "variant": int(h * 997.0) % maxi(1, variants),
			"nudge": Vector2i(int(hash2(block.x, block.y, world_seed + 612) * 7.0) - 3, int(hash2(block.x, block.y, world_seed + 615) * 4.0) - 2)}
	return {}


## The prop whose footprint covers tile `t`, or {}.
func prop_covering(t: Vector2i) -> Dictionary:
	var p := prop_in_block(Vector2i(floori(float(t.x) / PROP_CELL), floori(float(t.y) / PROP_CELL)))
	if p.is_empty():
		return p
	var r := Rect2i(p.anchor, p.size)
	return p if r.has_point(t) else {}


## Every prop anchored inside chunk `c`.
func chunk_props(c: Vector2i) -> Array:
	var out: Array = []
	var area := Rect2i(c * chunk_size, Vector2i(chunk_size, chunk_size))
	var lo := Vector2i(floori(float(area.position.x) / PROP_CELL), floori(float(area.position.y) / PROP_CELL))
	var hi := Vector2i(floori(float(area.end.x - 1) / PROP_CELL), floori(float(area.end.y - 1) / PROP_CELL))
	for by in range(lo.y, hi.y + 1):
		for bx in range(lo.x, hi.x + 1):
			var p := prop_in_block(Vector2i(bx, by))
			if not p.is_empty() and area.has_point(p.anchor):
				out.append(p)
	return out


func clear_prop_cache() -> void:
	_prop_cache.clear()


## Forget mined things and cached props for a block (call after changing `removed` or overrides).
func invalidate_props(t: Vector2i) -> void:
	_prop_cache.erase(Vector2i(floori(float(t.x) / PROP_CELL), floori(float(t.y) / PROP_CELL)))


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
	return in_bounds(t.x, t.y) and _tile_walkable[tile_at(t.x, t.y)] and prop_covering(t).is_empty()


## True on roads, bridges and town plazas (carts are fast here, slow everywhere else).
func is_paved(t: Vector2i) -> bool:
	if not is_override(t):
		return false
	var id := str(Content.entry_at("tiles", tile_at(t.x, t.y)).get("id", ""))
	return id == "road" or id == "bridge" or id == "bridge_ew" or id == "town_floor" or id == "street" or id.begins_with("pier")


## True if paved ground lies within `margin` px of world point `pos`. Movement uses this, not
## is_paved, so road speed reaches a little past the drawn edge: brushing the side of a road,
## or cutting the corners of a diagonal one (a staircase of tiles), doesn't slow you down.
func is_paved_near(pos: Vector2, margin: float) -> bool:
	if is_paved(tile_of(pos)):
		return true
	if margin <= 0.0:
		return false
	for i in 8:
		if is_paved(tile_of(pos + Vector2.RIGHT.rotated(i * PI / 4.0) * margin)):
			return true
	return false


## Index of the road bridge whose deck covers tile `t`, or -1.
func bridge_at(t: Vector2i) -> int:
	var i := int(bridge_tiles.get(t, -1))
	if i < 0:
		return -1
	var id := str(Content.entry_at("tiles", tile_at(t.x, t.y)).get("id", ""))
	return i if id == "bridge" or id == "bridge_ew" else -1


## Walking speed on the ground at `t` (tiles.json "speed"; fords are slow), and the extra
## factor for wheels ("wheels_speed").
func ground_speed(t: Vector2i, wheels: bool = false) -> float:
	if not is_override(t):
		return 1.0
	var e := Content.entry_at("tiles", tile_at(t.x, t.y))
	return float(e.get("speed", 1.0)) * (float(e.get("wheels_speed", 1.0)) if wheels else 1.0)


func is_override(t: Vector2i) -> bool:
	return overrides.get(chunk_of_tile(t), {}).has(t)


## Ground tile at a coordinate (roads and plazas included; deep water outside the world).
func ground_at(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return _biome_tile[0]
	var p := Vector2i(x, y)
	var ov: Dictionary = overrides.get(chunk_of_tile(p), {})
	if ov.has(p):
		return ov[p]
	return _scatter(x, y)[0]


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

## Keep generation order so nearby wrecks have the same interaction priority.
## A shipwreck can appear while the player is stationary.
func sites_near_chunk(pos: Vector2) -> Array:
	var chunk := chunk_of_tile(tile_of(pos))
	if chunk != _site_chunk or sites.size() != _site_count:
		_site_chunk = chunk
		_site_count = sites.size()
		var pad := ceili(maxf(Sites.SEE_TILES, Sites.REACH / tile_size + 1))
		var area := Rect2i(chunk * chunk_size, Vector2i.ONE * chunk_size).grow(pad)
		_nearby_sites = sites.filter(func(s): return area.has_point(s.tile))
	return _nearby_sites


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


## How far (px) from its centre a town's streets reach: inside this it's a safe zone.
func town_radius_px(town: Dictionary) -> float:
	return float(town.get("radius", Content.cfg_f("world.town_safe_radius", 9.0))) * tile_size


func town_distance_tiles(a_id: String, b_id: String) -> float:
	return Vector2(town_by_id[a_id].tile).distance_to(Vector2(town_by_id[b_id].tile))


# --- Utility -----------------------------------------------------------------

## Deterministic 0..1 hash of an integer coordinate.
static func hash2(x: int, y: int, salt: int) -> float:
	var h: int = (x * 374761393 + y * 668265263 + salt * 1442695041) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777216.0
