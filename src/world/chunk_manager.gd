class_name ChunkManager
extends Node2D
## Streams terrain around the player into TileMapLayers: ground, blend overlays (soft biome
## edges, see TerrainBlend), and objects (trees,
## rocks: transparent tiles drawn over the ground; base building will add to this layer). Chunks within
## world.view_radius_chunks are loaded (nearest first) and chunks beyond radius + 1 are erased,
## both spread over frames within a time budget (world.stream_budget_ms), so crossing a chunk
## border never does a whole row's work in one frame. Tile data comes from WorldModel.chunk_tiles(), a pure function,
## so moving generation onto WorkerThreadPool later is straightforward.

var world: WorldModel
var layer: TileMapLayer          ## ground
var decal_layer: TileMapLayer    ## randomised ground details (tiles.json "decals"), bridge rails
var flora := preload("res://src/world/ground_flora.gd").new()
var _terrain := ShaderMaterial.new()
var _season_index := -1
var _sway: ShaderMaterial
var _decals: Dictionary = {}     ## ground tile index -> [[cumulative chance, decal index], ...]
var _bridge_rows: Dictionary = {}  ## rail name -> tile index
var object_layer: TileMapLayer   ## trees, rocks, (later) player-built structures
var blend_layers: Array[TileMapLayer] = []  ## soft terrain edges (TerrainBlend), lowest first
var prop_parent: Node2D          ## y-sorted node that PropNodes go into (main's Entities)
var focus: Node2D                ## the player: canopies they stand behind fade out
var _props: Dictionary = {}      ## chunk -> Array[PropNode]
var _loaded: Dictionary = {}
var _queue: Array[Vector2i] = []
var _unload_queue: Array[Vector2i] = []
var _center := Vector2i(1 << 30, 0)


func setup(w: WorldModel) -> void:
	world = w
	Events.world_changed.connect(func(t: Vector2i): refresh_chunk(world.chunk_of_tile(t)))
	Events.tree_felled.connect(_on_tree_felled)
	var ts := TilePalette.build()
	# The TileSet is drawn at HD density; scale the layers so a cell is world.tile_size px.
	var down := Vector2.ONE * float(world.tile_size) / ts.tile_size.x
	_terrain.shader = preload("res://src/shaders/landscape.gdshader")
	layer = TileMapLayer.new()
	layer.material = _terrain
	layer.tile_set = ts
	layer.scale = down
	add_child(layer)
	for i in Content.cfg_i("blend.layers", 3):
		var bl := TileMapLayer.new()
		bl.tile_set = ts
		bl.material = _terrain
		bl.scale = down
		add_child(bl)
		blend_layers.append(bl)
	# Ground decals (randomised cracks, puddles, leaves...) sit between the blends and the objects.
	decal_layer = TileMapLayer.new()
	decal_layer.tile_set = ts
	decal_layer.scale = down
	add_child(decal_layer)
	flora.setup(w)
	add_child(flora)
	object_layer = TileMapLayer.new()
	# These inset octagons never touch. Merging separate shapes can drop a whole
	# quadrant of colliders at large coordinates (Hartbridge, seed 4242).
	object_layer.physics_quadrant_size = 1
	object_layer.tile_set = ts
	object_layer.scale = down
	# Grass, flowers and bushes sway in the wind (tiles.json "sway"); rocks don't.
	_sway = ShaderMaterial.new()
	_sway.shader = load("res://src/shaders/sway_tiles.gdshader")
	var rows := PackedFloat32Array()
	rows.resize(96)
	var ids := Content.ids("tiles")
	for i in mini(ids.size(), 96):
		rows[i] = 1.0 if bool(Content.get_entry("tiles", ids[i]).get("sway", false)) else 0.0
	_sway.set_shader_parameter("tree_row", ids.find("tree"))
	_sway.set_shader_parameter("sway_rows", rows)
	_sway.set_shader_parameter("cell", float(ts.tile_size.x))
	object_layer.material = _sway
	add_child(object_layer)


func chunk_of_pos(pos: Vector2) -> Vector2i:
	var cs := float(world.chunk_size * world.tile_size)
	return Vector2i(floori(pos.x / cs), floori(pos.y / cs))


func update_center(pos: Vector2, immediate: bool = false) -> void:
	var c := chunk_of_pos(pos)
	if c != _center:
		_center = c
		var r := Content.cfg_i("world.view_radius_chunks", 3)
		_unload_queue.clear()
		for k in _loaded.keys():
			if absi(k.x - c.x) > r + 1 or absi(k.y - c.y) > r + 1:
				_unload_queue.append(k)
		_queue.clear()
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var k := c + Vector2i(dx, dy)
				if not _loaded.has(k):
					_queue.append(k)
		_queue.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
	if immediate:
		while not _queue.is_empty():
			_load(_queue.pop_front())
		while not _unload_queue.is_empty():
			_unload(_unload_queue.pop_back())


func _process(_delta: float) -> void:
	_fade_canopies()
	var season_index := floori((GameClock.day() - 1.0) / GameState.Almanac.length()) % 4
	if season_index != _season_index:
		_season_index = season_index
		_terrain.set_shader_parameter("season", season_index)
		_sway.set_shader_parameter("season", season_index)
		(flora.material as ShaderMaterial).set_shader_parameter("season", season_index)
		PropNode.canopy_material().set_shader_parameter("season", season_index)
	var wind := Wind.strength()
	_sway.set_shader_parameter("wind", wind)
	(flora.material as ShaderMaterial).set_shader_parameter("wind", wind)
	if PropNode.sway_material:
		PropNode.sway_material.set_shader_parameter("wind", wind)
	if not _queue.is_empty() or not _unload_queue.is_empty():
		var start := Time.get_ticks_usec()
		_stream()
		var elapsed := Time.get_ticks_usec() - start
		if elapsed > 50000:
			print("Slow chunk streaming (ms): ", elapsed / 1000.0, " at ", _center)


## Load waiting chunks, then free far ones, until this frame's budget is spent. Always does at
## least one load (the edge of the view must keep up with the player); never more than
## world.chunks_per_frame loads.
func _stream() -> void:
	if _queue.is_empty() and _unload_queue.is_empty():
		return
	var budget := int(Content.cfg_f("world.stream_budget_ms", 3.0) * 1000.0)
	var t0 := Time.get_ticks_usec()
	var loads := Content.cfg_i("world.chunks_per_frame", 2)
	while not _queue.is_empty() and loads > 0:
		_load(_queue.pop_front())
		loads -= 1
		if Time.get_ticks_usec() - t0 > budget:
			return
	while not _unload_queue.is_empty() and Time.get_ticks_usec() - t0 <= budget:
		_unload(_unload_queue.pop_back())


func _fade_canopies() -> void:
	if focus == null:
		return
	var c := chunk_of_pos(focus.global_position)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for p in _props.get(c + Vector2i(dx, dy), []):
				if p.fades:
					p.set_faded(p.hides(focus.global_position))


## Re-reads one chunk from the world model (after mining changed it).
func refresh_chunk(c: Vector2i) -> void:
	if _loaded.has(c):
		_unload(c)
		_load(c)


## A tree was felled at `t` (a prop's anchor or an object tile): let a copy of it fall over
## before the chunk refresh (Events.world_changed, right after this) removes the original.
func _on_tree_felled(t: Vector2i, dir: float) -> void:
	if prop_parent == null:
		return
	var ft := FallingTree.new()
	for pn in _props.get(world.chunk_of_tile(t), []):
		if pn.info.anchor == t:
			ft.setup(pn.texture(), pn.position, dir)
			prop_parent.add_child(ft)
			return
	var coords := object_layer.get_cell_atlas_coords(t)
	var src := object_layer.tile_set.get_source(0) as TileSetAtlasSource
	if coords.x < 0 or src == null:
		ft.free()
		return
	var tex := AtlasTexture.new()
	tex.atlas = src.texture
	tex.region = src.get_tile_texture_region(coords)
	var ts := float(world.tile_size)
	ft.setup(HdTexture.wrap(tex, float(src.texture_region_size.x) / world.tile_size), Vector2((t.x + 0.5) * ts, (t.y + 1) * ts - 1.0), dir)
	prop_parent.add_child(ft)


func _load(c: Vector2i) -> void:
	if _loaded.has(c):
		return
	var cs := world.chunk_size
	var tiles := world.chunk_tiles(c)
	var ground: PackedInt32Array = tiles[0]
	var mountain := Content.index_of("tiles", "mountain")
	var objects: PackedInt32Array = tiles[1]
	var ox := c.x * cs
	var oy := c.y * cs
	for ly in cs:
		for lx in cs:
			var x := ox + lx
			var y := oy + ly
			var variant := int(WorldModel.hash2(x, y, 991) * TilePalette.VARIANTS)
			var i := ly * cs + lx
			if ground[i] == mountain:
				var span := TilePalette.ALPINE_SPAN
				layer.set_cell(Vector2i(x,y), TilePalette.ALPINE_SOURCE, Vector2i(posmod(x,span), posmod(y,span)))
			else:
				layer.set_cell(Vector2i(x, y), 0, Vector2i(variant, ground[i]))
			if objects[i] >= 0:
				object_layer.set_cell(Vector2i(x, y), 0, Vector2i(variant, objects[i]))
			else:
				var rail := _rail_at(x, y, ground[i])
				if rail >= 0:
					object_layer.set_cell(Vector2i(x, y), 0, Vector2i(variant, rail))
				else:
					if world.cleared.has(Vector2i(x, y)):
						continue
					var d := _decal_at(x, y, ground[i])
					if d >= 0:
						decal_layer.set_cell(Vector2i(x, y), 0, Vector2i(int(WorldModel.hash2(x, y, 313) * TilePalette.VARIANTS), d))
					else:
						var plant := flora.sample(x, y, ground[i])
						if plant.x >= 0:
							flora.set_cell(Vector2i(x, y), 0, plant)
	var ov := TerrainBlend.chunk_overlays(world, c, blend_layers.size())
	for j in range(0, ov.size(), 5):
		blend_layers[ov[j + 2]].set_cell(Vector2i(ov[j], ov[j + 1]), TerrainBlend.SOURCE_ID, Vector2i(ov[j + 3], ov[j + 4]))
	if prop_parent:
		var nodes: Array = []
		for p in world.chunk_props(c):
			var pn := PropNode.new()
			pn.setup(p, world)
			prop_parent.add_child(pn)
			nodes.append(pn)
		_props[c] = nodes
	_loaded[c] = true


func _unload(c: Vector2i) -> void:
	if not _loaded.has(c):
		return
	for pn in _props.get(c, []):
		pn.queue_free()
	_props.erase(c)
	var cs := world.chunk_size
	for ly in cs:
		for lx in cs:
			layer.erase_cell(Vector2i(c.x * cs + lx, c.y * cs + ly))
			object_layer.erase_cell(Vector2i(c.x * cs + lx, c.y * cs + ly))
			decal_layer.erase_cell(Vector2i(c.x * cs + lx, c.y * cs + ly))
			flora.erase_cell(Vector2i(c.x * cs + lx, c.y * cs + ly))
			for bl in blend_layers:
				bl.erase_cell(Vector2i(c.x * cs + lx, c.y * cs + ly))
	_loaded.erase(c)


## A random ground detail for this cell (tiles.json "decals" on the ground tile: decal id ->
## chance), or -1. Seeded by position, so the same world always shows the same cracks. Only where
## no neighbour's soft edge spills over the cell (so a decal never sits under a blend). Roads also
## get wheel ruts in runs of a few tiles along their length.
func _decal_at(x: int, y: int, g: int) -> int:
	if _decals.is_empty():
		_init_decals()
	if not _decals.has(g):
		return -1
	# Meadows, scree and driftwood come in patches, with clear stretches between.
	var h := WorldModel.hash2(x, y, world.world_seed + 7177)
	if g != _bridge_rows.get("road", -1):
		var patch := WorldModel.hash2(floori(x / 7.0), floori(y / 7.0), world.world_seed + 7178)
		h /= lerpf(0.45, 2.4, patch)
		# Reject empty cells before the expensive terrain neighbourhood scan.
		if h >= float(_decals[g][-1][0]):
			return -1
	var p := TerrainBlend.priority(g)
	for d in TerrainBlend.DIRS:
		var n := world.ground_at(x + d.x, y + d.y)
		if n != g and TerrainBlend.priority(n) > p:
			return -1
	if g == _bridge_rows.get("road", -1):
		var e := world.ground_at(x + 1, y) == g and world.ground_at(x - 1, y) == g
		var s := world.ground_at(x, y + 1) == g and world.ground_at(x, y - 1) == g
		if e != s and WorldModel.hash2(x / 4 if e else x, y / 4 if s else y, 881) < Content.cfg_f("world.rut_chance", 0.4):
			return int(_bridge_rows.ruts_h if e else _bridge_rows.ruts_v)
	for pair in _decals[g]:
		if h < float(pair[0]):
			return int(pair[1])
	return -1


## The rail tile for a bridge deck cell whose side faces water, or -1.
func _rail_at(x: int, y: int, g: int) -> int:
	if _decals.is_empty():
		_init_decals()
	var r := _bridge_rows
	var a := ""
	var b := ""
	if g == r.get("pier", -2) or g == r.get("pier_end", -2):  # a pier is railed like a bridge
		g = r.bridge
	elif g == r.get("pier_ew", -2):
		g = r.bridge_ew
	if g == r.bridge:
		a = "w" if not _deck_or_land(x - 1, y) else ""
		b = "e" if not _deck_or_land(x + 1, y) else ""
	elif g == r.bridge_ew:
		a = "n" if not _deck_or_land(x, y - 1) else ""
		b = "s" if not _deck_or_land(x, y + 1) else ""
	else:
		return -1
	if a != "" and b != "":
		return int(r.get("rail_" + ("we" if g == r.bridge else "ns"), -1))
	if a == "" and b == "":
		return -1
	return int(r.get("rail_" + a + b, -1))


func _deck_or_land(x: int, y: int) -> bool:
	return bool(Content.entry_at("tiles", world.ground_at(x, y)).get("walkable", true))


func _init_decals() -> void:
	var ids := Content.ids("tiles")
	for i in ids.size():
		var te := Content.get_entry("tiles", ids[i])
		var m: Dictionary = te.get("decals", {})
		if m.is_empty():
			continue
		var acc := 0.0
		var list: Array = []
		for k in m:
			acc += float(m[k])
			list.append([acc, Content.index_of("tiles", str(k))])
		_decals[i] = list
	_bridge_rows = {"road": Content.index_of("tiles", "road"), "bridge": Content.index_of("tiles", "bridge"),
		"bridge_ew": Content.index_of("tiles", "bridge_ew"), "ruts_h": Content.index_of("tiles", "decal_ruts_h"),
		"ruts_v": Content.index_of("tiles", "decal_ruts_v"), "pier": Content.index_of("tiles", "pier"),
		"pier_ew": Content.index_of("tiles", "pier_ew"), "pier_end": Content.index_of("tiles", "pier_end")}
	for n in ["w", "e", "n", "s", "we", "ns"]:
		_bridge_rows["rail_" + n] = Content.index_of("tiles", "bridge_rail_" + n)


func prop_count() -> int:
	var n := 0
	for c in _props:
		n += _props[c].size()
	return n


func loaded_count() -> int:
	return _loaded.size()
