class_name ChunkManager
extends Node2D
## Streams terrain around the player into TileMapLayers: ground, blend overlays (soft biome
## edges, see TerrainBlend), and objects (trees,
## rocks: transparent tiles drawn over the ground; base building will add to this layer). Chunks within
## world.view_radius_chunks are loaded (a few per frame, nearest first) and chunks beyond
## radius + 1 are erased. Tile data comes from WorldModel.chunk_tiles(), a pure function,
## so moving generation onto WorkerThreadPool later is straightforward.

var world: WorldModel
var layer: TileMapLayer          ## ground
var object_layer: TileMapLayer   ## trees, rocks, (later) player-built structures
var blend_layers: Array[TileMapLayer] = []  ## soft terrain edges (TerrainBlend), lowest first
var prop_parent: Node2D          ## y-sorted node that PropNodes go into (main's Entities)
var focus: Node2D                ## the player: canopies they stand behind fade out
var _props: Dictionary = {}      ## chunk -> Array[PropNode]
var _loaded: Dictionary = {}
var _queue: Array[Vector2i] = []
var _center := Vector2i(1 << 30, 0)


func setup(w: WorldModel) -> void:
	world = w
	Events.world_changed.connect(func(t: Vector2i): refresh_chunk(world.chunk_of_tile(t)))
	Events.tree_felled.connect(_on_tree_felled)
	var ts := TilePalette.build()
	layer = TileMapLayer.new()
	layer.tile_set = ts
	add_child(layer)
	for i in Content.cfg_i("blend.layers", 3):
		var bl := TileMapLayer.new()
		bl.tile_set = ts
		add_child(bl)
		blend_layers.append(bl)
	object_layer = TileMapLayer.new()
	object_layer.tile_set = ts
	add_child(object_layer)


func chunk_of_pos(pos: Vector2) -> Vector2i:
	var cs := float(world.chunk_size * world.tile_size)
	return Vector2i(floori(pos.x / cs), floori(pos.y / cs))


func update_center(pos: Vector2, immediate: bool = false) -> void:
	var c := chunk_of_pos(pos)
	if c != _center:
		_center = c
		var r := Content.cfg_i("world.view_radius_chunks", 3)
		for k in _loaded.keys():
			if absi(k.x - c.x) > r + 1 or absi(k.y - c.y) > r + 1:
				_unload(k)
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


func _process(_delta: float) -> void:
	_fade_canopies()
	for i in Content.cfg_i("world.chunks_per_frame", 2):
		if _queue.is_empty():
			return
		_load(_queue.pop_front())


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
	ft.setup(tex, Vector2((t.x + 0.5) * ts, (t.y + 1) * ts - 1.0), dir)
	prop_parent.add_child(ft)


func _load(c: Vector2i) -> void:
	if _loaded.has(c):
		return
	var cs := world.chunk_size
	var tiles := world.chunk_tiles(c)
	var ground: PackedInt32Array = tiles[0]
	var objects: PackedInt32Array = tiles[1]
	var ox := c.x * cs
	var oy := c.y * cs
	for ly in cs:
		for lx in cs:
			var x := ox + lx
			var y := oy + ly
			var variant := int(WorldModel.hash2(x, y, 991) * TilePalette.VARIANTS)
			var i := ly * cs + lx
			layer.set_cell(Vector2i(x, y), 0, Vector2i(variant, ground[i]))
			if objects[i] >= 0:
				object_layer.set_cell(Vector2i(x, y), 0, Vector2i(variant, objects[i]))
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
	for pn in _props.get(c, []):
		pn.queue_free()
	_props.erase(c)
	var cs := world.chunk_size
	for ly in cs:
		for lx in cs:
			layer.erase_cell(Vector2i(c.x * cs + lx, c.y * cs + ly))
			object_layer.erase_cell(Vector2i(c.x * cs + lx, c.y * cs + ly))
			for bl in blend_layers:
				bl.erase_cell(Vector2i(c.x * cs + lx, c.y * cs + ly))
	_loaded.erase(c)


func prop_count() -> int:
	var n := 0
	for c in _props:
		n += _props[c].size()
	return n


func loaded_count() -> int:
	return _loaded.size()
